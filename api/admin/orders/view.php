<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$orderId = isset($_GET['id']) ? (int)$_GET['id'] : 0;

if ($orderId <= 0) {
    adminJsonResponse(['success' => false, 'message' => 'Invalid order ID.'], 400);
}

try {
    $order = OrderService::getOrderDetails($conn, $orderId, adminUploadBaseUrl());
    if (!$order) {
        adminJsonResponse(['success' => false, 'message' => 'Order not found.'], 404);
    }

    adminJsonResponse([
        'success' => true,
        'data' => [
            'order' => $order,
        ],
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load order details: ' . $e->getMessage(),
    ], 500);
}
