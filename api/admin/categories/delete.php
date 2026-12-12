<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    adminJsonResponse(['success' => false, 'message' => 'Method not allowed.'], 405);
}

$input = readJsonInput();
$res = StoreManagementService::deleteCategory($conn, (int)($input['id'] ?? 0), (string)($input['type'] ?? 'parent'));
adminJsonResponse(['success' => $res['success'], 'message' => $res['message']], (int)$res['code']);
