<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$baseUrl = adminUploadBaseUrl();

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $input = !empty($_POST) ? $_POST : readJsonInput();
    $res = StoreManagementService::saveSettings($conn, $input, $_FILES, $baseUrl);
    adminJsonResponse([
        'success' => $res['success'],
        'message' => $res['message'],
        'data' => [
            'settings' => StoreManagementService::getSettings($conn, $baseUrl),
            'live_status' => StoreManagementService::getLiveOperatingStatus($conn),
        ],
    ], (int)$res['code']);
}

adminJsonResponse([
    'success' => true,
    'data' => [
        'settings' => StoreManagementService::getSettings($conn, $baseUrl),
        'live_status' => StoreManagementService::getLiveOperatingStatus($conn),
    ],
]);
