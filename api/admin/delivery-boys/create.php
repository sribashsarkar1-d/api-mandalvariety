<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed.'], 405);
}
$res = CatalogService::createDeliveryBoy($conn, readJsonInput());
adminJsonResponse([
    'success' => $res['success'],
    'message' => $res['message'],
    'data' => isset($res['id']) ? ['id' => $res['id']] : null,
], (int)$res['code']);
