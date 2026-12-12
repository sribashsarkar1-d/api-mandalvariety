<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

try {
    $dashboard = OrderService::getDashboardStats($conn);
    adminJsonResponse([
        'success' => true,
        'data' => $dashboard,
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load dashboard data: ' . $e->getMessage(),
    ], 500);
}
