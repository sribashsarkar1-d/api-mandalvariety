<?php

class AdminAuthService
{
    public static function ensureTokensTable(PDO $conn): void
    {
        $conn->exec("
            CREATE TABLE IF NOT EXISTS admin_tokens (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id INT NOT NULL,
                token_hash VARCHAR(64) NOT NULL UNIQUE,
                device_name VARCHAR(150) NULL,
                fcm_token TEXT NULL,
                last_used_at DATETIME NULL,
                expires_at DATETIME NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_user_id (user_id),
                INDEX idx_expires_at (expires_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
        ");
        try {
            $conn->query("SELECT fcm_token FROM admin_tokens LIMIT 1");
        } catch (\Throwable $e) {
            try {
                $conn->exec("ALTER TABLE admin_tokens ADD COLUMN fcm_token TEXT NULL AFTER device_name");
            } catch (\Throwable $e2) {}
        }
    }

    public static function loginWithPassword(PDO $conn, string $email, string $password, string $deviceName = 'Admin App'): array
    {
        $email = trim($email);
        if ($email === '' || $password === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Email and password are required.'];
        }
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            return ['success' => false, 'code' => 400, 'message' => 'Please enter a valid email address.'];
        }

        $stmt = $conn->prepare("
            SELECT id, name, email, phone, password, role, is_active, profile_image
            FROM users
            WHERE email = ? AND role = 'admin'
            LIMIT 1
        ");
        $stmt->execute([$email]);
        $admin = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$admin) {
            return ['success' => false, 'code' => 401, 'message' => 'Invalid email or password.'];
        }
        if ((int)($admin['is_active'] ?? 0) !== 1) {
            return ['success' => false, 'code' => 403, 'message' => 'Your admin account is inactive.'];
        }

        if (!password_verify($password, (string)$admin['password'])) {
            return ['success' => false, 'code' => 401, 'message' => 'Invalid email or password.'];
        }

        self::ensureTokensTable($conn);

        $plainToken = bin2hex(random_bytes(32));
        $tokenHash = hash('sha256', $plainToken);
        $expiresAt = date('Y-m-d H:i:s', strtotime('+30 days'));
        $device = mb_substr(trim($deviceName) ?: 'Admin App', 0, 150);

        $insert = $conn->prepare("
            INSERT INTO admin_tokens (user_id, token_hash, device_name, last_used_at, expires_at)
            VALUES (?, ?, ?, NOW(), ?)
        ");
        $insert->execute([(int)$admin['id'], $tokenHash, $device, $expiresAt]);

        try {
            $conn->prepare("UPDATE users SET last_login = NOW() WHERE id = ?")->execute([(int)$admin['id']]);
        } catch (\Throwable $e) {
            // Optional column/update
        }

        return [
            'success' => true,
            'code' => 200,
            'message' => 'Login successful.',
            'token' => $plainToken,
            'expires_at' => $expiresAt,
            'admin' => [
                'id' => (int)$admin['id'],
                'name' => (string)$admin['name'],
                'email' => (string)$admin['email'],
                'phone' => (string)($admin['phone'] ?? ''),
                'role' => (string)$admin['role'],
                'profile_image' => (string)($admin['profile_image'] ?? ''),
            ],
        ];
    }

    public static function authenticateToken(PDO $conn, string $plainToken): ?array
    {
        $plainToken = trim($plainToken);
        if ($plainToken === '') {
            return null;
        }

        self::ensureTokensTable($conn);
        $tokenHash = hash('sha256', $plainToken);

        $stmt = $conn->prepare("
            SELECT t.id AS token_id, t.expires_at,
                   u.id, u.name, u.email, u.phone, u.role, u.is_active, u.profile_image, u.fcm_token
            FROM admin_tokens t
            INNER JOIN users u ON u.id = t.user_id
            WHERE t.token_hash = ?
              AND t.expires_at > NOW()
              AND u.role = 'admin'
              AND u.is_active = 1
            LIMIT 1
        ");
        $stmt->execute([$tokenHash]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$row) {
            return null;
        }

        try {
            $conn->prepare("UPDATE admin_tokens SET last_used_at = NOW() WHERE id = ?")->execute([(int)$row['token_id']]);
        } catch (\Throwable $e) {
            // Ignore non-critical timestamp update error
        }

        return [
            'id' => (int)$row['id'],
            'name' => (string)$row['name'],
            'email' => (string)$row['email'],
            'phone' => (string)($row['phone'] ?? ''),
            'role' => (string)$row['role'],
            'profile_image' => (string)($row['profile_image'] ?? ''),
            'fcm_token' => (string)($row['fcm_token'] ?? ''),
            'token_expires_at' => (string)$row['expires_at'],
        ];
    }

    public static function revokeToken(PDO $conn, string $plainToken): void
    {
        $plainToken = trim($plainToken);
        if ($plainToken === '') {
            return;
        }
        self::ensureTokensTable($conn);
        $tokenHash = hash('sha256', $plainToken);
        $conn->prepare("DELETE FROM admin_tokens WHERE token_hash = ?")->execute([$tokenHash]);
    }

    public static function updateFcmToken(PDO $conn, int $adminId, string $fcmToken, string $plainToken = ''): bool
    {
        $fcmToken = trim($fcmToken);
        if ($fcmToken === '') {
            return false;
        }
        self::ensureTokensTable($conn);

        $stmt = $conn->prepare("UPDATE users SET fcm_token = ?, updated_at = NOW() WHERE id = ? AND role = 'admin'");
        $ok = $stmt->execute([$fcmToken, $adminId]);

        if (trim($plainToken) !== '') {
            $tokenHash = hash('sha256', trim($plainToken));
            $conn->prepare("UPDATE admin_tokens SET fcm_token = ? WHERE token_hash = ? AND user_id = ?")
                 ->execute([$fcmToken, $tokenHash, $adminId]);
        }

        return $ok;
    }

    public static function getAllAdminFcmTokens(PDO $conn): array
    {
        $tokens = [];
        try {
            $rows = $conn->query("
                SELECT fcm_token FROM users
                WHERE role = 'admin' AND is_active = 1 AND fcm_token IS NOT NULL AND fcm_token != ''
            ")->fetchAll(PDO::FETCH_COLUMN);
            foreach ($rows as $t) {
                $t = trim((string)$t);
                if ($t !== '') $tokens[] = $t;
            }
        } catch (\Throwable $e) {}

        try {
            self::ensureTokensTable($conn);
            $rows2 = $conn->query("
                SELECT t.fcm_token
                FROM admin_tokens t
                INNER JOIN users u ON u.id = t.user_id
                WHERE t.expires_at > NOW()
                  AND u.role = 'admin' AND u.is_active = 1
                  AND t.fcm_token IS NOT NULL AND t.fcm_token != ''
            ")->fetchAll(PDO::FETCH_COLUMN);
            foreach ($rows2 as $t) {
                $t = trim((string)$t);
                if ($t !== '') $tokens[] = $t;
            }
        } catch (\Throwable $e) {}

        return array_values(array_unique($tokens));
    }
}
