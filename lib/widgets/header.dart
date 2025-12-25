import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../providers/app_state.dart';

// Premium color palette
const premiumPrimaryColor = Color(0xFF1A237E); // Deep Indigo
const premiumAccentColor = Color(0xFFFFD740); // Gold
const premiumBackgroundColor = Color(0xFFF5F5F5); // Light Grey
const premiumCardColor = Colors.white;
const premiumTextColor = Color(0xFF212121); // Dark Grey
const premiumSecondaryTextColor = Color(0xFF757575); // Medium Grey
const premiumShadowColor = Color(0x1A000000);
const premiumErrorColor = Color(0xFFEF4444);
const premiumSuccessColor = Color(0xFF2ECC71);

/// Custom AppBar widget for the Markeet app.
class Header extends StatelessWidget implements PreferredSizeWidget {
  const Header({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  /// Builds a search bar widget with animation and styling.
  Widget _buildSearchBar(
    BuildContext context,
    TextEditingController controller,
    FocusNode focusNode,
    Function(String) onSearch,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: premiumCardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focusNode.hasFocus
              ? Colors.transparent
              : premiumSecondaryTextColor.withOpacity(0.3),
          width: 1.5,
        ),
        gradient: focusNode.hasFocus
            ? const LinearGradient(
                colors: [premiumPrimaryColor, premiumAccentColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        boxShadow: const [
          BoxShadow(
            color: premiumShadowColor,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search,
              color: premiumSecondaryTextColor, size: 24),
          hintText: 'Search electronics, fashion, jewellery...',
          hintStyle: GoogleFonts.roboto(
            color: premiumSecondaryTextColor.withOpacity(0.7),
            fontSize: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          fillColor: Colors.white,
          filled: true,
        ),
        style: GoogleFonts.roboto(
          color: premiumTextColor,
          fontSize: 16,
        ),
        onSubmitted: onSearch,
      ),
    );
  }

  /// Builds the navigation drawer with all menu items.
  Drawer buildDrawer(BuildContext context) {
    final app = context.watch<AppState>();
    final isLoggedIn = app.session != null;
    final profile = app.profile;

    return Drawer(
      backgroundColor: premiumCardColor,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [premiumBackgroundColor, premiumCardColor],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Drawer Header
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    premiumPrimaryColor,
                    premiumPrimaryColor.withOpacity(0.8)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: premiumPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isLoggedIn
                        ? 'Hello, ${profile?['full_name'] ?? 'User'}!'
                        : 'Welcome, Guest!',
                    style: GoogleFonts.roboto(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (isLoggedIn)
                    Text(
                      app.session!.user.email ?? '',
                      style: GoogleFonts.roboto(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),

            // Menu Items
            _DrawerItem(
              icon: Icons.home,
              title: 'Home',
              onTap: () => _navigateTo(context, '/'),
            ),
            _DrawerItem(
              icon: Icons.person,
              title: 'Account',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/account' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.shopping_cart,
              title: 'Cart',
              onTap: () => _navigateTo(context, isLoggedIn ? '/cart' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.category,
              title: 'Categories',
              onTap: () => _navigateTo(context, '/categories'),
            ),
            _DrawerItem(
              icon: Icons.receipt,
              title: 'My Orders',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/orders' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.favorite,
              title: 'Wishlist',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/wishlist' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.notifications,
              title: 'Notifications',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/notifications' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.payment,
              title: 'Transactions',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/transactions' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.local_offer,
              title: 'Coupons / Offers',
              onTap: () =>
                  _navigateTo(context, isLoggedIn ? '/coupons' : '/auth'),
            ),
            _DrawerItem(
              icon: Icons.support_agent,
              title: 'Contact Support',
              onTap: () => _navigateTo(context, '/support'),
            ),
            _DrawerItem(
              icon: Icons.settings,
              title: 'Settings',
              onTap: () => _navigateTo(context, '/settings'),
            ),

            // Seller Dashboard (if seller)
            if (profile?['is_seller'] == true)
              _DrawerItem(
                icon: Icons.store,
                title: 'Seller Dashboard',
                onTap: () =>
                    _navigateTo(context, isLoggedIn ? '/seller' : '/auth'),
              ),

            // Logout
            if (isLoggedIn)
              _DrawerItem(
                icon: Icons.logout,
                title: 'Logout',
                color: premiumErrorColor,
                onTap: () => _showLogoutDialog(context),
              ),
          ],
        ),
      ),
    );
  }

  /// Navigates to a route and closes the drawer.
  void _navigateTo(BuildContext context, String route) {
    if (context.mounted) {
      Navigator.pop(context);
      context.go(route);
    }
  }

  /// Shows a confirmation dialog for logging out.
  void _showLogoutDialog(BuildContext context) {
    if (context.mounted) {
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Logout',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to logout?',
              style: GoogleFonts.roboto()),
          actions: [
            TextButton(
              onPressed: () {
                if (context.mounted) Navigator.pop(context);
              },
              child: Text('Cancel',
                  style: GoogleFonts.roboto(color: premiumSecondaryTextColor)),
            ),
            TextButton(
              onPressed: () async {
                if (context.mounted) {
                  Navigator.pop(context);
                  final error = await context.read<AppState>().signOut();
                  if (error != null && context.mounted) {
                    Fluttertoast.showToast(
                      msg: error,
                      backgroundColor: premiumErrorColor,
                      textColor: Colors.white,
                      fontSize: 15,
                      toastLength: Toast.LENGTH_LONG,
                      gravity: ToastGravity.TOP,
                    );
                  } else if (context.mounted) {
                    context.go('/auth');
                  }
                }
              },
              child: Text('Logout',
                  style: GoogleFonts.roboto(color: premiumErrorColor)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isLoggedIn = app.session != null;

    return AppBar(
      title: Image.asset(
        'assets/markeet.png',
        height: 48,
        fit: BoxFit.contain,
      ),
      elevation: 4,
      shadowColor: premiumShadowColor,
      backgroundColor: premiumCardColor,
      actions: [
        // Search Button
        IconButton(
          icon: const Icon(Icons.search, color: premiumPrimaryColor),
          tooltip: 'Search',
          onPressed: () => _showSearchDialog(context),
        ),

        // Orders Button
        IconButton(
          icon: const Icon(Icons.receipt, color: premiumPrimaryColor),
          tooltip: 'My Orders',
          onPressed: () {
            if (isLoggedIn) {
              context.go('/orders');
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Please log in to view your orders',
                    style: GoogleFonts.roboto(color: Colors.white),
                  ),
                  backgroundColor: premiumErrorColor,
                ),
              );
              context.go('/auth');
            }
          },
        ),

        // Notifications Button
        IconButton(
          icon: const Icon(Icons.notifications, color: premiumPrimaryColor),
          tooltip: 'Notifications',
          onPressed: () => context.go('/notifications'),
        ),
      ],
    );
  }

  /// Shows the search dialog.
  void _showSearchDialog(BuildContext context) {
    final controller = TextEditingController();
    final focusNode = FocusNode();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: premiumCardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: _buildSearchBar(
          context,
          controller,
          focusNode,
          (value) {
            if (context.mounted) {
              Navigator.pop(context);
              context.go('/products?search=$value');
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(
              'Cancel',
              style: GoogleFonts.roboto(color: premiumSecondaryTextColor),
            ),
          ),
        ],
      ),
    ).then((_) {
      controller.dispose();
      focusNode.dispose();
    });
  }
}

/// A single drawer menu item widget.
class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              color: color ?? premiumPrimaryColor,
              size: 24,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: GoogleFonts.roboto(
                color: color ?? premiumTextColor,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
