<?php
require_once __DIR__ . '/../_bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$email = (string)($input['email'] ?? '');
$password = (string)($input['password'] ?? '');
$deviceName = (string)($input['device_name'] ?? 'Mandal Variety Admin App');
$fcmToken = trim((string)($input['fcm_token'] ?? ''));

$result = AdminAuthService::loginWithPassword($conn, $email, $password, $deviceName);

if (!$result['success']) {
    adminJsonResponse([
        'success' => false,
        'message' => $result['message'],
    ], (int)$result['code']);
}

if ($fcmToken !== '' && !empty($result['admin']['id'])) {
    AdminAuthService::updateFcmToken($conn, (int)$result['admin']['id'], $fcmToken, (string)($result['token'] ?? ''));
}

adminJsonResponse([
    'success' => true,
    'message' => $result['message'],
    'data' => [
        'token' => $result['token'],
        'expires_at' => $result['expires_at'],
        'admin' => $result['admin'],
    ],
]);
