# API Reference

## Supabase Tables & Operations

### Products

```dart
// Fetch products for a category
await supabase
  .from('products')
  .select('id, title, price, images, stock, sellers(store_name)')
  .eq('category_id', categoryId)
  .eq('is_approved', true);

// Fetch single product with variants
await supabase
  .from('products')
  .select('*, product_variants(*), sellers(id, store_name, latitude, longitude)')
  .eq('id', productId)
  .single();
```

### Cart

```dart
// Add to cart (upsert pattern)
final existing = await supabase
  .from('cart')
  .select('id, quantity')
  .eq('user_id', userId)
  .eq('product_id', productId)
  .maybeSingle();

if (existing != null) {
  await supabase
    .from('cart')
    .update({'quantity': existing['quantity'] + 1})
    .eq('id', existing['id']);
} else {
  await supabase.from('cart').insert({
    'user_id': userId,
    'product_id': productId,
    'quantity': 1,
    'price': price,
    'title': title,
  });
}

// Delete from cart
await supabase.from('cart').delete().eq('id', cartId);
```

### Orders

```dart
// Create order
await supabase.from('orders').insert({
  'buyer_id': userId,
  'seller_id': sellerId,
  'total': total,
  'order_status': 'Order Placed',
  'payment_method': paymentMethod,
  'shipping_address': address,
  'idempotency_key': IdempotencyHelper.generateKey(),
});

// Update order status (seller only)
await supabase
  .from('orders')
  .update({'order_status': 'Shipped'})
  .eq('id', orderId);
```

### Seller Operations

```dart
// Delete product
await supabase
  .from('products')
  .delete()
  .eq('id', productId)
  .eq('seller_id', sellerId); // RLS ensures owner only

// Update order status
const validTransitions = {
  'Order Placed': ['Shipped', 'Cancelled'],
  'Shipped': ['Out for Delivery', 'Cancelled'],
  'Out for Delivery': ['Delivered', 'Cancelled'],
};
```

## Error Handling

All API calls use the retry helper:

```dart
import '../../core/utils/supabase_utils.dart';

final data = await retry(() => supabase.from('products').select());
// Retries 3 times with 800ms, 1600ms, 2400ms delays
```
