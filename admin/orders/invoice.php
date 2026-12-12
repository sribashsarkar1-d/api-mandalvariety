<?php
require '../vendor/autoload.php';
include '../includes/config.php';

use Dompdf\Dompdf;

$id = (int)($_GET['id'] ?? 0);

$stmt = $conn->prepare("
SELECT orders.*, users.name, users.email 
FROM orders 
JOIN users ON orders.user_id = users.id
WHERE orders.id = ?
");
$stmt->execute([$id]);
$order = $stmt->fetch();

if (!$order) {
    exit('Order not found');
}

$subtotal = (float)($order['total_amount'] ?? 0);
$deliveryCharge = (float)($order['delivery_charge'] ?? 0);
$grandTotal = (float)($order['grand_total'] ?? 0);
if ($grandTotal <= 0 && $subtotal > 0) {
    $grandTotal = $subtotal + $deliveryCharge;
}

$html = "
<h2>Invoice</h2>
<p>Name: " . htmlspecialchars((string)$order['name']) . "</p>
<p>Email: " . htmlspecialchars((string)$order['email']) . "</p>
<p>Subtotal: ₹" . number_format($subtotal, 2) . "</p>
<p>Delivery Charge: ₹" . number_format($deliveryCharge, 2) . "</p>
<p>Grand Total: ₹" . number_format($grandTotal, 2) . "</p>
<p>Status: " . htmlspecialchars((string)$order['status']) . "</p>
";

$dompdf = new Dompdf();
$dompdf->loadHtml($html);
$dompdf->render();
$dompdf->stream("invoice_$id.pdf");