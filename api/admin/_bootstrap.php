<?php

date_default_timezone_set('Asia/Kolkata');

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
header('Content-Type: application/json; charset=utf-8');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once __DIR__ . '/../../admin/includes/config.php';
require_once __DIR__ . '/../../admin/includes/services/AdminAuthService.php';
require_once __DIR__ . '/../../admin/includes/services/OrderService.php';
require_once __DIR__ . '/../../admin/includes/services/CatalogService.php';
require_once __DIR__ . '/../../admin/includes/services/StoreManagementService.php';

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
