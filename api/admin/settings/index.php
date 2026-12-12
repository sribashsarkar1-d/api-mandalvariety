<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $res = StoreManagementService::saveSettings($conn, readJsonInput());
    adminJsonResponse([
        'success' => $res['success'],
        'message' => $res['message'],
        'data' => ['settings' => StoreManagementService::getSettings($conn)],
    ], (int)$res['code']);
}

adminJsonResponse([
    'success' => true,
    'data' => ['settings' => StoreManagementService::getSettings($conn)],
]);
