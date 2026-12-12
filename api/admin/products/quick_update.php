<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$productId = isset($input['product_id']) ? (int)$input['product_id'] : 0;

if ($productId <= 0) {
    adminJsonResponse(['success' => false, 'message' => 'Valid product_id is required.'], 400);
}

$result = CatalogService::quickUpdateProduct($conn, $productId, $input);
adminJsonResponse([
    'success' => $result['success'],
    'message' => $result['message'],
], (int)$result['code']);
