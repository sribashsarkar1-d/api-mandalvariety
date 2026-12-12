<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$orderId = isset($input['order_id']) ? (int)$input['order_id'] : (isset($_GET['id']) ? (int)$_GET['id'] : 0);

if ($orderId <= 0) {
    adminJsonResponse(['success' => false, 'message' => 'Valid order_id is required.'], 400);
}

$result = OrderService::updateOrder($conn, $orderId, $input);

if (!$result['success']) {
    adminJsonResponse([
        'success' => false,
        'message' => $result['message'],
    ], (int)$result['code']);
}

$updatedOrder = OrderService::getOrderDetails($conn, $orderId, adminUploadBaseUrl());

adminJsonResponse([
    'success' => true,
    'message' => $result['message'],
    'data' => [
        'order' => $updatedOrder,
    ],
]);
