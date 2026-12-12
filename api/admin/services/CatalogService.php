<?php

class CatalogService
{
    public static function listProducts(PDO $conn, array $filters = [], string $baseUploadUrl = ''): array
    {
        $search = trim((string)($filters['search'] ?? ''));
        $status = trim((string)($filters['status'] ?? ''));
        $categoryId = (int)($filters['category_id'] ?? 0);
        $sort = trim((string)($filters['sort'] ?? 'latest'));
        $page = max(1, (int)($filters['page'] ?? 1));
        $limit = max(1, min(100, (int)($filters['limit'] ?? 20)));
        $offset = ($page - 1) * $limit;

        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(p.name LIKE :s1 OR p.slug LIKE :s2 OR p.sku LIKE :s3)";
            $pattern = '%' . $search . '%';
            $params[':s1'] = $pattern;
            $params[':s2'] = $pattern;
            $params[':s3'] = $pattern;
        }
        if ($categoryId > 0) {
            $where[] = "p.category_id = :cat_id";
            $params[':cat_id'] = $categoryId;
        }

        if ($status === 'active') {
            $where[] = "p.is_active = 1";
        } elseif ($status === 'inactive') {
            $where[] = "p.is_active = 0";
        } elseif ($status === 'instock') {
            $where[] = "COALESCE(p.stock_quantity, 0) > 0";
        } elseif ($status === 'outstock') {
            $where[] = "COALESCE(p.stock_quantity, 0) <= 0";
        } elseif ($status === 'lowstock') {
            $where[] = "COALESCE(p.stock_quantity, 0) > 0 AND COALESCE(p.stock_quantity, 0) <= 5";
        }

        $whereSql = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

        $orderBy = match ($sort) {
            'qty_low' => 'COALESCE(p.stock_quantity, 0) ASC, p.id DESC',
            'qty_high' => 'COALESCE(p.stock_quantity, 0) DESC, p.id DESC',
            'price_low' => 'COALESCE(p.price, 0) ASC, p.id DESC',
            'price_high' => 'COALESCE(p.price, 0) DESC, p.id DESC',
            'name_az' => 'p.name ASC',
            default => 'p.id DESC',
        };

        $countStmt = $conn->prepare("SELECT COUNT(*) FROM products p $whereSql");
        foreach ($params as $k => $v) {
            $countStmt->bindValue($k, $v);
        }
        $countStmt->execute();
        $total = (int)$countStmt->fetchColumn();

        $sql = "
            SELECT p.*, c.name AS category_name
            FROM products p
            LEFT JOIN categories c ON c.id = p.category_id
            $whereSql
            ORDER BY $orderBy
            LIMIT :limit_rows OFFSET :offset_rows
        ";
        $stmt = $conn->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue(':limit_rows', $limit, PDO::PARAM_INT);
        $stmt->bindValue(':offset_rows', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        $products = [];
        foreach ($rows as $row) {
            $imgUrl = '';
            if (!empty($row['images'])) {
                $decoded = json_decode((string)$row['images'], true);
                $first = (json_last_error() === JSON_ERROR_NONE && is_array($decoded) && !empty($decoded[0]))
                    ? trim((string)$decoded[0])
                    : trim(explode(',', (string)$row['images'])[0] ?? '');
                if ($first !== '') {
                    $imgUrl = (str_starts_with($first, 'http://') || str_starts_with($first, 'https://'))
                        ? $first
                        : rtrim($baseUploadUrl, '/') . '/' . ltrim($first, '/');
                }
            }

            $products[] = [
                'id' => (int)$row['id'],
                'name' => (string)$row['name'],
                'sku' => (string)($row['sku'] ?? ''),
                'description' => (string)($row['description'] ?? ''),
                'weight' => isset($row['weight']) && $row['weight'] !== null ? (float)$row['weight'] : null,
                'category_id' => (int)($row['category_id'] ?? 0),
                'category_name' => (string)($row['category_name'] ?? 'Uncategorized'),
                'price' => round((float)($row['price'] ?? 0), 2),
                'discount_price' => isset($row['discount_price']) && $row['discount_price'] !== null ? round((float)$row['discount_price'], 2) : null,
                'stock_quantity' => (int)($row['stock_quantity'] ?? $row['stock'] ?? 0),
                'is_active' => (int)($row['is_active'] ?? 1) === 1,
                'image_url' => $imgUrl,
            ];
        }

        return [
            'products' => $products,
            'pagination' => [
                'page' => $page,
                'limit' => $limit,
                'total' => $total,
                'total_pages' => max(1, (int)ceil($total / $limit)),
            ],
        ];
    }

    public static function quickUpdateProduct(PDO $conn, int $productId, array $input): array
    {
        $stmt = $conn->prepare("SELECT id FROM products WHERE id = ? LIMIT 1");
        $stmt->execute([$productId]);
        if (!$stmt->fetch()) {
            return ['success' => false, 'code' => 404, 'message' => 'Product not found.'];
        }

        $fields = [];
        $params = [];

        if (isset($input['stock_quantity']) && is_numeric($input['stock_quantity'])) {
            $qty = max(0, (int)$input['stock_quantity']);
            $fields[] = "stock_quantity = ?";
            $params[] = $qty;
            $fields[] = "stock = ?";
            $params[] = $qty;
        }
        if (isset($input['price']) && is_numeric($input['price'])) {
            $fields[] = "price = ?";
            $params[] = max(0, (float)$input['price']);
        }
        if (array_key_exists('discount_price', $input)) {
            $dp = ($input['discount_price'] === '' || $input['discount_price'] === null) ? null : max(0, (float)$input['discount_price']);
            $fields[] = "discount_price = ?";
            $params[] = $dp;
        }
        if (isset($input['is_active'])) {
            $fields[] = "is_active = ?";
            $params[] = ((int)$input['is_active'] === 1 || $input['is_active'] === true) ? 1 : 0;
        }

        if (empty($fields)) {
            return ['success' => false, 'code' => 400, 'message' => 'No fields provided to update.'];
        }

        $fields[] = "updated_at = NOW()";
        $params[] = $productId;

        $sql = "UPDATE products SET " . implode(', ', $fields) . " WHERE id = ?";
        $conn->prepare($sql)->execute($params);

        return ['success' => true, 'code' => 200, 'message' => 'Product updated successfully.'];
    }

    public static function saveProduct(PDO $conn, array $input, array $uploadedFiles = [], string $baseUploadUrl = ''): array
    {
        $id = isset($input['id']) ? (int)$input['id'] : 0;
        $name = trim((string)($input['name'] ?? ''));
        $description = trim((string)($input['description'] ?? ''));
        $price = isset($input['price']) && is_numeric($input['price']) ? (float)$input['price'] : -1;
        $discountPrice = isset($input['discount_price']) && $input['discount_price'] !== '' && is_numeric($input['discount_price'])
            ? (float)$input['discount_price']
            : null;
        $stockQty = max(0, (int)($input['stock_quantity'] ?? 0));
        $categoryId = (int)($input['category_id'] ?? 0);
        $weight = isset($input['weight']) && $input['weight'] !== '' && is_numeric($input['weight']) ? (float)$input['weight'] : null;
        $skuInput = trim((string)($input['sku'] ?? ''));
        $isActive = isset($input['is_active']) ? (((int)$input['is_active'] === 1 || $input['is_active'] === true || $input['is_active'] === 'true') ? 1 : 0) : 1;

        if ($name === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Product name is required.'];
        }
        if ($price < 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Valid product price is required.'];
        }
        if ($categoryId <= 0) {
            // Fallback to first available category
            $firstCat = $conn->query("SELECT id FROM categories ORDER BY id ASC LIMIT 1")->fetchColumn();
            $categoryId = $firstCat ? (int)$firstCat : 0;
        }

        // Handle uploaded images (either single $_FILES['image'] or multi $_FILES['images'])
        $savedImages = [];
        $adminUploadDir = dirname(__DIR__, 3) . '/admin/uploads/';
        $apiUploadDir = dirname(__DIR__, 2) . '/uploads/';
        $uploadDir = is_dir(dirname(__DIR__, 3) . '/admin') ? $adminUploadDir : $apiUploadDir;
        if (!is_dir($uploadDir)) {
            @mkdir($uploadDir, 0777, true);
        }

        $filesToProcess = [];
        if (!empty($uploadedFiles['images']['name'])) {
            $names = is_array($uploadedFiles['images']['name']) ? $uploadedFiles['images']['name'] : [$uploadedFiles['images']['name']];
            $tmps = is_array($uploadedFiles['images']['tmp_name']) ? $uploadedFiles['images']['tmp_name'] : [$uploadedFiles['images']['tmp_name']];
            $errs = is_array($uploadedFiles['images']['error']) ? $uploadedFiles['images']['error'] : [$uploadedFiles['images']['error']];
            for ($i = 0; $i < count($names); $i++) {
                $filesToProcess[] = ['name' => $names[$i], 'tmp_name' => $tmps[$i] ?? '', 'error' => $errs[$i] ?? UPLOAD_ERR_NO_FILE];
            }
        } elseif (!empty($uploadedFiles['image']['name'])) {
            $filesToProcess[] = $uploadedFiles['image'];
        }

        foreach ($filesToProcess as $idx => $f) {
            if (empty($f['name']) || ($f['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
                continue;
            }
            if (($f['error'] ?? UPLOAD_ERR_OK) !== UPLOAD_ERR_OK) {
                return ['success' => false, 'code' => 400, 'message' => 'Image upload error code: ' . $f['error']];
            }
            $ext = strtolower(pathinfo((string)$f['name'], PATHINFO_EXTENSION));
            if (!in_array($ext, ['jpg', 'jpeg', 'png', 'webp'], true)) {
                return ['success' => false, 'code' => 400, 'message' => 'Only JPG, JPEG, PNG and WEBP files are allowed.'];
            }
            $newName = time() . '_' . rand(1000, 9999) . '_' . $idx . '.' . $ext;
            $dest = $uploadDir . $newName;
            $moved = is_uploaded_file($f['tmp_name']) ? move_uploaded_file($f['tmp_name'], $dest) : rename($f['tmp_name'], $dest);
            if ($moved) {
                $savedImages[] = $newName;
            }
        }

        // Generate unique slug & sku
        $baseSlug = strtolower(trim((string)preg_replace('/[\s\-]+/', '-', (string)preg_replace('/[^a-z0-9\-\s]/', '', strtolower($name))), '-')) ?: 'product';
        $slug = $baseSlug;
        $i = 1;
        while (true) {
            $st = $conn->prepare($id > 0 ? "SELECT id FROM products WHERE slug = ? AND id != ? LIMIT 1" : "SELECT id FROM products WHERE slug = ? LIMIT 1");
            $st->execute($id > 0 ? [$slug, $id] : [$slug]);
            if (!$st->fetch()) break;
            $slug = $baseSlug . '-' . $i++;
        }

        $baseSku = strtoupper($skuInput !== '' ? $skuInput : substr((string)preg_replace('/[^A-Za-z0-9]/', '', $name), 0, 5) . rand(100, 999));
        if ($baseSku === '') $baseSku = 'SKU' . time();
        $sku = $baseSku;
        $j = 1;
        while (true) {
            $st = $conn->prepare($id > 0 ? "SELECT id FROM products WHERE sku = ? AND id != ? LIMIT 1" : "SELECT id FROM products WHERE sku = ? LIMIT 1");
            $st->execute($id > 0 ? [$sku, $id] : [$sku]);
            if (!$st->fetch()) break;
            $sku = $baseSku . '-' . $j++;
        }

        if ($id > 0) {
            $sql = "UPDATE products SET name = ?, slug = ?, description = ?, price = ?, discount_price = ?, sku = ?, stock_quantity = ?, stock = ?, category_id = ?, weight = ?, is_active = ?, updated_at = NOW()";
            $params = [$name, $slug, $description, $price, $discountPrice, $sku, $stockQty, $stockQty, $categoryId, $weight, $isActive];
            if (!empty($savedImages)) {
                $sql .= ", images = ?";
                $params[] = json_encode($savedImages);
            }
            $sql .= " WHERE id = ?";
            $params[] = $id;
            $conn->prepare($sql)->execute($params);
            return ['success' => true, 'code' => 200, 'message' => 'Product updated successfully.', 'id' => $id];
        }

        $imagesJson = json_encode($savedImages);
        $conn->prepare("
            INSERT INTO products (name, slug, description, price, discount_price, sku, stock_quantity, stock, category_id, images, weight, is_active, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), NOW())
        ")->execute([$name, $slug, $description, $price, $discountPrice, $sku, $stockQty, $stockQty, $categoryId, $imagesJson, $weight, $isActive]);

        return [
            'success' => true,
            'code' => 200,
            'message' => 'Product created successfully.',
            'id' => (int)$conn->lastInsertId(),
        ];
    }

    public static function deleteProduct(PDO $conn, int $productId): array
    {
        if ($productId <= 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid product ID.'];
        }
        $conn->prepare("DELETE FROM products WHERE id = ?")->execute([$productId]);
        return ['success' => true, 'code' => 200, 'message' => 'Product deleted successfully.'];
    }

    public static function createDeliveryBoy(PDO $conn, array $input): array
    {
        $name = trim((string)($input['name'] ?? ''));
        $email = trim((string)($input['email'] ?? ''));
        $phone = trim((string)($input['phone'] ?? ''));
        $password = (string)($input['password'] ?? '');
        $vehicleType = trim((string)($input['vehicle_type'] ?? 'Bike'));
        $vehicleNumber = trim((string)($input['vehicle_number'] ?? ''));

        if ($name === '' || $phone === '' || $password === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Name, phone, and password are required.'];
        }
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid email format.'];
        }

        $chk = $conn->prepare("SELECT id FROM delivery_boys WHERE phone = ? OR (? != '' AND email = ?) LIMIT 1");
        $chk->execute([$phone, $email, $email]);
        if ($chk->fetch()) {
            return ['success' => false, 'code' => 409, 'message' => 'Delivery partner with this phone or email already exists.'];
        }

        $hash = password_hash($password, PASSWORD_BCRYPT);
        $conn->prepare("
            INSERT INTO delivery_boys (name, email, phone, password, vehicle_type, vehicle_number, is_active, is_available, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, 1, 0, NOW(), NOW())
        ")->execute([$name, $email, $phone, $hash, $vehicleType, $vehicleNumber]);

        return [
            'success' => true,
            'code' => 200,
            'message' => 'Delivery partner added successfully.',
            'id' => (int)$conn->lastInsertId(),
        ];
    }

    public static function listDeliveryBoys(PDO $conn, string $search = ''): array
    {
        $where = '';
        $params = [];
        if (trim($search) !== '') {
            $where = "WHERE (d.name LIKE ? OR d.phone LIKE ? OR d.email LIKE ?)";
            $pattern = '%' . trim($search) . '%';
            $params = [$pattern, $pattern, $pattern];
        }

        $sql = "
            SELECT d.id, d.name, d.email, d.phone, d.vehicle_type, d.vehicle_number,
                   d.is_active, d.is_available, d.created_at,
                   COUNT(CASE WHEN o.status NOT IN ('delivered', 'cancelled', 'returned') THEN 1 END) AS active_orders_count,
                   COUNT(CASE WHEN o.status = 'delivered' THEN 1 END) AS completed_orders_count
            FROM delivery_boys d
            LEFT JOIN orders o ON o.assigned_delivery_id = d.id
            $where
            GROUP BY d.id
            ORDER BY d.is_available DESC, d.is_active DESC, d.name ASC
        ";
        $stmt = $conn->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['is_active'] = (int)($r['is_active'] ?? 0) === 1;
            $r['is_available'] = (int)($r['is_available'] ?? 0) === 1;
            $r['active_orders_count'] = (int)($r['active_orders_count'] ?? 0);
            $r['completed_orders_count'] = (int)($r['completed_orders_count'] ?? 0);
        }

        return $rows;
    }

    public static function toggleDeliveryBoyActive(PDO $conn, int $deliveryBoyId): array
    {
        $stmt = $conn->prepare("SELECT id, is_active FROM delivery_boys WHERE id = ? LIMIT 1");
        $stmt->execute([$deliveryBoyId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return ['success' => false, 'code' => 404, 'message' => 'Delivery partner not found.'];
        }
        $newState = ((int)$row['is_active'] === 1) ? 0 : 1;
        $conn->prepare("UPDATE delivery_boys SET is_active = ?, updated_at = NOW() WHERE id = ?")->execute([$newState, $deliveryBoyId]);
        return [
            'success' => true,
            'code' => 200,
            'message' => 'Delivery partner status updated.',
            'is_active' => $newState === 1,
        ];
    }
}
