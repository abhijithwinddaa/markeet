import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Secure storage implementation for Supabase auth tokens.
/// Uses flutter_secure_storage which encrypts data on device.
/// 
/// Security benefits:
/// - Android: Uses EncryptedSharedPreferences (AES encryption)
/// - iOS: Uses Keychain Services (hardware-backed security)
class SecureLocalStorage extends LocalStorage {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  
  static const _sessionKey = 'supabase_session';

  @override
  Future<void> initialize() async {
    // No initialization needed for flutter_secure_storage
  }

  @override
  Future<String?> accessToken() async {
    // Supabase SDK calls this to get the stored session
    final session = await _storage.read(key: _sessionKey);
    return session;
  }

  @override
  Future<bool> hasAccessToken() async {
    final session = await _storage.read(key: _sessionKey);
    return session != null && session.isNotEmpty;
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _storage.write(key: _sessionKey, value: persistSessionString);
  }

  @override
  Future<void> removePersistedSession() async {
    await _storage.delete(key: _sessionKey);
  }
}
