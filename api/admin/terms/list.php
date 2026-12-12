<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$terms = StoreManagementService::listTerms($conn);
adminJsonResponse(['success' => true, 'data' => ['terms' => $terms]]);
