<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$data = StoreManagementService::listCategories($conn, adminUploadBaseUrl());
adminJsonResponse(['success' => true, 'data' => $data]);
