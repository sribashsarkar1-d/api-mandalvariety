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
            SELECT p.*,
                   c.name AS category_name,
                   cc.name AS child_category_name,
                   o.offer_name,
                   o.offer_type,
                   o.offer_value,
                   o.start_date AS offer_start,
                   o.end_date AS offer_end,
                   o.priority AS offer_priority,
                   o.product_id AS offer_product_id,
                   o.category_id AS offer_category_id
            FROM products p
            LEFT JOIN categories c ON c.id = p.category_id
            LEFT JOIN child_categories cc ON cc.id = p.subcategory_id
            LEFT JOIN offers o ON (o.product_id = p.id OR o.category_id = p.category_id)
            $whereSql
            GROUP BY p.id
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
            $rawFiles = [];
            if (!empty($row['images'])) {
                $decoded = json_decode((string)$row['images'], true);
                if (json_last_error() === JSON_ERROR_NONE && is_array($decoded)) {
                    $rawFiles = array_values(array_filter(array_map('trim', $decoded)));
                } else {
                    $rawFiles = array_values(array_filter(array_map('trim', explode(',', (string)$row['images']))));
                }
            }

            $fullUrls = [];
            foreach ($rawFiles as $f) {
                $fullUrls[] = (str_starts_with($f, 'http://') || str_starts_with($f, 'https://'))
                    ? $f
                    : rtrim($baseUploadUrl, '/') . '/' . ltrim($f, '/');
            }
            $imgUrl = $fullUrls[0] ?? '';

            $attrs = [];
            if (!empty($row['attributes'])) {
                $decAttr = json_decode((string)$row['attributes'], true);
                if (is_array($decAttr)) {
                    $attrs = $decAttr;
                }
            }

            $legacyCatId = (int)($row['category_id'] ?? 0);
            $parentCatId = function_exists('getParentCategoryFromLegacy')
                ? (int)(getParentCategoryFromLegacy($conn, $legacyCatId) ?? 0)
                : 0;

            $offerTarget = !empty($row['offer_category_id']) && empty($row['offer_product_id']) ? 'category' : 'product';

            $products[] = [
                'id' => (int)$row['id'],
                'name' => (string)$row['name'],
                'sku' => (string)($row['sku'] ?? ''),
                'description' => (string)($row['description'] ?? ''),
                'weight' => isset($row['weight']) && $row['weight'] !== null ? (float)$row['weight'] : null,
                'category_id' => $legacyCatId,
                'parent_category_id' => $parentCatId,
                'subcategory_id' => !empty($row['subcategory_id']) ? (int)$row['subcategory_id'] : null,
                'category_name' => (string)($row['category_name'] ?? 'Uncategorized'),
                'child_category_name' => (string)($row['child_category_name'] ?? ''),
                'price' => round((float)($row['price'] ?? 0), 2),
                'discount_price' => isset($row['discount_price']) && $row['discount_price'] !== null ? round((float)$row['discount_price'], 2) : null,
                'stock_quantity' => (int)($row['stock_quantity'] ?? 0),
                'stock' => (int)($row['stock'] ?? $row['stock_quantity'] ?? 0),
                'is_active' => (int)($row['is_active'] ?? 1) === 1,
                'image_url' => $imgUrl,
                'images' => $fullUrls,
                'image_files' => $rawFiles,
                'attributes' => [
                    'brand' => (string)($attrs['Brand'] ?? ''),
                    'size' => (string)($attrs['Size'] ?? ''),
                    'food_type' => (string)($attrs['Food Type'] ?? ''),
                    'expiry' => (string)($attrs['Expiry Date'] ?? ''),
                ],
                'offer' => [
                    'offer_name' => (string)($row['offer_name'] ?? ''),
                    'offer_type' => (string)($row['offer_type'] ?? 'none'),
                    'offer_value' => isset($row['offer_value']) && $row['offer_value'] !== null ? (float)$row['offer_value'] : null,
                    'offer_target' => $offerTarget,
                    'priority' => (int)($row['offer_priority'] ?? 0),
                    'start_date' => !empty($row['offer_start']) ? substr((string)$row['offer_start'], 0, 10) : '',
                    'end_date' => !empty($row['offer_end']) ? substr((string)$row['offer_end'], 0, 10) : '',
                ],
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
        $stockQty = max(0, (int)($input['stock_quantity'] ?? 0));
        $stock = isset($input['stock']) && is_numeric($input['stock']) ? max(0, (int)$input['stock']) : $stockQty;

        $parentCategoryId = (int)($input['parent_category_id'] ?? 0);
        $subcategoryId = (int)($input['subcategory_id'] ?? 0);
        $categoryId = (int)($input['category_id'] ?? 0);
        if ($parentCategoryId > 0) {
            if (function_exists('getOrCreateLegacyCategoryId')) {
                $mapped = (int)getOrCreateLegacyCategoryId($conn, $parentCategoryId);
                if ($mapped > 0) $categoryId = $mapped;
            } elseif (function_exists('getLegacyCategoryId')) {
                $mapped = (int)getLegacyCategoryId($conn, $parentCategoryId);
                if ($mapped > 0) $categoryId = $mapped;
            }
        }
        // Verify mapped category_id actually exists in `categories` table (prevent FK 1452 error)
        if ($categoryId > 0) {
            $chkCat = $conn->prepare("SELECT id FROM categories WHERE id = ? LIMIT 1");
            $chkCat->execute([$categoryId]);
            if (!$chkCat->fetch()) {
                $categoryId = 0;
            }
        }
        if ($categoryId <= 0 && $parentCategoryId > 0) {
            $pStmt = $conn->prepare("SELECT name, slug, description, image, is_active FROM parent_categories WHERE id = ? LIMIT 1");
            $pStmt->execute([$parentCategoryId]);
            if ($pRow = $pStmt->fetch(PDO::FETCH_ASSOC)) {
                $cMatch = $conn->prepare("SELECT id FROM categories WHERE slug = ? OR name = ? LIMIT 1");
                $cMatch->execute([$pRow['slug'], $pRow['name']]);
                $foundId = $cMatch->fetchColumn();
                if ($foundId) {
                    $categoryId = (int)$foundId;
                } else {
                    $conn->prepare("INSERT INTO categories (name, slug, description, image, is_active) VALUES (?, ?, ?, ?, ?)")
                         ->execute([$pRow['name'], $pRow['slug'], $pRow['description'], $pRow['image'], (int)($pRow['is_active'] ?? 1)]);
                    $categoryId = (int)$conn->lastInsertId();
                }
            }
        }
        if ($categoryId <= 0) {
            $firstCat = $conn->query("SELECT id FROM categories ORDER BY id ASC LIMIT 1")->fetchColumn();
            $categoryId = $firstCat ? (int)$firstCat : 0;
        }

        $weight = isset($input['weight']) && $input['weight'] !== '' && is_numeric($input['weight']) ? (float)$input['weight'] : null;
        $skuInput = trim((string)($input['sku'] ?? ''));
        $isActive = isset($input['is_active']) ? (((int)$input['is_active'] === 1 || $input['is_active'] === true || $input['is_active'] === 'true') ? 1 : 0) : 1;

        // Offer fields
        $offerName = trim((string)($input['offer_name'] ?? ''));
        $offerType = trim((string)($input['offer_type'] ?? 'none'));
        if (!in_array($offerType, ['none', 'flat', 'percent'], true)) {
            $offerType = 'none';
        }
        $offerValue = isset($input['offer_value']) && $input['offer_value'] !== '' && is_numeric($input['offer_value']) ? (float)$input['offer_value'] : null;
        $offerTarget = in_array($input['offer_target'] ?? 'product', ['product', 'category'], true) ? $input['offer_target'] : 'product';
        $priority = (int)($input['priority'] ?? 0);
        $offerStart = trim((string)($input['offer_start'] ?? ''));
        $offerEnd = trim((string)($input['offer_end'] ?? ''));

        if ($name === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Product name is required.'];
        }
        if ($price < 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Valid product price is required.'];
        }
        if ($offerType !== 'none') {
            if ($offerName === '') {
                return ['success' => false, 'code' => 400, 'message' => 'Offer name is required when offer type is active.'];
            }
            if ($offerValue === null || $offerValue <= 0) {
                return ['success' => false, 'code' => 400, 'message' => 'Valid offer value is required.'];
            }
            if ($offerType === 'percent' && $offerValue > 100) {
                return ['success' => false, 'code' => 400, 'message' => 'Percentage offer cannot exceed 100%.'];
            }
            if ($offerStart !== '' && $offerEnd !== '' && $offerStart > $offerEnd) {
                return ['success' => false, 'code' => 400, 'message' => 'Offer end date must be after start date.'];
            }
        }

        // Calculate discount price identically to admin/products/create.php
        $discountPrice = null;
        if ($offerType === 'flat' && $offerValue !== null && $offerValue > 0) {
            $discountPrice = max(0, round($price - $offerValue, 2));
        } elseif ($offerType === 'percent' && $offerValue !== null && $offerValue > 0) {
            $discountPrice = max(0, round($price - (($price * $offerValue) / 100), 2));
        } elseif (isset($input['discount_price']) && $input['discount_price'] !== '' && is_numeric($input['discount_price'])) {
            $discountPrice = (float)$input['discount_price'];
        }

        // Attributes JSON
        $attributesArray = [];
        if (trim((string)($input['attr_brand'] ?? '')) !== '') $attributesArray['Brand'] = trim((string)$input['attr_brand']);
        if (trim((string)($input['attr_size'] ?? '')) !== '') $attributesArray['Size'] = trim((string)$input['attr_size']);
        if (trim((string)($input['attr_expiry'] ?? '')) !== '') $attributesArray['Expiry Date'] = trim((string)$input['attr_expiry']);
        if (trim((string)($input['attr_food_type'] ?? '')) !== '') $attributesArray['Food Type'] = trim((string)$input['attr_food_type']);
        $attributesJson = !empty($attributesArray) ? json_encode($attributesArray) : null;

        // Preserve existing images if provided during edit
        $finalImages = [];
        if (!empty($input['existing_images'])) {
            $decodedExisting = is_array($input['existing_images'])
                ? $input['existing_images']
                : json_decode((string)$input['existing_images'], true);
            if (is_array($decodedExisting)) {
                foreach ($decodedExisting as $ex) {
                    $ex = trim((string)$ex);
                    if ($ex !== '') $finalImages[] = $ex;
                }
            }
        }

        // Handle newly uploaded images (either single $_FILES['image'] or multi $_FILES['images'])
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

        $finalImages = array_values(array_unique(array_merge($finalImages, $savedImages)));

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

        $conn->beginTransaction();
        try {
            if ($id > 0) {
                $existingRow = $conn->prepare("SELECT category_id, images FROM products WHERE id = ? LIMIT 1");
                $existingRow->execute([$id]);
                $oldProd = $existingRow->fetch(PDO::FETCH_ASSOC);

                // If client did not send existing_images key at all, keep previous images + append new uploads
                if (!array_key_exists('existing_images', $input) && empty($savedImages) && !empty($oldProd['images'])) {
                    $imagesJson = (string)$oldProd['images'];
                } elseif (!array_key_exists('existing_images', $input) && !empty($savedImages) && !empty($oldProd['images'])) {
                    $oldArr = json_decode((string)$oldProd['images'], true);
                    $merged = is_array($oldArr) ? array_values(array_unique(array_merge($oldArr, $savedImages))) : $savedImages;
                    $imagesJson = json_encode($merged);
                } else {
                    $imagesJson = json_encode($finalImages);
                }

                $conn->prepare("
                    UPDATE products
                    SET name = ?, slug = ?, description = ?, price = ?, discount_price = ?, sku = ?,
                        stock_quantity = ?, stock = ?, category_id = ?, subcategory_id = ?,
                        images = ?, weight = ?, is_active = ?, attributes = ?, updated_at = NOW()
                    WHERE id = ?
                ")->execute([
                    $name, $slug, $description, $price, $discountPrice, $sku,
                    $stockQty, $stock, $categoryId, ($subcategoryId > 0 ? $subcategoryId : null),
                    $imagesJson, $weight, $isActive, $attributesJson, $id,
                ]);

                $productId = $id;
                $oldCatId = (int)($oldProd['category_id'] ?? $categoryId);
                $conn->prepare("DELETE FROM offers WHERE product_id = ? OR category_id = ?")->execute([$productId, $oldCatId]);
            } else {
                $imagesJson = json_encode($finalImages);
                $conn->prepare("
                    INSERT INTO products
                    (name, slug, description, price, discount_price, sku, stock_quantity, stock, category_id, subcategory_id, images, weight, is_active, attributes, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), NOW())
                ")->execute([
                    $name, $slug, $description, $price, $discountPrice, $sku,
                    $stockQty, $stock, $categoryId, ($subcategoryId > 0 ? $subcategoryId : null),
                    $imagesJson, $weight, $isActive, $attributesJson,
                ]);
                $productId = (int)$conn->lastInsertId();
            }

            if ($offerType !== 'none' && $offerValue !== null && $offerValue > 0) {
                $conn->prepare("
                    INSERT INTO offers (product_id, category_id, offer_name, offer_type, offer_value, start_date, end_date, priority)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ")->execute([
                    $offerTarget === 'product' ? $productId : null,
                    $offerTarget === 'category' ? $categoryId : null,
                    $offerName,
                    $offerType,
                    $offerValue,
                    $offerStart !== '' ? $offerStart : null,
                    $offerEnd !== '' ? $offerEnd : null,
                    $priority,
                ]);
            }

            $conn->commit();
            return [
                'success' => true,
                'code' => 200,
                'message' => $id > 0 ? 'Product updated successfully.' : 'Product created successfully.',
                'id' => $productId,
            ];
        } catch (\Throwable $e) {
            if ($conn->inTransaction()) {
                $conn->rollBack();
            }
            return ['success' => false, 'code' => 500, 'message' => 'Failed to save product: ' . $e->getMessage()];
        }
    }

    public static function deleteProduct(PDO $conn, int $productId): array
    {
        if ($productId <= 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid product ID.'];
        }
        $conn->prepare("DELETE FROM products WHERE id = ?")->execute([$productId]);
        return ['success' => true, 'code' => 200, 'message' => 'Product deleted successfully.'];
    }

    private static function getDeliveryBoysColumns(PDO $conn): array
    {
        $cols = [];
        $stmt = $conn->query("SHOW COLUMNS FROM delivery_boys");
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
            $cols[strtolower((string)$row['Field'])] = $row;
        }
        return $cols;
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
        if (strlen($password) < 4) {
            return ['success' => false, 'code' => 400, 'message' => 'Password must be at least 4 characters.'];
        }
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid email format.'];
        }

        if ($email !== '') {
            $chk = $conn->prepare("SELECT id FROM delivery_boys WHERE phone = ? OR email = ? LIMIT 1");
            $chk->execute([$phone, $email]);
        } else {
            $chk = $conn->prepare("SELECT id FROM delivery_boys WHERE phone = ? LIMIT 1");
            $chk->execute([$phone]);
        }
        if ($chk->fetch()) {
            return ['success' => false, 'code' => 409, 'message' => 'Delivery partner with this phone or email already exists.'];
        }

        $cols = self::getDeliveryBoysColumns($conn);
        $emailNullable = isset($cols['email']) && strtoupper((string)($cols['email']['Null'] ?? 'NO')) === 'YES';

        if ($email === '' && !$emailNullable && !$conn->inTransaction()) {
            try {
                $conn->exec("ALTER TABLE delivery_boys MODIFY COLUMN email VARCHAR(150) NULL");
                $conn->exec("UPDATE delivery_boys SET email = NULL WHERE email = ''");
                $emailNullable = true;
            } catch (\Throwable $e) {
                $emailNullable = false;
            }
        }

        if ($email !== '') {
            $dbEmail = $email;
        } elseif ($emailNullable) {
            $dbEmail = null;
        } else {
            $digits = preg_replace('/\D+/', '', $phone) ?: 'user';
            $dbEmail = 'partner.' . $digits . '.' . substr(bin2hex(random_bytes(3)), 0, 6) . '@mandal-variety.local';
        }

        $hash = password_hash($password, PASSWORD_BCRYPT);

        $insertData = [
            'name' => $name,
            'email' => $dbEmail,
            'phone' => $phone,
            'password' => $hash,
        ];
        if (array_key_exists('vehicle_type', $cols)) {
            $insertData['vehicle_type'] = $vehicleType;
        }
        if (array_key_exists('vehicle_number', $cols)) {
            $insertData['vehicle_number'] = $vehicleNumber;
        }
        if (array_key_exists('is_active', $cols)) {
            $insertData['is_active'] = 1;
        }
        if (array_key_exists('is_available', $cols)) {
            $insertData['is_available'] = 0;
        }
        $now = date('Y-m-d H:i:s');
        if (array_key_exists('created_at', $cols)) {
            $insertData['created_at'] = $now;
        }
        if (array_key_exists('updated_at', $cols)) {
            $insertData['updated_at'] = $now;
        }

        $fieldList = implode(', ', array_keys($insertData));
        $placeholders = implode(', ', array_fill(0, count($insertData), '?'));

        try {
            $conn->prepare("INSERT INTO delivery_boys ($fieldList) VALUES ($placeholders)")
                ->execute(array_values($insertData));
        } catch (\PDOException $e) {
            if ((string)$e->getCode() === '23000') {
                return ['success' => false, 'code' => 409, 'message' => 'Delivery partner with this phone or email already exists.'];
            }
            return ['success' => false, 'code' => 500, 'message' => 'Database error while saving partner: ' . $e->getMessage()];
        }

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
            $r['email'] = (string)($r['email'] ?? '');
            $r['vehicle_type'] = (string)($r['vehicle_type'] ?? '');
            $r['vehicle_number'] = (string)($r['vehicle_number'] ?? '');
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
        $cols = self::getDeliveryBoysColumns($conn);
        if (array_key_exists('updated_at', $cols)) {
            $conn->prepare("UPDATE delivery_boys SET is_active = ?, updated_at = NOW() WHERE id = ?")->execute([$newState, $deliveryBoyId]);
        } else {
            $conn->prepare("UPDATE delivery_boys SET is_active = ? WHERE id = ?")->execute([$newState, $deliveryBoyId]);
        }
        return [
            'success' => true,
            'code' => 200,
            'message' => 'Delivery partner status updated.',
            'is_active' => $newState === 1,
        ];
    }
}
