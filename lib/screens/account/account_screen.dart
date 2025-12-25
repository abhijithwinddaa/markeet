import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/supabase_utils.dart';
import '../../providers/app_state.dart';
import '../../widgets/footer.dart';

// Premium color palette - Deep Blue Theme
const premiumPrimaryColor = Color(0xFF1A237E);
const premiumPrimaryLight = Color(0xFF3949AB);
const premiumPrimaryDark = Color(0xFF0D1642);
const premiumAccentColor = Color(0xFFFFD740);
const premiumCardColor = Colors.white;
const premiumBackgroundColor = Color(0xFFF8F9FE);
const premiumTextColor = Color(0xFF212121);
const premiumSecondaryTextColor = Color(0xFF757575);
const premiumSuccessColor = Color(0xFF2ECC71);
const premiumErrorColor = Color(0xFFEF4444);
const premiumWarningColor = Color(0xFFF59E0B);

// Default Bengaluru location
const _blr = {'lat': 12.9716, 'lon': 77.5946};

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage>
    with TickerProviderStateMixin {
  final _spb = Supabase.instance.client;

  // Core models
  Session? _session;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _seller;

  // Stats
  int _ordersCount = 0;
  int _wishlistCount = 0;
  int _couponsCount = 0;
  int _notificationsCount = 0;

  // UI helpers
  bool _loading = true;
  String? _err;

  // Animation controllers
  late AnimationController _headerAnimController;
  late Animation<double> _headerAnimation;

  // Menu items data
  final List<_MenuItemData> _menuItems = [
    _MenuItemData(
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag,
      label: 'My Orders',
      route: '/orders',
      color: const Color(0xFF3B82F6),
      gradient: const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    ),
    _MenuItemData(
      icon: Icons.favorite_outline,
      activeIcon: Icons.favorite,
      label: 'Wishlist',
      route: '/wishlist',
      color: const Color(0xFFEF4444),
      gradient: const [Color(0xFFEF4444), Color(0xFFDC2626)],
    ),
    _MenuItemData(
      icon: Icons.notifications_outlined,
      activeIcon: Icons.notifications,
      label: 'Notifications',
      route: '/notifications',
      color: const Color(0xFFF59E0B),
      gradient: const [Color(0xFFF59E0B), Color(0xFFD97706)],
    ),
    _MenuItemData(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: 'Transactions',
      route: '/transactions',
      color: const Color(0xFF10B981),
      gradient: const [Color(0xFF10B981), Color(0xFF059669)],
    ),
    _MenuItemData(
      icon: Icons.local_offer_outlined,
      activeIcon: Icons.local_offer,
      label: 'Coupons & Offers',
      route: '/coupons',
      color: const Color(0xFF8B5CF6),
      gradient: const [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
    ),
    _MenuItemData(
      icon: Icons.category_outlined,
      activeIcon: Icons.category,
      label: 'Categories',
      route: '/categories',
      color: const Color(0xFF06B6D4),
      gradient: const [Color(0xFF06B6D4), Color(0xFF0891B2)],
    ),
    _MenuItemData(
      icon: Icons.headset_mic_outlined,
      activeIcon: Icons.headset_mic,
      label: 'Contact Support',
      route: '/support',
      color: const Color(0xFF6366F1),
      gradient: const [Color(0xFF6366F1), Color(0xFF4F46E5)],
    ),
    _MenuItemData(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Settings',
      route: '/settings',
      color: const Color(0xFF64748B),
      gradient: const [Color(0xFF64748B), Color(0xFF475569)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _headerAnimation = CurvedAnimation(
      parent: _headerAnimController,
      curve: Curves.easeOutCubic,
    );
    _headerAnimController.forward();
    _load();
  }

  @override
  void dispose() {
    _headerAnimController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _session = _spb.auth.currentSession;
      if (_session == null) {
        if (mounted) context.go('/auth');
        return;
      }

      // Fetch profile
      final profileData = await retry(() => _spb
          .from('profiles')
          .select()
          .eq('id', _session!.user.id)
          .maybeSingle());
      _profile = profileData;

      // Fetch seller info if exists
      final sellerData = await retry(() => _spb
          .from('sellers')
          .select()
          .eq('id', _session!.user.id)
          .maybeSingle());
      _seller = sellerData;

      // Fetch stats
      await _loadStats();
    } catch (e) {
      _err = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadStats() async {
    try {
      // Orders count
      final orders = await _spb
          .from('orders')
          .select('id')
          .eq('buyer_id', _session!.user.id);
      _ordersCount = (orders as List).length;

      // Wishlist count (if table exists)
      try {
        final wishlist = await _spb
            .from('wishlist')
            .select('id')
            .eq('user_id', _session!.user.id);
        _wishlistCount = (wishlist as List).length;
      } catch (_) {
        _wishlistCount = 0;
      }

      // Notifications count (if table exists)
      try {
        final notifications = await _spb
            .from('notifications')
            .select('id')
            .eq('user_id', _session!.user.id)
            .eq('is_read', false);
        _notificationsCount = (notifications as List).length;
      } catch (_) {
        _notificationsCount = 0;
      }

      // Coupons count
      try {
        final coupons = await _spb
            .from('user_coupons')
            .select('id')
            .eq('user_id', _session!.user.id)
            .eq('is_used', false);
        _couponsCount = (coupons as List).length;
      } catch (_) {
        _couponsCount = 0;
      }
    } catch (_) {
      // Stats are optional, don't fail the whole load
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: premiumErrorColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.logout, color: premiumErrorColor),
            ),
            const SizedBox(width: 12),
            Text('Logout',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: GoogleFonts.roboto(color: premiumSecondaryTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: GoogleFonts.roboto(color: premiumSecondaryTextColor)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: premiumErrorColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child:
                Text('Logout', style: GoogleFonts.roboto(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _spb.auth.signOut();
      await Provider.of<AppState>(context, listen: false).signOut();
      if (mounted) context.go('/');
    }
  }

  String _getInitials() {
    final name = _profile?['full_name'] ?? _session?.user.email ?? 'U';
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, math.min<int>(2, name.length)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    if (_loading) {
      return Scaffold(
        backgroundColor: premiumBackgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [premiumPrimaryColor, premiumPrimaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: premiumPrimaryColor.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Loading your account...',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: premiumSecondaryTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

      );
    }

    return Scaffold(
      backgroundColor: premiumBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _load,
        color: premiumPrimaryColor,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Premium Header
            SliverToBoxAdapter(child: _buildPremiumHeader(isTablet)),

            // Quick Stats
            SliverToBoxAdapter(child: _buildQuickStats()),

            // Seller Section (if applicable)
            if (_seller != null)
              SliverToBoxAdapter(child: _buildSellerCard()),

            // Menu Grid
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isTablet ? 4 : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildMenuTile(_menuItems[i], i),
                  childCount: _menuItems.length,
                ),
              ),
            ),

            // Logout Button
            SliverToBoxAdapter(child: _buildLogoutSection()),

            // Bottom padding
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomNavigationBar: const Footer(),
    );
  }

  Widget _buildPremiumHeader(bool isTablet) {
    return FadeTransition(
      opacity: _headerAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.3),
          end: Offset.zero,
        ).animate(_headerAnimation),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [premiumPrimaryDark, premiumPrimaryColor, premiumPrimaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x4D1A237E),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(isTablet ? 32 : 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Avatar
                      Hero(
                        tag: 'user-avatar',
                        child: Container(
                          width: isTablet ? 100 : 80,
                          height: isTablet ? 100 : 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [premiumAccentColor, Color(0xFFFFB300)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _getInitials(),
                              style: GoogleFonts.poppins(
                                fontSize: isTablet ? 36 : 28,
                                fontWeight: FontWeight.bold,
                                color: premiumPrimaryDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),

                      // User Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _profile?['full_name'] ?? 'Welcome!',
                              style: GoogleFonts.poppins(
                                fontSize: isTablet ? 28 : 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _session?.user.email ?? '',
                              style: GoogleFonts.roboto(
                                fontSize: isTablet ? 16 : 14,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            // Premium badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.verified,
                                      color: premiumAccentColor, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Verified Member',
                                    style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Edit Profile Button
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          onPressed: () => _showEditProfileSheet(),
                          icon: const Icon(Icons.edit_outlined,
                              color: Colors.white),
                          tooltip: 'Edit Profile',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: premiumCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem(
            icon: Icons.shopping_bag,
            value: _ordersCount.toString(),
            label: 'Orders',
            color: const Color(0xFF3B82F6),
          ),
          _buildStatDivider(),
          _buildStatItem(
            icon: Icons.favorite,
            value: _wishlistCount.toString(),
            label: 'Wishlist',
            color: const Color(0xFFEF4444),
          ),
          _buildStatDivider(),
          _buildStatItem(
            icon: Icons.local_offer,
            value: _couponsCount.toString(),
            label: 'Coupons',
            color: const Color(0xFF8B5CF6),
          ),
          _buildStatDivider(),
          _buildStatItem(
            icon: Icons.notifications,
            value: _notificationsCount.toString(),
            label: 'Alerts',
            color: const Color(0xFFF59E0B),
            showBadge: _notificationsCount > 0,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    bool showBadge = false,
  }) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            if (showBadge)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: premiumErrorColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: premiumTextColor,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 11,
            color: premiumSecondaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 50,
      color: Colors.grey.withValues(alpha: 0.2),
    );
  }

  Widget _buildSellerCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF10B981), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => context.go('/seller'),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.store, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _seller?['store_name'] ?? 'My Store',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Manage your seller dashboard',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile(_MenuItemData item, int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + (index * 100)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.go(item.route),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              color: premiumCardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: item.color.withValues(alpha: 0.15),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Background gradient accent
                Positioned(
                  right: -20,
                  top: -20,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          item.color.withValues(alpha: 0.15),
                          item.color.withValues(alpha: 0.05),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: item.gradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: item.color.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child:
                            Icon(item.icon, color: Colors.white, size: 26),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.label,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: premiumTextColor,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _signOut,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: premiumErrorColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: premiumErrorColor.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout, color: premiumErrorColor, size: 22),
                const SizedBox(width: 12),
                Text(
                  'Logout',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: premiumErrorColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditProfileSheet() {
    final nameController =
        TextEditingController(text: _profile?['full_name'] ?? '');
    final phoneController =
        TextEditingController(text: _profile?['phone_number'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Edit Profile',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: premiumTextColor,
                ),
              ),
              const SizedBox(height: 24),
              // Name field
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon:
                      const Icon(Icons.person, color: premiumPrimaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: premiumPrimaryColor, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Phone field
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon:
                      const Icon(Icons.phone, color: premiumPrimaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: premiumPrimaryColor, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await _spb.from('profiles').upsert({
                        'id': _session!.user.id,
                        'full_name': nameController.text.trim(),
                        'phone_number': phoneController.text.trim(),
                        'updated_at': DateTime.now().toIso8601String(),
                      });
                      Navigator.pop(ctx);
                      _load();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Profile updated successfully!',
                              style: GoogleFonts.roboto()),
                          backgroundColor: premiumSuccessColor,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Update failed: $e'),
                          backgroundColor: premiumErrorColor,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: premiumPrimaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                    shadowColor: premiumPrimaryColor.withValues(alpha: 0.4),
                  ),
                  child: Text(
                    'Save Changes',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// Menu item data class
class _MenuItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;
  final Color color;
  final List<Color> gradient;

  const _MenuItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.route,
    required this.color,
    required this.gradient,
  });
}
