<?php

date_default_timezone_set('Asia/Kolkata');

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Admin-Token, X-Requested-With');
header('Content-Type: application/json; charset=utf-8');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(200);
    exit;
}

set_exception_handler(function (Throwable $e): void {
    if (!headers_sent()) {
        http_response_code(500);
        header('Content-Type: application/json; charset=utf-8');
    }
    echo json_encode([
        'success' => false,
        'message' => 'Server error: ' . $e->getMessage(),
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
});

// Load database config from api/config/database.php first (self-contained for api subdomain),
// falling back to admin/includes/config.php if available.
$apiDbConfig = __DIR__ . '/../config/database.php';
$adminConfig = __DIR__ . '/../../admin/includes/config.php';

if (file_exists($apiDbConfig)) {
    require_once $apiDbConfig;
    if (!isset($conn) && isset($pdo) && $pdo instanceof PDO) {
        $conn = $pdo;
        $conn->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
        $conn->setAttribute(PDO::ATTR_EMULATE_PREPARES, false);
    }
} elseif (file_exists($adminConfig)) {
    require_once $adminConfig;
} else {
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Database configuration not found.']);
    exit;
}

require_once __DIR__ . '/services/AdminAuthService.php';
require_once __DIR__ . '/services/OrderService.php';
require_once __DIR__ . '/services/CatalogService.php';
require_once __DIR__ . '/services/StoreManagementService.php';

function adminJsonResponse(array $payload, int $status = 200): void
{
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function readJsonInput(): array
{
    $raw = file_get_contents('php://input');
    if (is_string($raw) && trim($raw) !== '') {
        $decoded = json_decode($raw, true);
        if (json_last_error() === JSON_ERROR_NONE && is_array($decoded)) {
            return $decoded;
        }
    }
    return is_array($_POST) ? $_POST : [];
}

function getBearerToken(): string
{
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if ($header === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) {
            $lk = strtolower((string)$k);
            if ($lk === 'authorization') {
                $header = (string)$v;
                break;
            }
            if ($lk === 'x-admin-token' && trim((string)$v) !== '') {
                return trim((string)$v);
            }
        }
    }
    if ($header === '' && !empty($_SERVER['HTTP_X_ADMIN_TOKEN'])) {
        return trim((string)$_SERVER['HTTP_X_ADMIN_TOKEN']);
    }
    if (preg_match('/Bearer\s+(.+)/i', $header, $matches)) {
        return trim($matches[1]);
    }
    return '';
}

function requireAdminAuth(PDO $conn): array
{
    $token = getBearerToken();
    if ($token === '') {
        adminJsonResponse([
            'success' => false,
            'message' => 'Unauthorized: Missing Bearer token.',
        ], 401);
    }

    $admin = AdminAuthService::authenticateToken($conn, $token);
    if (!$admin) {
        adminJsonResponse([
            'success' => false,
            'message' => 'Unauthorized: Invalid or expired admin token.',
        ], 401);
    }

    return $admin;
}

function adminUploadBaseUrl(): string
{
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || (($_SERVER['SERVER_PORT'] ?? '') === '443');
    $scheme = $https ? 'https' : 'http';
    $host = $_SERVER['HTTP_HOST'] ?? 'localhost';
    $script = str_replace('\\', '/', $_SERVER['SCRIPT_NAME'] ?? '');

    if (strpos($host, 'mandal-variety.com') !== false) {
        return 'https://mandal-variety.com/admin/uploads';
    }

    $projectPath = rtrim((string)preg_replace('#/api/.*$#i', '', $script), '/');
    return $scheme . '://' . $host . $projectPath . '/admin/uploads';
}
