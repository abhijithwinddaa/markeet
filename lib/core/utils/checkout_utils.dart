import 'package:uuid/uuid.dart';

/// Generates idempotency keys for preventing duplicate orders.
/// An idempotency key ensures that the same order cannot be created twice
/// even if the user clicks "Place Order" multiple times.
class IdempotencyHelper {
  static const _uuid = Uuid();
  
  /// Generate a unique idempotency key for a checkout attempt.
  /// This should be generated ONCE when the user clicks "Place Order"
  /// and sent with the order creation request.
  static String generateKey() {
    return _uuid.v4();
  }
  
  /// Generate a deterministic key based on user and cart contents.
  /// Use this if you want the same cart to always generate the same key
  /// (prevents accidental duplicates even across app restarts).
  static String generateDeterministicKey({
    required String userId,
    required List<Map<String, dynamic>> cartItems,
  }) {
    // Create a hash of user ID + cart item IDs + quantities
    final cartSignature = cartItems
        .map((item) => '${item['product_id']}_${item['quantity']}')
        .join(',');
    final combined = '$userId|$cartSignature|${DateTime.now().millisecondsSinceEpoch ~/ 60000}';
    return _uuid.v5(Uuid.NAMESPACE_URL, combined);
  }
}

/// Checkout state machine states
enum CheckoutState {
  /// Initial state before payment
  cartReview,
  
  /// Payment is being processed
  paymentPending,
  
  /// Payment failed (can retry)
  paymentFailed,
  
  /// Payment confirmed, order being created
  orderCreating,
  
  /// Order created successfully
  orderConfirmed,
  
  /// Order creation failed after payment (critical - needs support)
  orderFailed,
}

/// Result of a checkout attempt
class CheckoutResult {
  final bool success;
  final String? orderId;
  final String? errorMessage;
  final CheckoutState state;
  
  const CheckoutResult({
    required this.success,
    this.orderId,
    this.errorMessage,
    required this.state,
  });
  
  factory CheckoutResult.success(String orderId) => CheckoutResult(
    success: true,
    orderId: orderId,
    state: CheckoutState.orderConfirmed,
  );
  
  factory CheckoutResult.paymentFailed(String message) => CheckoutResult(
    success: false,
    errorMessage: message,
    state: CheckoutState.paymentFailed,
  );
  
  factory CheckoutResult.orderFailed(String message) => CheckoutResult(
    success: false,
    errorMessage: message,
    state: CheckoutState.orderFailed,
  );
}
