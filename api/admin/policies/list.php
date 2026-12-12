<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$policies = StoreManagementService::listPolicies($conn);
adminJsonResponse(['success' => true, 'data' => ['policies' => $policies]]);
