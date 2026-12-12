<?php
// PDF invoice endpoint supporting Bearer/X-Admin-Token header OR ?token= query param
require_once __DIR__ . '/../_bootstrap.php';

$token = getBearerToken();
if ($token === '' && !empty($_GET['token'])) {
    $token = trim((string)$_GET['token']);
}

$admin = AdminAuthService::authenticateToken($conn, $token);
if (!$admin) {
    adminJsonResponse(['success' => false, 'message' => 'Unauthorized'], 401);
}

$orderId = isset($_GET['id']) ? (int)$_GET['id'] : 0;
if ($orderId <= 0) {
    adminJsonResponse(['success' => false, 'message' => 'Invalid order ID'], 400);
}

$downloadScript = __DIR__ . '/../../../admin/orders/download_invoice.php';
if (!file_exists($downloadScript)) {
    adminJsonResponse(['success' => false, 'message' => 'Invoice generator not available on this server root.'], 404);
}

$_GET['id'] = $orderId;
require $downloadScript;
