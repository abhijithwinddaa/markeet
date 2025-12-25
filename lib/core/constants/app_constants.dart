import 'package:flutter/material.dart';

/// App-wide color constants following Material Design principles.
class AppColors {
  AppColors._(); // Private constructor to prevent instantiation

  // Primary Colors
  static const Color primary = Color(0xFF1A237E); // Deep Indigo
  static const Color primaryLight = Color(0xFF534bae);
  static const Color primaryDark = Color(0xFF000051);

  // Accent Colors
  static const Color accent = Color(0xFFFFD740); // Gold
  static const Color accentLight = Color(0xFFFFFF74);
  static const Color accentDark = Color(0xFFC8A600);

  // Background Colors
  static const Color background = Color(0xFFF5F5F5); // Light Grey
  static const Color surface = Colors.white;
  static const Color card = Colors.white;

  // Text Colors
  static const Color textPrimary = Color(0xFF212121); // Dark Grey
  static const Color textSecondary = Color(0xFF757575); // Medium Grey
  static const Color textHint = Color(0xFFBDBDBD); // Light Grey

  // Status Colors
  static const Color success = Color(0xFF2ECC71); // Green
  static const Color error = Color(0xFFEF4444); // Red
  static const Color warning = Color(0xFFF39C12); // Orange
  static const Color info = Color(0xFF3498DB); // Blue

  // Shadow
  static const Color shadow = Color(0x1A000000);
}

/// App-wide dimension constants.
class AppDimensions {
  AppDimensions._();

  // Padding
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;

  // Border Radius
  static const double radiusS = 4.0;
  static const double radiusM = 8.0;
  static const double radiusL = 12.0;
  static const double radiusXL = 16.0;
  static const double radiusRound = 100.0;

  // Icon Sizes
  static const double iconS = 16.0;
  static const double iconM = 24.0;
  static const double iconL = 32.0;
  static const double iconXL = 48.0;
}

/// App-wide string constants.
class AppStrings {
  AppStrings._();

  static const String appName = 'Markeet';
  static const String appTagline = 'Shop Local, Shop Smart';

  // Error Messages
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorNetwork = 'No internet connection.';
  static const String errorAuth = 'Authentication failed.';

  // Success Messages
  static const String successLogin = 'Welcome back!';
  static const String successSignup = 'Account created successfully!';
  static const String successAddToCart = 'Added to cart!';
  static const String successOrder = 'Order placed successfully!';
}

/// App-wide duration constants for animations.
class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration verySlow = Duration(milliseconds: 800);
}
