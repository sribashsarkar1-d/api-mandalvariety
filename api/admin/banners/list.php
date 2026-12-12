<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$banners = StoreManagementService::listBanners($conn, adminUploadBaseUrl());
adminJsonResponse(['success' => true, 'data' => ['banners' => $banners]]);
