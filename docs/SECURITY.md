# Security Implementation

## Token Storage (Implemented)

Auth tokens are stored using `flutter_secure_storage` which provides:
- **Android**: EncryptedSharedPreferences (AES encryption)
- **iOS**: Keychain Services (hardware-backed)

```dart
// lib/core/utils/secure_storage.dart
class SecureLocalStorage extends LocalStorage {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );
}
```

## PKCE Authentication (Implemented)

We use Proof Key for Code Exchange for OAuth flows:

```dart
await Supabase.initialize(
  authOptions: const FlutterAuthClientOptions(
    authFlowType: AuthFlowType.pkce,
  ),
);
```

## Row Level Security (RLS)

All tables have RLS policies in Supabase:

```sql
-- Users can only see their own cart
CREATE POLICY "Users view own cart" ON cart
  FOR SELECT USING (auth.uid() = user_id);

-- Sellers can only update their own products
CREATE POLICY "Sellers update own products" ON products
  FOR UPDATE USING (auth.uid() = seller_id);
```

## Idempotency (Implemented)

Checkout uses idempotency keys to prevent duplicate orders:

```dart
// lib/core/utils/checkout_utils.dart
class IdempotencyHelper {
  static String generateKey() => Uuid().v4();
}
```

## Security Checklist

- [x] Encrypted token storage
- [x] PKCE auth flow
- [x] Idempotency keys for orders
- [x] Retry with exponential backoff
- [ ] Rate limiting (client-side debounce)
- [ ] Push notification security
