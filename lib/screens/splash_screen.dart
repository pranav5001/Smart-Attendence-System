import 'package:flutter/material.dart';
import '../main.dart';
import 'login_screen.dart';

class TubeLightSplashScreen extends StatefulWidget {
  const TubeLightSplashScreen({super.key});

  @override
  State<TubeLightSplashScreen> createState() => _TubeLightSplashScreenState();
}

class _TubeLightSplashScreenState extends State<TubeLightSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _glowAnimation;      // tube light glow intensity
  late final Animation<double> _flickerAnimation;   // quick flicker before full light
  late final Animation<Color?> _bgColorAnimation;   // dark -> white background
  bool _isLit = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    // Flicker happens in the first 35% of the animation
    _flickerAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.2), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.2, end: 1.0), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.4), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.4, end: 1.0), weight: 66),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: Curves.easeInOut),
    ));

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
      ),
    );

    _bgColorAnimation = ColorTween(
      begin: AppColors.offBlack,
      end: AppColors.background,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeInOut),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_navigating) {
        _navigating = true;
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 500),
                pageBuilder: (_, anim, __) => const LoginScreen(),
                transitionsBuilder: (_, anim, __, child) =>
                    FadeTransition(opacity: anim, child: child),
              ),
            );
          }
        });
      }
    });
  }

  void _handleTap() {
    if (_isLit) return;
    setState(() => _isLit = true);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isLit ? (_bgColorAnimation.value ?? AppColors.offBlack) : AppColors.offBlack,
      body: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final glow = _isLit
                ? (_controller.value < 0.35 ? _flickerAnimation.value : _glowAnimation.value)
                : 0.0;
            final bgColor = _bgColorAnimation.value ?? AppColors.offBlack;

            return Scaffold(
              backgroundColor: bgColor,
              body: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft ambient glow flood once lit
                  if (glow > 0)
                    Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            AppColors.blueGrayLight.withOpacity(0.6 * glow),
                            Colors.transparent,
                          ],
                          radius: 0.9,
                        ),
                      ),
                    ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _TubeLight(glow: glow),
                      const SizedBox(height: 40),
                      AnimatedOpacity(
                        opacity: _isLit ? glow : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          _isLit ? 'Face Sync' : 'Tap the light to begin',
                          style: TextStyle(
                            color: _isLit
                                ? AppColors.blueGrayDark.withOpacity(glow)
                                : Colors.white54,
                            fontSize: _isLit ? 32 : 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TubeLight extends StatelessWidget {
  final double glow;
  const _TubeLight({required this.glow});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Ceiling mount / chain
        Container(width: 2, height: 30, color: Colors.grey.shade700),
        // The tube itself
        Container(
          width: 240,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            color: Color.lerp(
              const Color(0xFF37474F), // unlit tube color
              Colors.white,             // lit tube color
              glow,
            ),
            boxShadow: glow > 0
                ? [
                    BoxShadow(
                      color: AppColors.blueGrayLight.withOpacity(0.9 * glow),
                      blurRadius: 60 * glow,
                      spreadRadius: 10 * glow,
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.8 * glow),
                      blurRadius: 20 * glow,
                    ),
                  ]
                : [],
            border: Border.all(
              color: Colors.grey.shade600,
              width: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
