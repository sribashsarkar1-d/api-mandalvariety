<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$deliveryId = isset($input['id']) ? (int)$input['id'] : 0;

if ($deliveryId <= 0) {
    adminJsonResponse(['success' => false, 'message' => 'Valid delivery partner id is required.'], 400);
}

$result = CatalogService::toggleDeliveryBoyActive($conn, $deliveryId);
adminJsonResponse([
    'success' => $result['success'],
    'message' => $result['message'],
    'data' => isset($result['is_active']) ? ['is_active' => $result['is_active']] : null,
], (int)$result['code']);
