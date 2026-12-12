<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = readJsonInput();
$id = (int)($input['id'] ?? 0);
$res = CatalogService::deleteProduct($conn, $id);
adminJsonResponse(['success' => $res['success'], 'message' => $res['message']], (int)$res['code']);
