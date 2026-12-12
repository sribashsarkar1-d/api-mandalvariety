<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

try {
    $result = CatalogService::listProducts($conn, [
        'search' => $_GET['search'] ?? '',
        'status' => $_GET['status'] ?? '',
        'category_id' => $_GET['category_id'] ?? 0,
        'sort' => $_GET['sort'] ?? 'latest',
        'page' => $_GET['page'] ?? 1,
        'limit' => $_GET['limit'] ?? 20,
    ], adminUploadBaseUrl());

    adminJsonResponse([
        'success' => true,
        'data' => $result,
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load products: ' . $e->getMessage(),
    ], 500);
}
