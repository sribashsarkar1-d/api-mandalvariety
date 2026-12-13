<?php
header('Content-Type: application/json; charset=UTF-8');
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../config/delivery_charge_helper.php';

try {
    $rawInput = file_get_contents('php://input');
    if (empty($rawInput) && php_sapi_name() === 'cli' && empty($_GET) && empty($_POST)) {
        $rawInput = file_get_contents('php://stdin');
    }
    $input = json_decode($rawInput, true);
    if (!is_array($input)) {
        $input = !empty($_POST) ? $_POST : [];
    }

    $user_id = (int)($input['user_id'] ?? $_POST['user_id'] ?? $_GET['user_id'] ?? 0);
    $cart_item_id = (int)($input['cart_item_id'] ?? $_POST['cart_item_id'] ?? $_GET['cart_item_id'] ?? 0);
    $product_id = (int)($input['product_id'] ?? $_POST['product_id'] ?? $_GET['product_id'] ?? 0);

    if (!$user_id || (!$cart_item_id && !$product_id)) {
        http_response_code(400);
        echo json_encode([
            'success' => false,
            'message' => 'Invalid input. user_id and either cart_item_id or product_id are required.'
        ], JSON_UNESCAPED_UNICODE);
        exit;
    }

    // Verify ownership and delete by cart_item_id or product_id
    if ($cart_item_id > 0) {
        $stmt = $pdo->prepare("
            DELETE ci FROM cart_items ci
            JOIN carts c ON ci.cart_id = c.id
            WHERE ci.id = ? AND c.user_id = ?
        ");
        $stmt->execute([$cart_item_id, $user_id]);
    } else {
        $stmt = $pdo->prepare("
            DELETE ci FROM cart_items ci
            JOIN carts c ON ci.cart_id = c.id
            WHERE ci.product_id = ? AND c.user_id = ?
        ");
        $stmt->execute([$product_id, $user_id]);
    }

    if ($stmt->rowCount() > 0) {
        $cartSummary = getCustomerCartPricingSummary($pdo, $user_id);
        echo json_encode([
            'success' => true,
            'message' => 'Item removed',
            'data' => ['summary' => $cartSummary]
        ], JSON_UNESCAPED_UNICODE);
    } else {
        http_response_code(404);
        echo json_encode([
            'success' => false,
            'message' => 'Item not found'
        ], JSON_UNESCAPED_UNICODE);
    }

} catch (Exception $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => 'Server Error: ' . $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}
