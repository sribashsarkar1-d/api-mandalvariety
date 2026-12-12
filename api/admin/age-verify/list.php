<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$items = StoreManagementService::listAgeVerifications($conn, trim((string)($_GET['status'] ?? '')));
adminJsonResponse(['success' => true, 'data' => ['age_verifications' => $items]]);
