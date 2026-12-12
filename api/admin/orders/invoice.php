<?php
// PDF invoice endpoint supporting Bearer header OR ?token= query param for browser/PDF download
require_once __DIR__ . '/../../admin/includes/config.php';
require_once __DIR__ . '/../../admin/includes/services/AdminAuthService.php';

$token = '';
$header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
if (preg_match('/Bearer\s+(.+)/i', $header, $m)) {
    $token = trim($m[1]);
} elseif (!empty($_GET['token'])) {
    $token = trim((string)$_GET['token']);
}

$admin = AdminAuthService::authenticateToken($conn, $token);
if (!$admin) {
    http_response_code(401);
    header('Content-Type: application/json');
    echo json_encode(['success' => false, 'message' => 'Unauthorized']);
    exit;
}

$_GET['id'] = isset($_GET['id']) ? (int)$_GET['id'] : 0;
require __DIR__ . '/../../admin/orders/download_invoice.php';
