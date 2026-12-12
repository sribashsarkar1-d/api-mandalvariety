<?php
require_once __DIR__ . '/../_bootstrap.php';

$admin = requireAdminAuth($conn);

try {
    $search = trim((string)($_GET['search'] ?? ''));
    $page = max(1, (int)($_GET['page'] ?? 1));
    $limit = max(1, min(100, (int)($_GET['limit'] ?? 20)));
    $offset = ($page - 1) * $limit;

    $where = ["u.role = 'customer'"];
    $params = [];

    if ($search !== '') {
        $where[] = "(u.name LIKE :s1 OR u.email LIKE :s2 OR u.phone LIKE :s3 OR u.pincode LIKE :s4)";
        $pattern = '%' . $search . '%';
        $params[':s1'] = $pattern;
        $params[':s2'] = $pattern;
        $params[':s3'] = $pattern;
        $params[':s4'] = $pattern;
    }

    $whereSql = 'WHERE ' . implode(' AND ', $where);

    $countStmt = $conn->prepare("SELECT COUNT(*) FROM users u $whereSql");
    foreach ($params as $k => $v) {
        $countStmt->bindValue($k, $v);
    }
    $countStmt->execute();
    $total = (int)$countStmt->fetchColumn();

    $sql = "
        SELECT u.id, u.name, u.email, u.phone, u.city, u.state, u.pincode, u.is_active, u.created_at,
               COUNT(o.id) AS total_orders,
               COALESCE(SUM(CASE WHEN o.status != 'cancelled' THEN COALESCE(NULLIF(o.grand_total, 0), o.total_amount, 0) ELSE 0 END), 0) AS total_spent
        FROM users u
        LEFT JOIN orders o ON o.user_id = u.id
        $whereSql
        GROUP BY u.id
        ORDER BY u.id DESC
        LIMIT :limit_rows OFFSET :offset_rows
    ";
    $stmt = $conn->prepare($sql);
    foreach ($params as $k => $v) {
        $stmt->bindValue($k, $v);
    }
    $stmt->bindValue(':limit_rows', $limit, PDO::PARAM_INT);
    $stmt->bindValue(':offset_rows', $offset, PDO::PARAM_INT);
    $stmt->execute();

    $customers = $stmt->fetchAll(PDO::FETCH_ASSOC);
    foreach ($customers as &$c) {
        $c['id'] = (int)$c['id'];
        $c['is_active'] = (int)($c['is_active'] ?? 0) === 1;
        $c['total_orders'] = (int)($c['total_orders'] ?? 0);
        $c['total_spent'] = round((float)($c['total_spent'] ?? 0), 2);
    }

    adminJsonResponse([
        'success' => true,
        'data' => [
            'customers' => $customers,
            'pagination' => [
                'page' => $page,
                'limit' => $limit,
                'total' => $total,
                'total_pages' => max(1, (int)ceil($total / $limit)),
            ],
        ],
    ]);
} catch (\Throwable $e) {
    adminJsonResponse([
        'success' => false,
        'message' => 'Failed to load customers: ' . $e->getMessage(),
    ], 500);
}
