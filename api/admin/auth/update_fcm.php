<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$fcmToken = trim((string)($input['fcm_token'] ?? ''));

if ($fcmToken === '') {
    adminJsonResponse(['success' => false, 'message' => 'fcm_token is required.'], 400);
}

$ok = AdminAuthService::updateFcmToken($conn, (int)$admin['id'], $fcmToken, getBearerToken());

adminJsonResponse([
    'success' => $ok,
    'message' => $ok ? 'FCM token updated.' : 'Failed to update FCM token.',
]);
