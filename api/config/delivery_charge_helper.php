<?php
/**
 * Centralized Delivery Charge Calculator for Mandal Variety.
 *
 * Business Rules:
 * 1. Customer's first non-cancelled order => FREE delivery (₹0.00), regardless of subtotal.
 * 2. Second and subsequent non-cancelled orders:
 *    - Subtotal < ₹99.00  => ₹10.00 delivery charge
 *    - Subtotal >= ₹99.00 => FREE delivery (₹0.00)
 * 3. Cancelled orders are excluded from customer order count.
 * 4. If a customer's first order is cancelled, their next order qualifies for FREE first-order delivery.
 * 5. Pending, Processing, Confirmed, Shipped, Out for Delivery and Delivered orders count unless cancelled.
 */

if (!defined('MV_FREE_DELIVERY_THRESHOLD')) {
    define('MV_FREE_DELIVERY_THRESHOLD', 99.00);
}
if (!defined('MV_STANDARD_DELIVERY_CHARGE')) {
    define('MV_STANDARD_DELIVERY_CHARGE', 10.00);
}

if (!function_exists('getCustomerNonCancelledOrderCount')) {
    /**
     * Counts all non-cancelled orders for a customer in the orders table.
     * Excludes all applicable cancelled statuses across status and tracking_status.
     */
    function getCustomerNonCancelledOrderCount(PDO $pdo, int $userId): int
    {
        if ($userId <= 0) {
            return 0;
        }

        $stmt = $pdo->prepare("
            SELECT COUNT(*)
            FROM orders
            WHERE user_id = ?
              AND LOWER(TRIM(COALESCE(status, ''))) NOT IN (
                  'cancelled',
                  'canceled',
                  'cancel',
                  'cancelled_by_user',
                  'cancelled_by_admin',
                  'user_cancelled',
                  'admin_cancelled'
              )
              AND LOWER(TRIM(COALESCE(status, ''))) NOT LIKE 'cancel%'
              AND LOWER(TRIM(COALESCE(tracking_status, ''))) NOT IN (
                  'cancelled',
                  'canceled',
                  'cancel',
                  'cancelled_by_user',
                  'cancelled_by_admin',
                  'user_cancelled',
                  'admin_cancelled'
              )
              AND LOWER(TRIM(COALESCE(tracking_status, ''))) NOT LIKE 'cancel%'
        ");
        $stmt->execute([$userId]);
        return (int)$stmt->fetchColumn();
    }
}

if (!function_exists('calculateCustomerDeliveryCharge')) {
    /**
     * Authoritatively calculates delivery charge, grand total, and UI metadata
     * for a customer given their authoritative items subtotal.
     *
     * @return array{
     *   subtotal: float,
     *   delivery_charge: float,
     *   grand_total: float,
     *   is_first_order: bool,
     *   is_free_delivery: bool,
     *   non_cancelled_order_count: int,
     *   free_delivery_threshold: float,
     *   standard_delivery_charge: float,
     *   remaining_for_free_delivery: float,
     *   delivery_rule: string,
     *   delivery_message: string,
     *   delivery_policy_text: string
     * }
     */
    function calculateCustomerDeliveryCharge(PDO $pdo, int $userId, float $subtotal): array
    {
        $subtotal = round(max(0.0, $subtotal), 2);
        $threshold = (float)MV_FREE_DELIVERY_THRESHOLD;
        $standardCharge = (float)MV_STANDARD_DELIVERY_CHARGE;

        $nonCancelledCount = getCustomerNonCancelledOrderCount($pdo, $userId);
        $isFirstOrder = ($nonCancelledCount === 0);

        $policyText = "Delivery Rules:\n\n"
            . "• First order: FREE delivery on any order amount.\n"
            . "• Subsequent orders: FREE delivery on orders of ₹99 or above.\n"
            . "• Orders below ₹99 (from 2nd order onward): ₹10 delivery charge.";

        if ($subtotal <= 0.0) {
            $deliveryCharge = 0.00;
            $isFreeDelivery = $isFirstOrder;
            $remaining = $isFirstOrder ? 0.00 : $threshold;
            $rule = $isFirstOrder ? 'first_order_free' : 'empty_cart';
            $message = $isFirstOrder
                ? 'FREE delivery on your first order!'
                : 'FREE delivery on orders of ₹99 or more (₹10 below ₹99).';
        } elseif ($isFirstOrder) {
            $deliveryCharge = 0.00;
            $isFreeDelivery = true;
            $remaining = 0.00;
            $rule = 'first_order_free';
            $message = 'FREE delivery on your first order!';
        } elseif ($subtotal >= $threshold) {
            $deliveryCharge = 0.00;
            $isFreeDelivery = true;
            $remaining = 0.00;
            $rule = 'free_above_99';
            $message = 'FREE delivery unlocked on orders of ₹99 or more!';
        } else {
            $deliveryCharge = $standardCharge;
            $isFreeDelivery = false;
            $remaining = round(max(0.0, $threshold - $subtotal), 2);
            $rule = 'standard_below_99';
            $message = 'Add ₹' . number_format($remaining, 2, '.', '') . ' more for FREE delivery';
        }

        $grandTotal = round($subtotal + $deliveryCharge, 2);

        return [
            'subtotal' => $subtotal,
            'delivery_charge' => round($deliveryCharge, 2),
            'grand_total' => $grandTotal,
            'is_first_order' => $isFirstOrder,
            'is_free_delivery' => $isFreeDelivery,
            'non_cancelled_order_count' => $nonCancelledCount,
            'free_delivery_threshold' => $threshold,
            'standard_delivery_charge' => $standardCharge,
            'remaining_for_free_delivery' => $remaining,
            'delivery_rule' => $rule,
            'delivery_message' => $message,
            'delivery_policy_text' => $policyText,
        ];
    }
}

if (!function_exists('getCustomerCartPricingSummary')) {
    /**
     * Computes live subtotal, delivery_charge, and grand_total from the user's DB cart.
     */
    function getCustomerCartPricingSummary(PDO $pdo, int $userId): array
    {
        $stmt = $pdo->prepare("
            SELECT ci.quantity, p.price, p.discount_price
            FROM cart_items ci
            JOIN carts c ON ci.cart_id = c.id
            JOIN products p ON ci.product_id = p.id
            WHERE c.user_id = ?
        ");
        $stmt->execute([$userId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        $subtotal = 0.0;
        $totalItems = 0;
        foreach ($rows as $row) {
            $qty = (int)($row['quantity'] ?? 0);
            if ($qty <= 0) {
                continue;
            }
            $effectivePrice = (float)($row['price'] ?? 0);
            if (isset($row['discount_price']) && (float)$row['discount_price'] > 0 && (float)$row['discount_price'] < $effectivePrice) {
                $effectivePrice = (float)$row['discount_price'];
            }
            $subtotal += ($effectivePrice * $qty);
            $totalItems += $qty;
        }

        $calc = calculateCustomerDeliveryCharge($pdo, $userId, $subtotal);
        $calc['total_items'] = $totalItems;
        $calc['total'] = $calc['grand_total'];

        return $calc;
    }
}
