<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

try {
    $search = trim((string)($_GET['search'] ?? ''));
    $partners = CatalogService::listDeliveryBoys($conn, $search);

    adminJsonResponse([
        'success' => true,
        'data' => [
            'delivery_boys' => $partners,
        ],
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load delivery partners: ' . $e->getMessage(),
    ], 500);
}
