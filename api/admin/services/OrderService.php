<?php

class OrderService
{
    public static function getDashboardStats(PDO $conn): array
    {
        $stats = $conn->query("
            SELECT
                COUNT(*) AS total_orders,
                SUM(CASE WHEN DATE(created_at) = CURDATE() THEN 1 ELSE 0 END) AS today_orders,
                SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_orders,
                SUM(CASE WHEN status = 'confirmed' THEN 1 ELSE 0 END) AS confirmed_orders,
                SUM(CASE WHEN status IN ('processing', 'preparing') THEN 1 ELSE 0 END) AS processing_orders,
                SUM(CASE WHEN status IN ('shipped', 'out_for_delivery') THEN 1 ELSE 0 END) AS active_delivery_orders,
                SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders,
                SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
                SUM(CASE WHEN payment_status = 'paid' THEN 1 ELSE 0 END) AS paid_orders,
                COALESCE(SUM(CASE WHEN status = 'delivered' THEN COALESCE(NULLIF(grand_total, 0), total_amount, 0) ELSE 0 END), 0) AS total_revenue,
                COALESCE(SUM(CASE WHEN DATE(created_at) = CURDATE() AND status != 'cancelled' THEN COALESCE(NULLIF(grand_total, 0), total_amount, 0) ELSE 0 END), 0) AS today_sales
            FROM orders
        ")->fetch(PDO::FETCH_ASSOC) ?: [];

        $totalProducts = (int)$conn->query("SELECT COUNT(*) FROM products")->fetchColumn();
        $lowStockCount = (int)$conn->query("SELECT COUNT(*) FROM products WHERE COALESCE(stock_quantity, 0) > 0 AND COALESCE(stock_quantity, 0) <= 5")->fetchColumn();
        $outOfStockCount = (int)$conn->query("SELECT COUNT(*) FROM products WHERE COALESCE(stock_quantity, 0) <= 0")->fetchColumn();
        $totalCustomers = (int)$conn->query("SELECT COUNT(*) FROM users WHERE role = 'customer'")->fetchColumn();
        $totalCategories = (int)$conn->query("SELECT COUNT(*) FROM categories")->fetchColumn();

        $onlineDeliveryBoys = 0;
        $totalDeliveryBoys = 0;
        try {
            $dbRow = $conn->query("
                SELECT COUNT(*) AS total_boys,
                       SUM(CASE WHEN is_active = 1 AND is_available = 1 THEN 1 ELSE 0 END) AS online_boys
                FROM delivery_boys
            ")->fetch(PDO::FETCH_ASSOC);
            $totalDeliveryBoys = (int)($dbRow['total_boys'] ?? 0);
            $onlineDeliveryBoys = (int)($dbRow['online_boys'] ?? 0);
        } catch (\Throwable $e) {
            // Table may not exist on fresh DB
        }

        // Last 7 days daily trend
        $chartRows = $conn->query("
            SELECT DATE(created_at) AS day_date,
                   COUNT(*) AS orders_count,
                   COALESCE(SUM(CASE WHEN status != 'cancelled' THEN COALESCE(NULLIF(grand_total, 0), total_amount, 0) ELSE 0 END), 0) AS revenue
            FROM orders
            WHERE DATE(created_at) >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
            GROUP BY DATE(created_at)
            ORDER BY day_date ASC
        ")->fetchAll(PDO::FETCH_ASSOC);

        $chartByDate = [];
        foreach ($chartRows as $r) {
            $chartByDate[$r['day_date']] = $r;
        }
        $last7Days = [];
        for ($i = 6; $i >= 0; $i--) {
            $d = date('Y-m-d', strtotime("-{$i} days"));
            $label = date('D', strtotime($d));
            $last7Days[] = [
                'date' => $d,
                'label' => $label,
                'orders' => (int)($chartByDate[$d]['orders_count'] ?? 0),
                'revenue' => round((float)($chartByDate[$d]['revenue'] ?? 0), 2),
            ];
        }

        // Action-needed / recent pending orders
        $recentOrders = $conn->query("
            SELECT o.id, o.order_number, o.total_amount, o.grand_total, o.status, o.payment_status,
                   o.tracking_status, o.assigned_delivery_id, o.created_at,
                   u.name AS customer_name, u.phone AS customer_phone,
                   d.name AS delivery_boy_name
            FROM orders o
            LEFT JOIN users u ON o.user_id = u.id
            LEFT JOIN delivery_boys d ON o.assigned_delivery_id = d.id
            ORDER BY o.id DESC
            LIMIT 8
        ")->fetchAll(PDO::FETCH_ASSOC);

        foreach ($recentOrders as &$ro) {
            $ro['id'] = (int)$ro['id'];
            $ro['grand_total'] = round((float)($ro['grand_total'] ?: $ro['total_amount'] ?: 0), 2);
            $ro['assigned_delivery_id'] = !empty($ro['assigned_delivery_id']) ? (int)$ro['assigned_delivery_id'] : null;
        }

        return [
            'kpis' => [
                'total_orders' => (int)($stats['total_orders'] ?? 0),
                'today_orders' => (int)($stats['today_orders'] ?? 0),
                'pending_orders' => (int)($stats['pending_orders'] ?? 0),
                'confirmed_orders' => (int)($stats['confirmed_orders'] ?? 0),
                'processing_orders' => (int)($stats['processing_orders'] ?? 0),
                'active_delivery_orders' => (int)($stats['active_delivery_orders'] ?? 0),
                'delivered_orders' => (int)($stats['delivered_orders'] ?? 0),
                'cancelled_orders' => (int)($stats['cancelled_orders'] ?? 0),
                'paid_orders' => (int)($stats['paid_orders'] ?? 0),
                'total_revenue' => round((float)($stats['total_revenue'] ?? 0), 2),
                'today_sales' => round((float)($stats['today_sales'] ?? 0), 2),
                'total_products' => $totalProducts,
                'low_stock_products' => $lowStockCount,
                'out_of_stock_products' => $outOfStockCount,
                'total_customers' => $totalCustomers,
                'total_categories' => $totalCategories,
                'total_delivery_boys' => $totalDeliveryBoys,
                'online_delivery_boys' => $onlineDeliveryBoys,
            ],
            'sales_chart' => $last7Days,
            'recent_orders' => $recentOrders,
        ];
    }

    public static function listOrders(PDO $conn, array $filters = []): array
    {
        $search = trim((string)($filters['search'] ?? ''));
        $status = trim((string)($filters['status'] ?? ''));
        $payment = trim((string)($filters['payment'] ?? ''));
        $dateFilter = trim((string)($filters['date_filter'] ?? ''));
        $page = max(1, (int)($filters['page'] ?? 1));
        $limit = max(1, min(100, (int)($filters['limit'] ?? 20)));
        $offset = ($page - 1) * $limit;

        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(u.name LIKE :s1 OR u.email LIKE :s2 OR u.phone LIKE :s3 OR o.order_number LIKE :s4 OR o.pincode LIKE :s5 OR CAST(o.id AS CHAR) LIKE :s6)";
            $pattern = '%' . $search . '%';
            $params[':s1'] = $pattern;
            $params[':s2'] = $pattern;
            $params[':s3'] = $pattern;
            $params[':s4'] = $pattern;
            $params[':s5'] = $pattern;
            $params[':s6'] = $pattern;
        }
        if ($status !== '' && $status !== 'all') {
            $where[] = "o.status = :status";
            $params[':status'] = $status;
        }
        if ($payment !== '' && $payment !== 'all') {
            $where[] = "o.payment_status = :payment";
            $params[':payment'] = $payment;
        }
        if ($dateFilter === 'today') {
            $where[] = "DATE(o.created_at) = CURDATE()";
        } elseif ($dateFilter === 'recent7') {
            $where[] = "DATE(o.created_at) >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)";
        } elseif ($dateFilter === 'recent30') {
            $where[] = "DATE(o.created_at) >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)";
        }

        $whereSql = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

        $countSql = "
            SELECT COUNT(DISTINCT o.id)
            FROM orders o
            LEFT JOIN users u ON o.user_id = u.id
            $whereSql
        ";
        $countStmt = $conn->prepare($countSql);
        foreach ($params as $k => $v) {
            $countStmt->bindValue($k, $v, PDO::PARAM_STR);
        }
        $countStmt->execute();
        $total = (int)$countStmt->fetchColumn();

        $sql = "
            SELECT
                o.*,
                u.name AS user_name,
                u.email AS user_email,
                u.phone AS user_phone,
                d.name AS delivery_boy_name,
                d.phone AS delivery_boy_phone,
                COUNT(oi.id) AS total_items,
                COALESCE(SUM(oi.quantity), 0) AS total_qty
            FROM orders o
            LEFT JOIN users u ON o.user_id = u.id
            LEFT JOIN delivery_boys d ON o.assigned_delivery_id = d.id
            LEFT JOIN order_items oi ON oi.order_id = o.id
            $whereSql
            GROUP BY o.id
            ORDER BY o.id DESC
            LIMIT :limit_rows OFFSET :offset_rows
        ";
        $stmt = $conn->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v, PDO::PARAM_STR);
        }
        $stmt->bindValue(':limit_rows', $limit, PDO::PARAM_INT);
        $stmt->bindValue(':offset_rows', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['user_id'] = (int)($r['user_id'] ?? 0);
            $r['total_amount'] = round((float)($r['total_amount'] ?? 0), 2);
            $r['delivery_charge'] = round((float)($r['delivery_charge'] ?? 0), 2);
            $r['tax_amount'] = round((float)($r['tax_amount'] ?? 0), 2);
            $r['grand_total'] = round((float)($r['grand_total'] ?: $r['total_amount'] ?: 0), 2);
            $r['total_items'] = (int)($r['total_items'] ?? 0);
            $r['total_qty'] = (int)($r['total_qty'] ?? 0);
            $r['assigned_delivery_id'] = !empty($r['assigned_delivery_id']) ? (int)$r['assigned_delivery_id'] : null;
        }

        return [
            'orders' => $rows,
            'pagination' => [
                'page' => $page,
                'limit' => $limit,
                'total' => $total,
                'total_pages' => max(1, (int)ceil($total / $limit)),
            ],
        ];
    }

    public static function getOrderDetails(PDO $conn, int $orderId, string $baseUploadUrl = ''): ?array
    {
        $stmt = $conn->prepare("
            SELECT
                o.*,
                u.name AS user_name,
                u.email AS user_email,
                u.phone AS user_phone,
                u.address AS user_address,
                u.city AS user_city,
                u.state AS user_state,
                u.pincode AS user_pincode,
                d.name AS delivery_boy_name,
                d.phone AS delivery_boy_phone,
                d.vehicle_type AS delivery_boy_vehicle
            FROM orders o
            LEFT JOIN users u ON o.user_id = u.id
            LEFT JOIN delivery_boys d ON o.assigned_delivery_id = d.id
            WHERE o.id = ?
            LIMIT 1
        ");
        $stmt->execute([$orderId]);
        $order = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$order) {
            return null;
        }

        $stmtItems = $conn->prepare("
            SELECT
                oi.*,
                p.name AS product_name,
                p.sku AS product_sku,
                p.images AS product_images,
                p.stock_quantity AS current_stock,
                c.name AS category_name
            FROM order_items oi
            LEFT JOIN products p ON oi.product_id = p.id
            LEFT JOIN categories c ON p.category_id = c.id
            WHERE oi.order_id = ?
            ORDER BY oi.id ASC
        ");
        $stmtItems->execute([$orderId]);
        $rawItems = $stmtItems->fetchAll(PDO::FETCH_ASSOC);

        $itemsSubtotal = 0.0;
        $totalQty = 0;
        $items = [];
        foreach ($rawItems as $item) {
            $qty = (int)($item['quantity'] ?? 0);
            $price = (float)($item['price'] ?? $item['unit_price'] ?? 0);
            $lineTotal = $price * $qty;
            $itemsSubtotal += $lineTotal;
            $totalQty += $qty;

            $imgUrl = '';
            if (!empty($item['product_images'])) {
                $decoded = json_decode((string)$item['product_images'], true);
                $first = (json_last_error() === JSON_ERROR_NONE && is_array($decoded) && !empty($decoded[0]))
                    ? trim((string)$decoded[0])
                    : trim(explode(',', (string)$item['product_images'])[0] ?? '');
                if ($first !== '') {
                    $imgUrl = (str_starts_with($first, 'http://') || str_starts_with($first, 'https://'))
                        ? $first
                        : rtrim($baseUploadUrl, '/') . '/' . ltrim($first, '/');
                }
            }

            $items[] = [
                'id' => (int)$item['id'],
                'product_id' => (int)($item['product_id'] ?? 0),
                'product_name' => (string)($item['product_name'] ?? 'Product'),
                'sku' => (string)($item['product_sku'] ?? ''),
                'category_name' => (string)($item['category_name'] ?? ''),
                'quantity' => $qty,
                'unit_price' => round($price, 2),
                'line_total' => round($lineTotal, 2),
                'current_stock' => isset($item['current_stock']) ? (int)$item['current_stock'] : null,
                'image_url' => $imgUrl,
            ];
        }

        // Clean coordinates & address
        $lat = isset($order['latitude']) && is_numeric($order['latitude']) && (float)$order['latitude'] != 0.0 ? (float)$order['latitude'] : null;
        $lng = isset($order['longitude']) && is_numeric($order['longitude']) && (float)$order['longitude'] != 0.0 ? (float)$order['longitude'] : null;

        $deliveryCharge = round((float)($order['delivery_charge'] ?? 0), 2);
        $taxAmount = round((float)($order['tax_amount'] ?? 0), 2);
        $grandTotal = round((float)($order['grand_total'] ?: ($itemsSubtotal + $deliveryCharge + $taxAmount)), 2);

        return [
            'id' => (int)$order['id'],
            'order_number' => (string)($order['order_number'] ?? ('ORD-' . $order['id'])),
            'status' => (string)($order['status'] ?? 'pending'),
            'tracking_status' => (string)($order['tracking_status'] ?? 'ordered'),
            'payment_status' => (string)($order['payment_status'] ?? 'pending'),
            'delivery_boy_status' => (string)($order['delivery_boy_status'] ?? ''),
            'admin_remark' => (string)($order['admin_remark'] ?? ''),
            'notes' => (string)($order['notes'] ?? ''),
            'created_at' => (string)($order['created_at'] ?? ''),
            'updated_at' => (string)($order['updated_at'] ?? ''),
            'customer' => [
                'id' => (int)($order['user_id'] ?? 0),
                'name' => (string)($order['user_name'] ?? 'Customer'),
                'email' => (string)($order['user_email'] ?? ''),
                'phone' => (string)($order['user_phone'] ?? ''),
            ],
            'shipping' => [
                'address' => (string)($order['delivery_address'] ?: $order['user_address'] ?: ''),
                'pincode' => (string)($order['pincode'] ?: $order['user_pincode'] ?: ''),
                'latitude' => $lat,
                'longitude' => $lng,
            ],
            'delivery_partner' => !empty($order['assigned_delivery_id']) ? [
                'id' => (int)$order['assigned_delivery_id'],
                'name' => (string)($order['delivery_boy_name'] ?? 'Assigned Partner'),
                'phone' => (string)($order['delivery_boy_phone'] ?? ''),
                'vehicle_type' => (string)($order['delivery_boy_vehicle'] ?? ''),
            ] : null,
            'summary' => [
                'total_items' => count($items),
                'total_qty' => $totalQty,
                'items_subtotal' => round($itemsSubtotal, 2),
                'delivery_charge' => $deliveryCharge,
                'tax_amount' => $taxAmount,
                'grand_total' => $grandTotal,
            ],
            'items' => $items,
        ];
    }

    public static function updateOrder(PDO $conn, int $orderId, array $input): array
    {
        $stmt = $conn->prepare("SELECT * FROM orders WHERE id = ? LIMIT 1");
        $stmt->execute([$orderId]);
        $order = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$order) {
            return ['success' => false, 'code' => 404, 'message' => 'Order not found.'];
        }

        $allowedStatuses = ['pending', 'confirmed', 'processing', 'preparing', 'shipped', 'out_for_delivery', 'delivered', 'cancelled', 'returned'];
        $allowedTracking = ['ordered', 'packed', 'shipped', 'on_the_way', 'out_for_delivery', 'delivered', 'cancelled'];
        $allowedPayments = ['pending', 'paid', 'failed', 'refunded'];

        $newStatus = isset($input['status']) ? strtolower(trim((string)$input['status'])) : (string)($order['status'] ?? 'pending');
        $newTracking = isset($input['tracking_status']) ? strtolower(trim((string)$input['tracking_status'])) : (string)($order['tracking_status'] ?? 'ordered');
        $newPayment = isset($input['payment_status']) ? strtolower(trim((string)$input['payment_status'])) : (string)($order['payment_status'] ?? 'pending');
        $remark = array_key_exists('admin_remark', $input) ? trim((string)$input['admin_remark']) : (string)($order['admin_remark'] ?? '');

        if (!in_array($newStatus, $allowedStatuses, true)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid order status value.'];
        }
        if ($newTracking !== '' && !in_array($newTracking, $allowedTracking, true)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid tracking status value.'];
        }
        if (!in_array($newPayment, $allowedPayments, true)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid payment status value.'];
        }

        $updateFields = [];
        $updateParams = [];

        if (array_key_exists('status', $order)) {
            $updateFields[] = "status = ?";
            $updateParams[] = $newStatus;
        }
        if (array_key_exists('tracking_status', $order)) {
            $updateFields[] = "tracking_status = ?";
            $updateParams[] = $newTracking;
        }
        if (array_key_exists('payment_status', $order)) {
            $updateFields[] = "payment_status = ?";
            $updateParams[] = $newPayment;
        }
        if (array_key_exists('admin_remark', $order)) {
            $updateFields[] = "admin_remark = ?";
            $updateParams[] = $remark;
        }

        if (array_key_exists('assigned_delivery_id', $input)) {
            $assignedId = ($input['assigned_delivery_id'] === '' || $input['assigned_delivery_id'] === null || (int)$input['assigned_delivery_id'] <= 0)
                ? null
                : (int)$input['assigned_delivery_id'];
            $updateFields[] = "assigned_delivery_id = ?";
            $updateParams[] = $assignedId;

            if ($assignedId !== null && array_key_exists('delivery_boy_status', $order) && empty($order['delivery_boy_status'])) {
                $updateFields[] = "delivery_boy_status = ?";
                $updateParams[] = 'assigned';
            }
        }

        if (array_key_exists('updated_at', $order)) {
            $updateFields[] = "updated_at = NOW()";
        }

        $conn->beginTransaction();
        try {
            $updateParams[] = $orderId;
            $sql = "UPDATE orders SET " . implode(', ', $updateFields) . " WHERE id = ?";
            $conn->exec("SET FOREIGN_KEY_CHECKS=0;");
            $conn->prepare($sql)->execute($updateParams);
            $conn->exec("SET FOREIGN_KEY_CHECKS=1;");
            $conn->commit();
        } catch (\Throwable $ex) {
            if ($conn->inTransaction()) {
                $conn->rollBack();
            }
            return ['success' => false, 'code' => 500, 'message' => 'Failed to update order: ' . $ex->getMessage()];
        }

        return [
            'success' => true,
            'code' => 200,
            'message' => 'Order updated successfully.',
        ];
    }
}
