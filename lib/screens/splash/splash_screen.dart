import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Animated splash screen for Markeet app.
/// Shows blue background with white icon, then transitions to market logo.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _iconController;
  late AnimationController _logoController;
  late AnimationController _fadeOutController;

  // Animations
  late Animation<double> _iconScale;
  late Animation<double> _iconOpacity;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _fadeOut;

  // State
  bool _showLogo = false;

  // Premium blue color
  static const _primaryBlue = Color(0xFF1A237E);

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startAnimationSequence();
  }

  void _setupAnimations() {
    // Icon animation: scale up with bounce + fade in
    _iconController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _iconScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _iconController, curve: Curves.elasticOut),
    );
    _iconOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _iconController, curve: Curves.easeIn),
    );

    // Logo animation: scale up with ease + fade in
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeIn),
    );

    // Fade out everything before navigation
    _fadeOutController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fadeOutController, curve: Curves.easeOut),
    );
  }

  void _startAnimationSequence() async {
    // Phase 1: Show icon with animation
    await Future.delayed(const Duration(milliseconds: 200));
    _iconController.forward();

    // Phase 2: Transition to logo
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() => _showLogo = true);
      _logoController.forward();
    }

    // Phase 3: Fade out and navigate
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      await _fadeOutController.forward();
      context.go('/');
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    _logoController.dispose();
    _fadeOutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primaryBlue,
      body: FadeTransition(
        opacity: _fadeOut.status == AnimationStatus.forward ||
                _fadeOut.status == AnimationStatus.completed
            ? _fadeOut
            : const AlwaysStoppedAnimation(1.0),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _primaryBlue,
                _primaryBlue.withValues(alpha: 0.9),
              ],
            ),
          ),
          child: Center(
            child: _showLogo ? _buildLogoSection() : _buildIconSection(),
          ),
        ),
      ),
    );
  }

  Widget _buildIconSection() {
    return AnimatedBuilder(
      animation: _iconController,
      builder: (context, child) {
        return Opacity(
          opacity: _iconOpacity.value,
          child: Transform.scale(
            scale: _iconScale.value,
            child: Image.asset(
              'assets/icon/icon.png',
              width: 120,
              height: 120,
              color: Colors.white, // White tint on the icon
              colorBlendMode: BlendMode.srcIn,
            ),
          ),
        );
      },
    );
  }

  Widget _buildLogoSection() {
    return AnimatedBuilder(
      animation: _logoController,
      builder: (context, child) {
        return Opacity(
          opacity: _logoOpacity.value,
          child: Transform.scale(
            scale: _logoScale.value,
            child: Image.asset(
              'assets/markeet.png',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}
