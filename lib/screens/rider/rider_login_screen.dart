import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_lite/lucide_icons_lite.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/rider_session_provider.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/cards.dart';
import 'rider_dashboard_screen.dart';

class RiderLoginScreen extends StatefulWidget {
  const RiderLoginScreen({super.key});

  @override
  State<RiderLoginScreen> createState() => _RiderLoginScreenState();
}

class _RiderLoginScreenState extends State<RiderLoginScreen>
    with TickerProviderStateMixin {
  final identity = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;
  Offset _tilt = Offset.zero;

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat(reverse: true);

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  late final Animation<double> _entranceAnim = CurvedAnimation(
    parent: _entrance,
    curve: const Cubic(0.22, 1, 0.36, 1),
  );

  @override
  void initState() {
    super.initState();
    _entrance.forward();
    Future.microtask(() async {
      if (!mounted) return;
      final restored = await context.read<RiderSessionProvider>().restore();
      if (restored && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const RiderDashboardScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _ambient.dispose();
    _entrance.dispose();
    identity.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _submit(RiderSessionProvider p) async {
    FocusScope.of(context).unfocus();
    final ok = await p.login(identity.text.trim(), password.text);
    if (ok && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RiderDashboardScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed background image with slow animated zoom
          AnimatedBuilder(
            animation: _ambient,
            builder: (context, child) {
              final scale = reduceMotion ? 1.04 : 1.04 + (_ambient.value * 0.06);
              return Transform.scale(scale: scale, child: child);
            },
            child: Image.asset(
              'assets/images/hero_mobile_bg.webp',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),

          // Atmospheric dark gradient overlay for contrast & depth
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.dark.withValues(alpha: 0.72),
                  AppColors.dark.withValues(alpha: 0.58),
                  AppColors.dark.withValues(alpha: 0.88),
                ],
              ),
            ),
          ),

          // Floating animated 3D glow orbs
          if (!reduceMotion)
            AnimatedBuilder(
              animation: _ambient,
              builder: (context, _) {
                final wave = math.sin(_ambient.value * math.pi * 2);
                final cosWave = math.cos(_ambient.value * math.pi * 2);
                return Stack(
                  children: [
                    Positioned(
                      top: -50 + wave * 18,
                      right: -40 + cosWave * 12,
                      child: IgnorePointer(
                        child: Container(
                          width: 240,
                          height: 240,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.yellow.withValues(alpha: 0.34),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -60 - wave * 16,
                      left: -50 - cosWave * 12,
                      child: IgnorePointer(
                        child: Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.green.withValues(alpha: 0.36),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

          SafeArea(
            child: Column(
              children: [
                if (Navigator.canPop(context))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.14),
                            child: InkWell(
                              onTap: () => Navigator.pop(context),
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      LucideIcons.arrowLeft,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Back',
                                      style: AppText.body(
                                        size: 13,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 20,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: AnimatedBuilder(
                          animation: _entranceAnim,
                          builder: (context, child) {
                            final v = reduceMotion
                                ? 1.0
                                : _entranceAnim.value.clamp(0.0, 1.0);
                            final matrix = Matrix4.identity()
                              ..setEntry(3, 2, 0.0012)
                              ..translateByDouble(
                                0.0,
                                28.0 * (1 - v),
                                0.0,
                                1.0,
                              )
                              ..rotateX(0.07 * (1 - v));
                            return Opacity(
                              opacity: v,
                              child: Transform(
                                transform: matrix,
                                alignment: Alignment.center,
                                child: child,
                              ),
                            );
                          },
                          child: GestureDetector(
                            onPanUpdate: reduceMotion
                                ? null
                                : (details) {
                                    setState(() {
                                      _tilt = Offset(
                                        (_tilt.dx + details.delta.dy * 0.0008)
                                            .clamp(-0.045, 0.045),
                                        (_tilt.dy - details.delta.dx * 0.0008)
                                            .clamp(-0.045, 0.045),
                                      );
                                    });
                                  },
                            onPanEnd: reduceMotion
                                ? null
                                : (_) => setState(() => _tilt = Offset.zero),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0012)
                                ..rotateX(_tilt.dx)
                                ..rotateY(_tilt.dy),
                              transformAlignment: Alignment.center,
                              child: Consumer<RiderSessionProvider>(
                                builder: (context, p, _) {
                                  return _Glass3DLoginCard(
                                    ambient: _ambient,
                                    reduceMotion: reduceMotion,
                                    provider: p,
                                    identity: identity,
                                    password: password,
                                    obscure: obscure,
                                    onToggleObscure: () =>
                                        setState(() => obscure = !obscure),
                                    onSubmit: () => _submit(p),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass3DLoginCard extends StatelessWidget {
  const _Glass3DLoginCard({
    required this.ambient,
    required this.reduceMotion,
    required this.provider,
    required this.identity,
    required this.password,
    required this.obscure,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  final AnimationController ambient;
  final bool reduceMotion;
  final RiderSessionProvider provider;
  final TextEditingController identity;
  final TextEditingController password;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 48,
            spreadRadius: -10,
            offset: const Offset(0, 26),
          ),
          BoxShadow(
            color: AppColors.yellow.withValues(alpha: 0.14),
            blurRadius: 28,
            spreadRadius: -8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.92),
                  Colors.white.withValues(alpha: 0.84),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroBanner(ambient: ambient, reduceMotion: reduceMotion),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: provider.restoring
                        ? Padding(
                            key: const ValueKey('restoring'),
                            padding: const EdgeInsets.symmetric(vertical: 42),
                            child: Column(
                              children: [
                                const CircularProgressIndicator(
                                  color: AppColors.green,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Checking rider session…',
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            key: const ValueKey('form'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _InputLabel('Mobile number or Rider ID'),
                              const SizedBox(height: 8),
                              _LoginField(
                                controller: identity,
                                hint: 'e.g. 9876543210 or RDR-1024',
                                icon: LucideIcons.user,
                                textInputAction: TextInputAction.next,
                              ),
                              const SizedBox(height: 16),
                              const _InputLabel('Password'),
                              const SizedBox(height: 8),
                              _LoginField(
                                controller: password,
                                hint: 'Enter your password',
                                icon: LucideIcons.lock,
                                obscureText: obscure,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) {
                                  if (!provider.loading) onSubmit();
                                },
                                suffix: IconButton(
                                  onPressed: onToggleObscure,
                                  icon: Icon(
                                    obscure
                                        ? LucideIcons.eye
                                        : LucideIcons.eyeOff,
                                    size: 18,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              if (provider.error != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.red50,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.red100),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        LucideIcons.triangleAlert,
                                        size: 18,
                                        color: AppColors.red600,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          provider.error!,
                                          style: AppText.body(
                                            size: 13,
                                            weight: FontWeight.w700,
                                            color: AppColors.red700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              BrandButton(
                                label: provider.loading
                                    ? 'Signing in…'
                                    : 'Log in',
                                leading: LucideIcons.logIn,
                                size: BrandButtonSize.lg,
                                expand: true,
                                loading: provider.loading,
                                onPressed: provider.loading ? null : onSubmit,
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.emerald50,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.emerald100,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      LucideIcons.shieldCheck,
                                      size: 17,
                                      color: AppColors.green,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Only approved and active riders can access deliveries.',
                                        style: AppText.body(
                                          size: 12,
                                          weight: FontWeight.w600,
                                          color: AppColors.emerald900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.ambient, required this.reduceMotion});

  final AnimationController ambient;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.dark, Color(0xFF1A2A20)],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (!reduceMotion)
            AnimatedBuilder(
              animation: ambient,
              builder: (context, _) {
                final floatY = math.sin(ambient.value * math.pi * 2) * 5;
                return Positioned(
                  right: -6,
                  top: -6 + floatY,
                  child: IgnorePointer(
                    child: Transform(
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0015)
                        ..rotateZ(-0.12)
                        ..rotateY(0.18),
                      alignment: Alignment.center,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.yellow.withValues(alpha: 0.25),
                              AppColors.green.withValues(alpha: 0.15),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.yellow.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.navigation,
                          size: 30,
                          color: AppColors.yellow,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.yellow.withValues(alpha: 0.38),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const IconBadge(
                      LucideIcons.truck,
                      size: 46,
                      radius: 15,
                      shadow: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CITY DELIVERY',
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w800,
                          letterSpacing: 1.9,
                          color: AppColors.yellow,
                        ),
                      ),
                      Text(
                        'Rider partner portal',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Rider login',
                style: AppText.display(size: 30, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                'Use the mobile number or Rider ID issued after approval.',
                style: AppText.body(
                  size: 13.5,
                  color: Colors.white.withValues(alpha: 0.75),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  const _InputLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body(
        size: 13,
        weight: FontWeight.w800,
        color: AppColors.dark,
      ),
    );
  }
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffix,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final Widget? suffix;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D111713),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        style: AppText.body(
          size: 15,
          weight: FontWeight.w600,
          color: AppColors.dark,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppText.body(
            size: 14,
            color: AppColors.muted.withValues(alpha: 0.75),
          ),
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(icon, size: 18, color: AppColors.green),
          suffixIcon: suffix,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0x16000000)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0x16000000)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: AppColors.green, width: 1.8),
          ),
        ),
      ),
    );
  }
}
