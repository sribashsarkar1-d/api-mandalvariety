<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed. Use POST.'], 405);
}

$input = !empty($_POST) ? $_POST : readJsonInput();
$res = CatalogService::saveProduct($conn, $input, $_FILES, adminUploadBaseUrl());

adminJsonResponse([
    'success' => $res['success'],
    'message' => $res['message'],
    'data' => isset($res['id']) ? ['id' => $res['id']] : null,
], (int)$res['code']);
