import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Core
import 'core/theme/app_theme.dart';
import 'core/utils/secure_storage.dart';

// Providers
import 'providers/app_state.dart';

// Widgets
import 'widgets/header.dart';
import 'widgets/footer.dart';

// Screens
import 'screens/home/home_screen.dart';
import 'screens/home/categories_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/product/products_screen.dart';
import 'screens/product/product_detail_screen.dart';
import 'screens/product/apply_emi_screen.dart';
import 'screens/cart/cart_screen.dart';
import 'screens/cart/checkout_screen.dart';
import 'screens/account/account_screen.dart';
import 'screens/orders/orders_screen.dart';
import 'screens/orders/order_details_screen.dart';
import 'screens/seller/seller_dashboard_screen.dart';
import 'screens/seller/add_product_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/placeholder_screen.dart';

/// Main entry point for the Markeet app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from .env file
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('Failed to load .env file: $e');
  }

  // Initialize Supabase with secure storage for auth tokens
  try {
    final supabaseUrl = dotenv.env['SUPABASE_URL'];
    final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];
    if (supabaseUrl == null || supabaseAnonKey == null) {
      throw Exception('SUPABASE_URL or SUPABASE_ANON_KEY missing in .env');
    }
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: true,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        // Use secure storage for encrypted token storage (security hardening)
        // localStorage: SecureLocalStorage(), // Enable after testing on mobile
      ),
    );
  } catch (e) {
    debugPrint('Failed to initialize Supabase: $e');
  }

  runApp(const MarkeetApp());
}

/// Root widget for the Markeet application.
class MarkeetApp extends StatelessWidget {
  const MarkeetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: Consumer<AppState>(
        builder: (context, app, _) => MaterialApp.router(
          title: 'Markeet',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: _router(app),
        ),
      ),
    );
  }

  /* ─────────────── Router ─────────────── */

  GoRouter _router(AppState app) => GoRouter(
        refreshListenable: app,
        initialLocation: '/splash',
        redirect: (context, state) async {
          final loggedIn = app.session != null;
          final onAuthPage = state.matchedLocation == '/auth';
          final onSplash = state.matchedLocation == '/splash';
          debugPrint(
              'Redirect check: loggedIn=$loggedIn, onAuthPage=$onAuthPage, location=${state.matchedLocation}');
          // Don't redirect from splash
          if (onSplash) return null;
          if (!loggedIn && !onAuthPage && state.matchedLocation != '/auth') {
            debugPrint('Redirecting to /auth');
            return '/auth';
          }
          if (loggedIn && onAuthPage) {
            debugPrint('Redirecting to /');
            return '/';
          }
          return null;
        },
        routes: [
          // SPLASH
          GoRoute(
            path: '/splash',
            name: 'splash',
            pageBuilder: (_, __) => const MaterialPage(child: SplashScreen()),
          ),

          // HOME
          GoRoute(
            path: '/',
            name: 'home',
            pageBuilder: (_, __) => _chrome(const HomePage()),
          ),

          // PRODUCTS (Category-specific product listing)
          GoRoute(
            path: '/products',
            name: 'products',
            pageBuilder: (ctx, st) {
              final categoryId = st.uri.queryParameters['category'];
              return _chrome(ProductsPage(categoryId: categoryId));
            },
          ),

          // PRODUCT DETAILS
          GoRoute(
            path: '/products/:id',
            name: 'product',
            pageBuilder: (ctx, st) =>
                _chrome(ProductPage(id: st.pathParameters['id']!)),
          ),

          // CART
          GoRoute(
            path: '/cart',
            name: 'cart',
            pageBuilder: (_, __) => _chrome(const CartPage()),
          ),

          // CATEGORIES
          GoRoute(
            path: '/categories',
            name: 'categories',
            pageBuilder: (_, __) => _chrome(const CategoriesPage()),
          ),

          // CHECKOUT
          GoRoute(
            path: '/checkout',
            name: 'checkout',
            pageBuilder: (_, __) => _chrome(const CheckoutPage()),
          ),

          // ACCOUNT
          GoRoute(
            path: '/account',
            name: 'account',
            // AccountPage has its own full layout, no wrapper needed
            pageBuilder: (_, __) => const MaterialPage(child: AccountPage()),
          ),

          // ORDERS
          GoRoute(
            path: '/orders',
            name: 'orders',
            pageBuilder: (_, __) => _chrome(const OrdersPage()),
          ),

          // CANCEL ORDER
          GoRoute(
            path: '/orders/cancel/:id',
            name: 'cancel-order',
            pageBuilder: (ctx, st) => _chrome(const OrdersPage()),
          ),

          // WISHLIST (Placeholder)
          GoRoute(
            path: '/wishlist',
            name: 'wishlist',
            pageBuilder: _ph('Wishlist'),
          ),

          // NOTIFICATIONS (Placeholder)
          GoRoute(
            path: '/notifications',
            name: 'notifications',
            pageBuilder: _ph('Notifications'),
          ),

          // TRANSACTIONS (Placeholder)
          GoRoute(
            path: '/transactions',
            name: 'transactions',
            pageBuilder: _ph('Transactions'),
          ),

          // COUPONS / OFFERS (Placeholder)
          GoRoute(
            path: '/coupons',
            name: 'coupons',
            pageBuilder: _ph('Coupons / Offers'),
          ),

          // SUPPORT (Placeholder)
          GoRoute(
            path: '/support',
            name: 'support',
            pageBuilder: _ph('Contact Support'),
          ),

          // SETTINGS (Placeholder)
          GoRoute(
            path: '/settings',
            name: 'settings',
            pageBuilder: _ph('Settings'),
          ),

          // AUTH (no chrome - standalone page)
          GoRoute(
            path: '/auth',
            name: 'auth',
            pageBuilder: (_, __) => const MaterialPage(child: AuthPage()),
          ),

          // SELLER DASHBOARD
          GoRoute(
            path: '/seller',
            name: 'seller',
            pageBuilder: (_, __) => _chrome(const SellerPage()),
          ),

          // ADD PRODUCT
          GoRoute(
            path: '/seller/add-product',
            name: 'add-product',
            pageBuilder: (_, __) => _chrome(const AddProductPage()),
          ),

          // ORDER DETAILS
          GoRoute(
            path: '/order-details/:id',
            name: 'order-details',
            pageBuilder: (ctx, st) =>
                _chrome(OrderDetailsPage(id: st.pathParameters['id']!)),
          ),

          // APPLY EMI
          GoRoute(
            path: '/apply-emi/:productId/:productName/:productPrice/:sellerId',
            name: 'apply-emi',
            pageBuilder: (ctx, st) => _chrome(
              ApplyEMIPage(
                productId: st.pathParameters['productId']!,
                productName:
                    Uri.decodeComponent(st.pathParameters['productName']!),
                productPrice:
                    double.tryParse(st.pathParameters['productPrice']!) ?? 0.0,
                sellerId: st.pathParameters['sellerId']!,
              ),
            ),
          ),

          // POLICY (Placeholder)
          GoRoute(
            path: '/policy',
            name: 'policy',
            pageBuilder: (_, __) =>
                _chrome(const PlaceholderScreen(title: 'Policy')),
          ),

          // PRIVACY (Placeholder)
          GoRoute(
            path: '/privacy',
            name: 'privacy',
            pageBuilder: (_, __) =>
                _chrome(const PlaceholderScreen(title: 'Privacy')),
          ),
        ],
      );

  /* ───────── Chrome Helpers ───────── */

  /// Wraps a page with AppBar, Drawer & Bottom nav.
  Page<dynamic> _chrome(Widget child) => MaterialPage(
        child: _ScaffoldWithDrawer(child: child),
      );

  /// Quick helper for placeholder pages.
  Page<dynamic> Function(BuildContext, GoRouterState) _ph(String title) =>
      (_, __) => _chrome(PlaceholderScreen(title: title));
}

/// Scaffold wrapper that adds Header, Drawer, and Footer to pages.
class _ScaffoldWithDrawer extends StatelessWidget {
  final Widget child;

  const _ScaffoldWithDrawer({required this.child});

  @override
  Widget build(BuildContext context) {
    final header = Header();
    return Scaffold(
      appBar: header,
      drawer: header.buildDrawer(context),
      body: child,
      bottomNavigationBar: const Footer(),
    );
  }
}