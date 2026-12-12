<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);
$reviews = StoreManagementService::listReviews(
    $conn,
    trim((string)($_GET['status'] ?? '')),
    trim((string)($_GET['search'] ?? ''))
);
adminJsonResponse(['success' => true, 'data' => ['reviews' => $reviews]]);
