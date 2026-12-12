<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

adminJsonResponse([
    'success' => true,
    'data' => [
        'admin' => [
            'id' => $admin['id'],
            'name' => $admin['name'],
            'email' => $admin['email'],
            'phone' => $admin['phone'],
            'role' => $admin['role'],
            'profile_image' => $admin['profile_image'],
            'token_expires_at' => $admin['token_expires_at'],
        ],
    ],
]);
