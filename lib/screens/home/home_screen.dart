import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/supabase_utils.dart';
import '../../providers/app_state.dart';
// Footer and Header are provided by _chrome() wrapper in main.dart

// Premium color palette
const premiumPrimaryColor = Color(0xFF1A237E);
const premiumAccentColor = Color(0xFFFFD740);
const premiumBackgroundColor = Color(0xFFF5F5F5);
const premiumCardColor = Colors.white;
const premiumTextColor = Color(0xFF212121);
const premiumSecondaryTextColor = Color(0xFF757575);
const premiumShadowColor = Color(0x1A000000);
const premiumErrorColor = Color(0xFFEF4444);
const premiumSuccessColor = Color(0xFF2ECC71);

const kRadiusKm = 40.0;
const _bengaluru = {'lat': 12.9753, 'lon': 77.591};

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final _spb = Supabase.instance.client;

  // Data
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _banners = [];

  // UI
  bool _loadingProducts = true;
  bool _loadingBanners = true;
  bool _loadingCategories = true;
  String? _error;
  String _search = '';
  int _currentBannerIndex = 0;
  String? _userName;
  final _searchController = TextEditingController();
  Timer? _debounce;

  // Helpers
  double _distanceKm(Map<String, double>? a, Map<String, dynamic> b) {
    if (a == null ||
        a.isEmpty ||
        b['latitude'] == null ||
        b['longitude'] == null) return 1e9;
    const R = 6371;
    final dLat = (b['latitude'] - a['lat']!) * math.pi / 180;
    final dLon = (b['longitude'] - a['lon']!) * math.pi / 180;
    final aa = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(a['lat']! * math.pi / 180) *
            math.cos(b['latitude'] * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return R * 2 * math.atan2(math.sqrt(aa), math.sqrt(1 - aa));
  }

  Map<String, double> _sanitiseCoords(Map<String, double> loc) {
    if (loc['lat']! < 5 || loc['lat']! > 40) return _bengaluru;
    return loc;
  }

  String _formatCurrency(num value) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(value);
  }

  Future<bool> _checkNetworkStatus() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      final isOnline = connectivityResult != ConnectivityResult.none;
      if (!isOnline && mounted) {
        Fluttertoast.showToast(
          msg: 'No internet connection.',
          backgroundColor: premiumErrorColor,
          textColor: Colors.white,
          fontSize: 15,
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.TOP,
        );
      }
      return isOnline;
    } catch (e) {
      return false;
    }
  }

  // Load Data
  Future<void> _loadCategories() async {
    if (!(await _checkNetworkStatus())) {
      setState(() => _loadingCategories = false);
      return;
    }
    setState(() => _loadingCategories = true);
    try {
      final data = (await _spb
              .from('categories')
              .select('id, name, image_url, is_restricted')
              .order('name')
              .limit(6))
          .cast<Map<String, dynamic>>();
      setState(() {
        _categories = data;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load categories.';
        _categories = [];
      });
    } finally {
      setState(() => _loadingCategories = false);
    }
  }

  Future<void> _loadBanners() async {
    if (!(await _checkNetworkStatus())) {
      setState(() => _loadingBanners = false);
      return;
    }
    setState(() => _loadingBanners = true);
    try {
      final files = await _spb.storage.from('banner-images').list(path: '');
      final banners = files
          .where((f) =>
              f.name.endsWith('.jpg') ||
              f.name.endsWith('.jpeg') ||
              f.name.endsWith('.png') ||
              f.name.endsWith('.gif'))
          .map((f) => {
                'url': _spb.storage.from('banner-images').getPublicUrl(f.name),
                'name': f.name
              })
          .toList();
      setState(() {
        _banners = banners.isNotEmpty
            ? banners
            : [
                {'url': 'https://via.placeholder.com/1200x300', 'name': 'default'}
              ];
      });
    } catch (e) {
      setState(() {
        _banners = [
          {'url': 'https://via.placeholder.com/1200x300', 'name': 'default'}
        ];
      });
    } finally {
      setState(() => _loadingBanners = false);
    }
  }

  Future<void> _loadProducts() async {
    final app = context.read<AppState>();
    if (app.buyerLocation == null) {
      setState(() => _loadingProducts = false);
      return;
    }
    if (!(await _checkNetworkStatus())) {
      setState(() => _loadingProducts = false);
      return;
    }
    setState(() => _loadingProducts = true);
    final buyer = _sanitiseCoords(app.buyerLocation!);
    try {
      final sellers = (await retry(() => _spb
              .from('sellers')
              .select('id, latitude, longitude, store_name')
              .not('latitude', 'is', null)
              .not('longitude', 'is', null)))
          .cast<Map<String, dynamic>>();

      final nearbySellers = sellers
          .where((s) => _distanceKm(buyer, s) <= kRadiusKm)
          .map((s) => {
                ...s,
                'distance': _distanceKm(buyer, s),
              })
          .toList()
        ..sort(
            (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

      if (nearbySellers.isEmpty) {
        setState(() => _products = []);
        return;
      }

      final nearbySellerIds = nearbySellers.map((s) => s['id']).toList();

      final productData = (await retry(() => _spb
              .from('products')
              .select(
                  'id, title, price, original_price, discount_amount, images, seller_id, stock, category_id')
              .eq('is_approved', true)
              .eq('status', 'active')
              .inFilter('seller_id', nearbySellerIds)))
          .cast<Map<String, dynamic>>();

      final mappedProducts = productData.map((product) {
        final validImages = (product['images'] as List).isNotEmpty
            ? (product['images'] as List)
                .where((img) => img is String && img.trim().isNotEmpty)
                .toList()
            : ['https://via.placeholder.com/150'];
        return {
          'id': product['id'],
          'name': product['title'] ?? 'Unnamed Product',
          'images': validImages,
          'price': (product['price'] as num?)?.toDouble() ?? 0.0,
          'original_price': (product['original_price'] as num?)?.toDouble(),
          'discount_amount':
              (product['discount_amount'] as num?)?.toDouble() ?? 0.0,
          'stock': product['stock'] ?? 0,
          'category_id': product['category_id'],
          'display_price': (product['price'] as num?)?.toDouble() ?? 0.0,
          'display_original_price': product['original_price'],
          'distance': _distanceKm(
              buyer,
              sellers.firstWhere((s) => s['id'] == product['seller_id'],
                  orElse: () => {})),
        };
      }).toList()
        ..sort((a, b) => a['display_price'].compareTo(b['display_price']));

      setState(() {
        _products = mappedProducts;
        _error = null;
      });
    } catch (e) {
      final errorMessage = e.toString().contains('Network')
          ? 'Network error. Please check your connection.'
          : 'Failed to load products.';
      setState(() {
        _error = errorMessage;
        _products = [];
      });
    } finally {
      setState(() => _loadingProducts = false);
    }
  }

  Future<void> _loadUserProfile() async {
    final app = context.read<AppState>();
    if (app.session == null) return;
    try {
      final response = await _spb
          .from('profiles')
          .select('full_name')
          .eq('id', app.session!.user.id)
          .maybeSingle();
      setState(() {
        _userName = response?['full_name'] ?? 'User';
      });
    } catch (e) {
      setState(() {
        _userName = 'User';
      });
    }
  }

  Future<void> _addToCart(Map<String, dynamic> product,
      {bool isBuyNow = false}) async {
    if (product['stock'] <= 0) {
      Fluttertoast.showToast(
        msg: 'Out of stock.',
        backgroundColor: premiumErrorColor,
        textColor: Colors.white,
      );
      return;
    }
    final app = context.read<AppState>();
    if (app.session == null) {
      Fluttertoast.showToast(
        msg: 'Please log in to add items to cart.',
        backgroundColor: premiumErrorColor,
        textColor: Colors.white,
      );
      context.go('/auth');
      return;
    }
    if (!(await _checkNetworkStatus())) return;
    try {
      final existingCartItem = await _spb
          .from('cart')
          .select('id, quantity')
          .eq('user_id', app.session!.user.id)
          .eq('product_id', product['id'])
          .maybeSingle();

      if (existingCartItem != null) {
        final newQuantity = existingCartItem['quantity'] + 1;
        await _spb
            .from('cart')
            .update({'quantity': newQuantity}).eq('id', existingCartItem['id']);
        Fluttertoast.showToast(
          msg: '${product['name']} quantity updated!',
          backgroundColor: premiumSuccessColor,
          textColor: Colors.white,
        );
      } else {
        await _spb.from('cart').insert({
          'user_id': app.session!.user.id,
          'product_id': product['id'],
          'quantity': 1,
          'price': product['display_price'] as double,
          'title': product['name'],
        });
        Fluttertoast.showToast(
          msg: '${product['name']} added to cart!',
          backgroundColor: premiumSuccessColor,
          textColor: Colors.white,
        );
        if (isBuyNow && mounted) {
          context.go('/cart');
        }
      }
      await app.refreshCartCount();
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Failed to add to cart: $e',
        backgroundColor: premiumErrorColor,
        textColor: Colors.white,
      );
    }
  }

  Future<void> _loadEverything() async {
    setState(() {
      _loadingProducts = true;
      _loadingBanners = true;
      _loadingCategories = true;
    });
    await Future.wait([
      _loadCategories(),
      _loadBanners(),
      _loadProducts(),
      _loadUserProfile(),
    ]);
  }

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    app.ensureBuyerLocation().then((_) => _loadEverything());
    _searchController.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 300),
        () {
          setState(() {
            _search = _searchController.text.toLowerCase();
          });
        },
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // UI Helpers
  Widget _buildShimmer({required double height, required double width}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: premiumCardColor,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: premiumCardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: premiumShadowColor,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          prefixIcon:
              const Icon(Icons.search, color: premiumSecondaryTextColor),
          hintText: 'Search products...',
          hintStyle: GoogleFonts.roboto(
            color: premiumSecondaryTextColor.withValues(alpha: 0.7),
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
      ),
    );
  }

  Widget _buildBanners() {
    if (_loadingBanners) {
      return _buildShimmer(height: 200, width: double.infinity);
    }
    if (_banners.isEmpty) {
      return Container(
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No banners available',
            style: GoogleFonts.roboto(color: premiumSecondaryTextColor),
          ),
        ),
      );
    }
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: CarouselSlider(
            items: _banners
                .map((banner) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: banner['url'],
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 200,
                        placeholder: (context, url) =>
                            _buildShimmer(height: 200, width: double.infinity),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[300],
                          child: const Center(
                              child: Icon(Icons.broken_image,
                                  color: premiumSecondaryTextColor)),
                        ),
                      ),
                    ))
                .toList(),
            options: CarouselOptions(
              height: 200,
              autoPlay: true,
              viewportFraction: 1,
              autoPlayInterval: const Duration(seconds: 3),
              onPageChanged: (index, reason) {
                setState(() => _currentBannerIndex = index);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _banners.asMap().entries.map((entry) {
            return Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _currentBannerIndex == entry.key
                    ? premiumPrimaryColor
                    : Colors.grey[400],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCategories() {
    if (_loadingCategories) {
      return AnimationLimiter(
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.8,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: List.generate(
            6,
            (index) => _buildShimmer(height: 100, width: 140),
          ),
        ),
      );
    }
    if (_categories.isEmpty) {
      return Center(
        child: Text(
          'No categories available.',
          style: GoogleFonts.roboto(color: premiumSecondaryTextColor),
        ),
      );
    }
    return AnimationLimiter(
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 0.8,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _categories.asMap().entries.map((entry) {
          final c = entry.value;
          return AnimationConfiguration.staggeredGrid(
            position: entry.key,
            columnCount: 3,
            duration: const Duration(milliseconds: 600),
            child: ScaleAnimation(
              child: FadeInAnimation(
                child: InkWell(
                  onTap: () =>
                      context.go('/products?category=${c['id']}&fromCategories=true'),
                  borderRadius: BorderRadius.circular(12),
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    color: premiumCardColor,
                    child: Column(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12)),
                            child: CachedNetworkImage(
                              imageUrl: c['image_url'] ??
                                  'https://via.placeholder.com/150x150?text=Category',
                              fit: BoxFit.cover,
                              width: double.infinity,
                              placeholder: (context, url) =>
                                  _buildShimmer(height: 70, width: double.infinity),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.broken_image,
                                color: premiumSecondaryTextColor,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            c['name'].toString().trim(),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.roboto(
                              color: premiumTextColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final hasDiscount = product['original_price'] != null &&
        product['original_price'] > product['display_price'];
    return GestureDetector(
      onTap: () => context.go('/products/${product['id']}'),
      child: Container(
        decoration: BoxDecoration(
          color: premiumCardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: CachedNetworkImage(
                  imageUrl: product['images'][0],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[300],
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: premiumPrimaryColor.withValues(alpha: 0.1),
                    child: Icon(
                      Icons.image,
                      color: premiumPrimaryColor,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'],
                    style: GoogleFonts.roboto(
                      color: premiumTextColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _formatCurrency(product['display_price']),
                        style: GoogleFonts.roboto(
                          color: premiumPrimaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (hasDiscount) ...[
                        const SizedBox(width: 4),
                        Text(
                          _formatCurrency(product['original_price']),
                          style: GoogleFonts.roboto(
                            color: premiumSecondaryTextColor,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _addToCart(product),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: premiumPrimaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(
                        'Add to Cart',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProducts(List<Map<String, dynamic>> filtered) {
    if (_loadingProducts) {
      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: List.generate(
          6,
          (index) => Container(
            height: 280,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );
    }
    if (filtered.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.location_off, size: 64, color: premiumSecondaryTextColor),
            const SizedBox(height: 16),
            Text(
              'No products found nearby',
              style: GoogleFonts.roboto(
                color: premiumTextColor,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/products'),
              style: ElevatedButton.styleFrom(
                backgroundColor: premiumPrimaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Browse All Products',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.68,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: filtered.map((product) => _buildProductCard(product)).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final filtered = _search.isEmpty
        ? _products
        : _products
            .where((p) =>
                p['name'].toString().toLowerCase().contains(_search.toLowerCase()))
            .toList();

    if (!app.locationReady) {
      return Container(
        color: premiumBackgroundColor,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, size: 40, color: premiumPrimaryColor),
              const SizedBox(height: 12),
              Text(
                'Finding the best deals for you...',
                style: GoogleFonts.roboto(
                  fontSize: 20,
                  color: premiumTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              const CircularProgressIndicator(color: premiumPrimaryColor),
            ],
          ),
        ),
      );
    }

    if (_error != null && _products.isEmpty && _categories.isEmpty) {
      return Container(
        color: premiumBackgroundColor,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: premiumErrorColor, size: 48),
              const SizedBox(height: 12),
              Text(
                _error ?? 'Something went wrong',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  color: premiumErrorColor,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadEverything,
                style: ElevatedButton.styleFrom(
                  backgroundColor: premiumPrimaryColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'Retry',
                  style: GoogleFonts.roboto(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Main content - _chrome() provides Scaffold/Header/Footer
    return Container(
      color: premiumBackgroundColor,
      child: RefreshIndicator(
        onRefresh: _loadEverything,
        color: premiumPrimaryColor,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search bar removed - use header search icon instead (like Flipkart/Amazon)
              _buildBanners(),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Categories',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        color: premiumTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/categories'),
                      child: Text(
                        'See All',
                        style: GoogleFonts.roboto(
                          color: premiumPrimaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildCategories(),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Products Nearby',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        color: premiumTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/products'),
                      child: Text(
                        'See All',
                        style: GoogleFonts.roboto(
                          color: premiumPrimaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildProducts(filtered),
            ],
          ),
        ),
      ),
    );
  }
}
