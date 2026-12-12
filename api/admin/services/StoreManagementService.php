<?php

class StoreManagementService
{
    private static function makeSlug(string $text, string $fallback = 'item'): string
    {
        $text = strtolower(trim($text));
        $text = preg_replace('/[^a-z0-9\-\s]/', '', $text);
        $text = preg_replace('/[\s\-]+/', '-', (string)$text);
        $slug = trim((string)$text, '-');
        return $slug !== '' ? $slug : $fallback;
    }

    private static function uniqueSlug(PDO $conn, string $table, string $baseSlug, int $excludeId = 0): string
    {
        $slug = $baseSlug;
        $i = 1;
        while (true) {
            $sql = $excludeId > 0
                ? "SELECT id FROM `$table` WHERE slug = ? AND id != ? LIMIT 1"
                : "SELECT id FROM `$table` WHERE slug = ? LIMIT 1";
            $stmt = $conn->prepare($sql);
            $stmt->execute($excludeId > 0 ? [$slug, $excludeId] : [$slug]);
            if (!$stmt->fetch()) {
                return $slug;
            }
            $slug = $baseSlug . '-' . $i++;
        }
    }

    public static function uploadImageFile(array $file, string $subDir = '', string $baseUploadUrl = ''): array
    {
        if (empty($file['name']) || ($file['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            return ['success' => true, 'filename' => null, 'url' => null];
        }
        if (($file['error'] ?? UPLOAD_ERR_OK) !== UPLOAD_ERR_OK) {
            return ['success' => false, 'message' => 'Upload failed with error code ' . $file['error']];
        }

        $ext = strtolower(pathinfo((string)$file['name'], PATHINFO_EXTENSION));
        if (!in_array($ext, ['jpg', 'jpeg', 'png', 'webp'], true)) {
            return ['success' => false, 'message' => 'Only JPG, JPEG, PNG, and WEBP images are allowed.'];
        }

        $sub = trim($subDir, '/\\');
        $adminUploadDir = dirname(__DIR__, 3) . '/admin/uploads/';
        $apiUploadDir = dirname(__DIR__, 2) . '/uploads/';
        $baseDir = is_dir(dirname(__DIR__, 3) . '/admin') ? $adminUploadDir : $apiUploadDir;
        $uploadDir = $baseDir . ($sub !== '' ? $sub . '/' : '');
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0777, true)) {
            return ['success' => false, 'message' => 'Unable to create upload directory.'];
        }

        $newName = time() . '_' . rand(1000, 9999) . '.' . $ext;
        $dest = $uploadDir . $newName;
        $moved = is_uploaded_file($file['tmp_name'])
            ? move_uploaded_file($file['tmp_name'], $dest)
            : rename($file['tmp_name'], $dest);

        if (!$moved) {
            return ['success' => false, 'message' => 'Failed to save uploaded image.'];
        }

        $relative = ($sub !== '' ? $sub . '/' : '') . $newName;
        return [
            'success' => true,
            'filename' => $relative,
            'url' => rtrim($baseUploadUrl, '/') . '/' . ltrim($relative, '/'),
        ];
    }

    private static function buildUrl(string $path, string $baseUploadUrl): string
    {
        $path = trim($path);
        if ($path === '') return '';
        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            return $path;
        }
        return rtrim($baseUploadUrl, '/') . '/' . ltrim($path, '/');
    }

    // ------------------------------------------------------------------
    // CATEGORIES (parent_categories + child_categories + legacy sync)
    // ------------------------------------------------------------------
    public static function listCategories(PDO $conn, string $baseUploadUrl = ''): array
    {
        $parents = $conn->query("SELECT * FROM parent_categories ORDER BY sort_order ASC, name ASC")->fetchAll(PDO::FETCH_ASSOC);
        $children = $conn->query("SELECT * FROM child_categories ORDER BY sort_order ASC, name ASC")->fetchAll(PDO::FETCH_ASSOC);
        $legacy = $conn->query("SELECT id, name, slug, image, is_active FROM categories ORDER BY name ASC")->fetchAll(PDO::FETCH_ASSOC);

        $childrenByParent = [];
        foreach ($children as $ch) {
            $pid = (int)$ch['parent_category_id'];
            $childrenByParent[$pid][] = [
                'id' => (int)$ch['id'],
                'parent_category_id' => $pid,
                'name' => (string)$ch['name'],
                'slug' => (string)$ch['slug'],
                'description' => (string)($ch['description'] ?? ''),
                'image_url' => self::buildUrl((string)($ch['image'] ?? ''), $baseUploadUrl),
                'is_active' => (int)($ch['is_active'] ?? 1) === 1,
                'sort_order' => (int)($ch['sort_order'] ?? 0),
            ];
        }

        $formattedParents = [];
        foreach ($parents as $p) {
            $pid = (int)$p['id'];
            $formattedParents[] = [
                'id' => $pid,
                'name' => (string)$p['name'],
                'slug' => (string)$p['slug'],
                'description' => (string)($p['description'] ?? ''),
                'image_url' => self::buildUrl((string)($p['image'] ?? ''), $baseUploadUrl),
                'is_active' => (int)($p['is_active'] ?? 1) === 1,
                'sort_order' => (int)($p['sort_order'] ?? 0),
                'children' => $childrenByParent[$pid] ?? [],
            ];
        }

        $formattedLegacy = array_map(fn($c) => [
            'id' => (int)$c['id'],
            'name' => (string)$c['name'],
            'slug' => (string)$c['slug'],
            'is_active' => (int)($c['is_active'] ?? 1) === 1,
        ], $legacy);

        return [
            'parent_categories' => $formattedParents,
            'legacy_categories' => $formattedLegacy,
        ];
    }

    public static function saveCategory(PDO $conn, array $input, ?array $imageFile = null, string $baseUploadUrl = ''): array
    {
        $id = isset($input['id']) ? (int)$input['id'] : 0;
        $type = trim((string)($input['type'] ?? 'parent')); // parent | child
        $name = trim((string)($input['name'] ?? ''));
        $description = trim((string)($input['description'] ?? ''));
        $parentCategoryId = (int)($input['parent_category_id'] ?? 0);
        $isActive = isset($input['is_active']) ? (((int)$input['is_active'] === 1 || $input['is_active'] === true || $input['is_active'] === 'true') ? 1 : 0) : 1;
        $sortOrder = (int)($input['sort_order'] ?? 0);

        if ($name === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Category name is required.'];
        }
        if ($type === 'child' && $parentCategoryId <= 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Parent category is required for a sub-category.'];
        }

        $uploadedFile = null;
        if ($imageFile !== null) {
            $up = self::uploadImageFile($imageFile, 'categories', $baseUploadUrl);
            if (!$up['success']) {
                return ['success' => false, 'code' => 400, 'message' => $up['message']];
            }
            $uploadedFile = $up['filename'];
        }

        $table = ($type === 'child') ? 'child_categories' : 'parent_categories';
        $slug = self::uniqueSlug($conn, $table, self::makeSlug($name, 'category'), $id);

        if ($id > 0) {
            $sql = $type === 'child'
                ? "UPDATE child_categories SET parent_category_id = ?, name = ?, slug = ?, description = ?, is_active = ?, sort_order = ?" . ($uploadedFile ? ", image = ?" : "") . ", updated_at = NOW() WHERE id = ?"
                : "UPDATE parent_categories SET name = ?, slug = ?, description = ?, is_active = ?, sort_order = ?" . ($uploadedFile ? ", image = ?" : "") . ", updated_at = NOW() WHERE id = ?";

            $params = $type === 'child'
                ? [$parentCategoryId, $name, $slug, $description, $isActive, $sortOrder]
                : [$name, $slug, $description, $isActive, $sortOrder];
            if ($uploadedFile) $params[] = $uploadedFile;
            $params[] = $id;
            $conn->prepare($sql)->execute($params);

            return ['success' => true, 'code' => 200, 'message' => 'Category updated successfully.'];
        }

        if ($type === 'child') {
            $conn->prepare("
                INSERT INTO child_categories (parent_category_id, name, slug, description, image, is_active, sort_order, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, NOW(), NOW())
            ")->execute([$parentCategoryId, $name, $slug, $description, $uploadedFile, $isActive, $sortOrder]);
            $newId = (int)$conn->lastInsertId();
        } else {
            $conn->prepare("
                INSERT INTO parent_categories (name, slug, description, image, is_active, sort_order, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, NOW(), NOW())
            ")->execute([$name, $slug, $description, $uploadedFile, $isActive, $sortOrder]);
            $newId = (int)$conn->lastInsertId();

            // Also mirror into legacy `categories` table if missing so products dropdown works uniformly
            $legacySlug = self::uniqueSlug($conn, 'categories', $slug);
            $conn->prepare("INSERT INTO categories (name, slug, description, image, is_active) VALUES (?, ?, ?, ?, ?)")
                 ->execute([$name, $legacySlug, $description, $uploadedFile, $isActive]);
        }

        return ['success' => true, 'code' => 200, 'message' => 'Category created successfully.', 'id' => $newId];
    }

    public static function deleteCategory(PDO $conn, int $id, string $type = 'parent'): array
    {
        if ($id <= 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid category ID.'];
        }
        $table = ($type === 'child') ? 'child_categories' : 'parent_categories';
        if ($type === 'parent') {
            $conn->prepare("DELETE FROM child_categories WHERE parent_category_id = ?")->execute([$id]);
        }
        $conn->prepare("DELETE FROM `$table` WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Category deleted successfully.'];
    }

    // ------------------------------------------------------------------
    // BANNERS (home_banners)
    // ------------------------------------------------------------------
    public static function ensureBannersTable(PDO $conn): void
    {
        $conn->exec("
            CREATE TABLE IF NOT EXISTS home_banners (
                id INT AUTO_INCREMENT PRIMARY KEY,
                title VARCHAR(200) NOT NULL,
                subtitle VARCHAR(255) NULL,
                description TEXT NULL,
                image VARCHAR(255) NOT NULL,
                button_text VARCHAR(100) NULL,
                button_link VARCHAR(500) NULL,
                is_active TINYINT(1) NOT NULL DEFAULT 1,
                sort_order INT NOT NULL DEFAULT 0,
                start_date DATETIME NULL,
                end_date DATETIME NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
        ");
    }

    public static function listBanners(PDO $conn, string $baseUploadUrl = ''): array
    {
        self::ensureBannersTable($conn);
        $rows = $conn->query("SELECT * FROM home_banners ORDER BY sort_order ASC, id DESC")->fetchAll(PDO::FETCH_ASSOC);
        return array_map(fn($b) => [
            'id' => (int)$b['id'],
            'title' => (string)$b['title'],
            'subtitle' => (string)($b['subtitle'] ?? ''),
            'description' => (string)($b['description'] ?? ''),
            'image_url' => self::buildUrl((string)$b['image'], $baseUploadUrl),
            'button_text' => (string)($b['button_text'] ?? ''),
            'button_link' => (string)($b['button_link'] ?? ''),
            'is_active' => (int)($b['is_active'] ?? 1) === 1,
            'sort_order' => (int)($b['sort_order'] ?? 0),
        ], $rows);
    }

    public static function saveBanner(PDO $conn, array $input, ?array $imageFile = null, string $baseUploadUrl = ''): array
    {
        self::ensureBannersTable($conn);
        $id = isset($input['id']) ? (int)$input['id'] : 0;
        $title = trim((string)($input['title'] ?? ''));
        $subtitle = trim((string)($input['subtitle'] ?? ''));
        $description = trim((string)($input['description'] ?? ''));
        $buttonText = trim((string)($input['button_text'] ?? ''));
        $buttonLink = trim((string)($input['button_link'] ?? ''));
        $isActive = isset($input['is_active']) ? (((int)$input['is_active'] === 1 || $input['is_active'] === true || $input['is_active'] === 'true') ? 1 : 0) : 1;
        $sortOrder = (int)($input['sort_order'] ?? 0);

        if ($title === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Banner title is required.'];
        }

        $uploadedFile = null;
        if ($imageFile !== null) {
            $up = self::uploadImageFile($imageFile, 'banners', $baseUploadUrl);
            if (!$up['success']) {
                return ['success' => false, 'code' => 400, 'message' => $up['message']];
            }
            $uploadedFile = $up['filename'];
        }

        if ($id > 0) {
            $sql = "UPDATE home_banners SET title = ?, subtitle = ?, description = ?, button_text = ?, button_link = ?, is_active = ?, sort_order = ?"
                . ($uploadedFile ? ", image = ?" : "") . " WHERE id = ?";
            $params = [$title, $subtitle, $description, $buttonText, $buttonLink, $isActive, $sortOrder];
            if ($uploadedFile) $params[] = $uploadedFile;
            $params[] = $id;
            $conn->prepare($sql)->execute($params);
            return ['success' => true, 'code' => 200, 'message' => 'Banner updated successfully.'];
        }

        if (!$uploadedFile) {
            return ['success' => false, 'code' => 400, 'message' => 'Banner image is required.'];
        }

        $conn->prepare("
            INSERT INTO home_banners (title, subtitle, description, image, button_text, button_link, is_active, sort_order)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ")->execute([$title, $subtitle, $description, $uploadedFile, $buttonText, $buttonLink, $isActive, $sortOrder]);

        return ['success' => true, 'code' => 200, 'message' => 'Banner created successfully.'];
    }

    public static function toggleBanner(PDO $conn, int $id): array
    {
        self::ensureBannersTable($conn);
        $conn->prepare("UPDATE home_banners SET is_active = NOT is_active WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Banner visibility updated.'];
    }

    public static function deleteBanner(PDO $conn, int $id): array
    {
        self::ensureBannersTable($conn);
        $conn->prepare("DELETE FROM home_banners WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Banner deleted.'];
    }

    // ------------------------------------------------------------------
    // REVIEWS
    // ------------------------------------------------------------------
    public static function listReviews(PDO $conn, string $status = '', string $search = ''): array
    {
        $where = [];
        $params = [];
        if ($status !== '' && $status !== 'all') {
            $where[] = "r.status = ?";
            $params[] = $status;
        }
        if ($search !== '') {
            $where[] = "(p.name LIKE ? OR u.name LIKE ? OR r.comment LIKE ? OR r.title LIKE ?)";
            $pat = '%' . $search . '%';
            array_push($params, $pat, $pat, $pat, $pat);
        }
        $whereSql = $where ? 'WHERE ' . implode(' AND ', $where) : '';

        $sql = "
            SELECT r.id, r.product_id, r.user_id, r.rating, r.title, r.comment, r.status, r.created_at,
                   p.name AS product_name, u.name AS customer_name
            FROM reviews r
            LEFT JOIN products p ON p.id = r.product_id
            LEFT JOIN users u ON u.id = r.user_id
            $whereSql
            ORDER BY r.id DESC
            LIMIT 100
        ";
        $stmt = $conn->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['product_id'] = (int)($r['product_id'] ?? 0);
            $r['rating'] = (int)($r['rating'] ?? 0);
            $r['product_name'] = (string)($r['product_name'] ?? 'Product');
            $r['customer_name'] = (string)($r['customer_name'] ?? 'Customer');
        }
        return $rows;
    }

    public static function moderateReview(PDO $conn, int $id, string $action): array
    {
        if ($id <= 0) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid review ID.'];
        }
        if ($action === 'approve') {
            $conn->prepare("UPDATE reviews SET status = 'approved' WHERE id = ?")->execute([$id]);
            return ['success' => true, 'code' => 200, 'message' => 'Review approved.'];
        }
        if ($action === 'reject') {
            $conn->prepare("UPDATE reviews SET status = 'rejected' WHERE id = ?")->execute([$id]);
            return ['success' => true, 'code' => 200, 'message' => 'Review rejected.'];
        }
        if ($action === 'delete') {
            $conn->prepare("DELETE FROM reviews WHERE id = ?")->execute([$id]);
            return ['success' => true, 'code' => 200, 'message' => 'Review deleted.'];
        }
        return ['success' => false, 'code' => 400, 'message' => 'Unsupported action.'];
    }

    // ------------------------------------------------------------------
    // TERMS & CONDITIONS
    // ------------------------------------------------------------------
    public static function listTerms(PDO $conn): array
    {
        $rows = $conn->query("SELECT * FROM terms_and_conditions ORDER BY section_order ASC, id DESC")->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['section_order'] = (int)($r['section_order'] ?? 0);
            $r['is_active'] = (int)($r['is_active'] ?? 1) === 1;
        }
        return $rows;
    }

    public static function saveTerm(PDO $conn, array $input): array
    {
        $id = (int)($input['id'] ?? 0);
        $title = trim((string)($input['title'] ?? ''));
        $content = trim((string)($input['content'] ?? ''));
        $sectionOrder = (int)($input['section_order'] ?? 0);
        $rawStatus = trim((string)($input['status'] ?? 'published'));
        $status = in_array($rawStatus, ['published', 'draft', 'archived'], true) ? $rawStatus : 'published';
        $isActive = isset($input['is_active']) ? (((int)$input['is_active'] === 1 || $input['is_active'] === true) ? 1 : 0) : 1;

        if ($title === '' || $content === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Title and content are required.'];
        }

        $slug = self::uniqueSlug($conn, 'terms_and_conditions', self::makeSlug($title, 'term'), $id);

        if ($id > 0) {
            $conn->prepare("
                UPDATE terms_and_conditions
                SET title = ?, slug = ?, content = ?, section_order = ?, status = ?, is_active = ?
                WHERE id = ?
            ")->execute([$title, $slug, $content, $sectionOrder, $status, $isActive, $id]);
            return ['success' => true, 'code' => 200, 'message' => 'Term updated successfully.'];
        }

        $conn->prepare("
            INSERT INTO terms_and_conditions (title, slug, content, section_order, status, is_active)
            VALUES (?, ?, ?, ?, ?, ?)
        ")->execute([$title, $slug, $content, $sectionOrder, $status, $isActive]);
        return ['success' => true, 'code' => 200, 'message' => 'Term created successfully.'];
    }

    public static function toggleTerm(PDO $conn, int $id): array
    {
        $conn->prepare("UPDATE terms_and_conditions SET is_active = NOT is_active WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Term visibility updated.'];
    }

    public static function deleteTerm(PDO $conn, int $id): array
    {
        $conn->prepare("DELETE FROM terms_and_conditions WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Term deleted.'];
    }

    // ------------------------------------------------------------------
    // POLICIES
    // ------------------------------------------------------------------
    public static function listPolicies(PDO $conn): array
    {
        $rows = $conn->query("SELECT * FROM policies ORDER BY display_order ASC, id DESC")->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['display_order'] = (int)($r['display_order'] ?? 0);
            $r['is_featured'] = (int)($r['is_featured'] ?? 0) === 1;
        }
        return $rows;
    }

    public static function savePolicy(PDO $conn, array $input): array
    {
        $id = (int)($input['id'] ?? 0);
        $title = trim((string)($input['title'] ?? ''));
        $type = trim((string)($input['type'] ?? 'custom'));
        $shortDesc = trim((string)($input['short_description'] ?? ''));
        $content = trim((string)($input['content'] ?? ''));
        $rawStatus = trim((string)($input['status'] ?? 'published'));
        $rawVisibility = trim((string)($input['visibility'] ?? 'public'));
        $status = in_array($rawStatus, ['draft', 'published', 'archived'], true) ? $rawStatus : 'published';
        $visibility = in_array($rawVisibility, ['public', 'private'], true) ? $rawVisibility : 'public';
        $displayOrder = (int)($input['display_order'] ?? 0);

        $allowedTypes = ['privacy_policy', 'terms_conditions', 'refund_policy', 'shipping_policy', 'cancellation_policy', 'about_us', 'contact_us', 'faq', 'custom'];
        if (!in_array($type, $allowedTypes, true)) {
            $type = 'custom';
        }
        if ($title === '' || $content === '') {
            return ['success' => false, 'code' => 400, 'message' => 'Policy title and content are required.'];
        }

        $slug = self::uniqueSlug($conn, 'policies', self::makeSlug($title, 'policy'), $id);

        if ($id > 0) {
            $conn->prepare("
                UPDATE policies
                SET title = ?, slug = ?, type = ?, short_description = ?, content = ?, status = ?, visibility = ?, display_order = ?
                WHERE id = ?
            ")->execute([$title, $slug, $type, $shortDesc, $content, $status, $visibility, $displayOrder, $id]);
            return ['success' => true, 'code' => 200, 'message' => 'Policy updated successfully.'];
        }

        $conn->prepare("
            INSERT INTO policies (title, slug, type, short_description, content, status, visibility, display_order)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ")->execute([$title, $slug, $type, $shortDesc, $content, $status, $visibility, $displayOrder]);
        return ['success' => true, 'code' => 200, 'message' => 'Policy created successfully.'];
    }

    public static function deletePolicy(PDO $conn, int $id): array
    {
        $conn->prepare("DELETE FROM policies WHERE id = ?")->execute([$id]);
        return ['success' => true, 'code' => 200, 'message' => 'Policy deleted.'];
    }

    // ------------------------------------------------------------------
    // STORE SETTINGS (100% parity with admin/settings/index.php)
    // ------------------------------------------------------------------
    public static function getSettings(PDO $conn, string $baseUploadUrl = ''): array
    {
        $defaults = [
            'store_name' => 'My E-commerce Store',
            'store_email' => 'admin@example.com',
            'store_phone' => '',
            'store_whatsapp' => '',
            'store_address' => '',
            'store_city' => '',
            'store_state' => '',
            'store_country' => 'India',
            'store_pincode' => '',
            'store_currency' => 'INR',
            'currency_symbol' => '₹',
            'timezone' => 'Asia/Kolkata',
            'tax_percent' => '0',
            'shipping_charge' => '0',
            'free_shipping_min_amount' => '0',
            'cod_enabled' => '1',
            'razorpay_enabled' => '0',
            'razorpay_key_id' => '',
            'razorpay_key_secret' => '',
            'paypal_enabled' => '0',
            'paypal_client_id' => '',
            'paypal_secret' => '',
            'order_auto_confirm' => '0',
            'allow_guest_checkout' => '1',
            'low_stock_limit' => '5',
            'maintenance_mode' => '0',
            'maintenance_message' => 'We are improving our store. Please check back soon.',
            'seo_meta_title' => '',
            'seo_meta_keywords' => '',
            'seo_meta_description' => '',
            'seo_og_image' => '',
            'smtp_host' => '',
            'smtp_port' => '587',
            'smtp_username' => '',
            'smtp_password' => '',
            'smtp_encryption' => 'tls',
            'email_notifications' => '1',
            'order_notifications' => '1',
            'review_notifications' => '1',
            'new_user_notifications' => '1',
            'invoice_prefix' => 'INV',
            'footer_text' => '© All rights reserved.',
            'facebook_url' => '',
            'instagram_url' => '',
            'twitter_url' => '',
            'youtube_url' => '',
            'logo' => '',
            'favicon' => '',
            'admin_per_page' => '10',
            'admin_theme' => 'light',
            'store_order_status' => 'auto',
            'store_open_time' => '07:00',
            'store_close_time' => '20:00',
            'store_off_days' => 'Monday',
            'store_closed_message' => 'রাত ৮টা থেকে সকাল ৭টা পর্যন্ত কোনো অর্ডার গ্রহণ করা হবে না। অনুগ্রহ করে সকাল ৭টা থেকে রাত ৮টার মধ্যে অর্ডার করুন।',
            'store_off_day_message' => 'আজ সোমবার আমাদের সাপ্তাহিক ছুটি। কোনো অর্ডার গ্রহণ করা হবে না। অনুগ্রহ করে পরবর্তী কার্যদিবসে অর্ডার করুন।',
        ];

        $rows = $conn->query("SELECT setting_key, setting_value FROM settings")->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as $row) {
            $defaults[$row['setting_key']] = (string)($row['setting_value'] ?? '');
        }

        if ($baseUploadUrl !== '') {
            $defaults['logo_url'] = !empty($defaults['logo']) ? self::buildUrl($defaults['logo'], $baseUploadUrl) : '';
            $defaults['favicon_url'] = !empty($defaults['favicon']) ? self::buildUrl($defaults['favicon'], $baseUploadUrl) : '';
        }

        return $defaults;
    }

    public static function getLiveOperatingStatus(PDO $conn): array
    {
        $helperPath = dirname(__DIR__, 2) . '/config/store_hours_helper.php';
        if (file_exists($helperPath)) {
            require_once $helperPath;
            if (function_exists('getStoreOperatingStatus')) {
                return getStoreOperatingStatus($conn);
            }
        }
        return [
            'is_open' => true,
            'current_time' => date('H:i'),
            'current_day' => date('l'),
            'banner_title' => 'Open',
            'banner_subtitle' => '',
        ];
    }

    public static function saveSettings(PDO $conn, array $input, array $uploadedFiles = [], string $baseUploadUrl = ''): array
    {
        if (empty($input) && empty($uploadedFiles)) {
            return ['success' => false, 'code' => 400, 'message' => 'No settings provided.'];
        }

        if (!empty($uploadedFiles['logo']['name'])) {
            $up = self::uploadImageFile($uploadedFiles['logo'], 'settings', $baseUploadUrl);
            if (!$up['success']) {
                return ['success' => false, 'code' => 400, 'message' => $up['message']];
            }
            if (!empty($up['filename'])) {
                $input['logo'] = $up['filename'];
            }
        }

        if (!empty($uploadedFiles['favicon']['name'])) {
            $up = self::uploadImageFile($uploadedFiles['favicon'], 'settings', $baseUploadUrl);
            if (!$up['success']) {
                return ['success' => false, 'code' => 400, 'message' => $up['message']];
            }
            if (!empty($up['filename'])) {
                $input['favicon'] = $up['filename'];
            }
        }

        $checkStmt = $conn->prepare("SELECT id FROM settings WHERE setting_key = ? LIMIT 1");
        $updateStmt = $conn->prepare("UPDATE settings SET setting_value = ? WHERE setting_key = ?");
        $insertStmt = $conn->prepare("INSERT INTO settings (setting_key, setting_value) VALUES (?, ?)");

        foreach ($input as $k => $v) {
            $key = trim((string)$k);
            if ($key === '' || $key === 'logo_url' || $key === 'favicon_url') continue;
            $val = is_bool($v) ? ($v ? '1' : '0') : (string)$v;

            $checkStmt->execute([$key]);
            if ($checkStmt->fetch()) {
                $updateStmt->execute([$val, $key]);
            } else {
                $insertStmt->execute([$key, $val]);
            }
        }

        return ['success' => true, 'code' => 200, 'message' => 'Store settings saved successfully.'];
    }

    // ------------------------------------------------------------------
    // AGE VERIFICATION
    // ------------------------------------------------------------------
    public static function listAgeVerifications(PDO $conn, string $status = ''): array
    {
        $where = '';
        $params = [];
        if ($status !== '' && $status !== 'all') {
            $where = "WHERE status = ?";
            $params[] = $status;
        }
        $stmt = $conn->prepare("SELECT * FROM age_verifications $where ORDER BY id DESC LIMIT 100");
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['verified_age'] = isset($r['verified_age']) ? (int)$r['verified_age'] : null;
        }
        return $rows;
    }

    public static function updateAgeVerification(PDO $conn, int $id, string $status, string $notes = ''): array
    {
        if (!in_array($status, ['approved', 'rejected', 'under_review', 'pending'], true)) {
            return ['success' => false, 'code' => 400, 'message' => 'Invalid status.'];
        }
        $conn->prepare("UPDATE age_verifications SET status = ?, review_notes = ?, reviewed_at = NOW() WHERE id = ?")
             ->execute([$status, $notes, $id]);
        return ['success' => true, 'code' => 200, 'message' => 'Age verification updated.'];
    }
}
