<?php
require_once __DIR__ . '/../_bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$token = getBearerToken();
if ($token !== '') {
    AdminAuthService::revokeToken($conn, $token);
}

adminJsonResponse([
    'success' => true,
    'message' => 'Logged out successfully.',
]);
