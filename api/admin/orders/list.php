<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

try {
    $result = OrderService::listOrders($conn, [
        'search' => $_GET['search'] ?? '',
        'status' => $_GET['status'] ?? '',
        'payment' => $_GET['payment'] ?? '',
        'date_filter' => $_GET['date_filter'] ?? '',
        'page' => $_GET['page'] ?? 1,
        'limit' => $_GET['limit'] ?? 20,
    ]);

    adminJsonResponse([
        'success' => true,
        'data' => $result,
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load orders: ' . $e->getMessage(),
    ], 500);
}
