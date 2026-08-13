import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // App Bar.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 70,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.sensors_rounded,
                            color: AppColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'DeckFlow',
                            style: AppTextStyles.headlineMedium.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.settings_remote_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Scrollable Content.
            Positioned.fill(
              top: 70,
              bottom: 90,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingL,
                  vertical: AppTheme.spacingM,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Hero Section.
                    Center(
                      child: Column(
                        children: [
                          // Brand Icon with high glow.
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.accent.withValues(alpha: 0.1),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accent.withValues(alpha: 0.25),
                                      blurRadius: 45,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                              GlassCard(
                                padding: const EdgeInsets.all(AppTheme.spacingM),
                                borderRadius: 28,
                                child: const Icon(
                                  Icons.layers_rounded,
                                  color: AppColors.accent,
                                  size: 40,
                                ),
                              ),
                            ],
                          ).animate().fadeIn(duration: 400.ms).scale(
                                begin: const Offset(0.8, 0.8),
                                curve: Curves.easeOutBack,
                              ),
                          const SizedBox(height: 24),
                          // Title.
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [Colors.white, Color(0xFFC0C0C0)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ).createShader(bounds),
                            child: const Text(
                              'Welcome to DeckFlow',
                              style: AppTextStyles.display,
                              textAlign: TextAlign.center,
                            ),
                          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
                          const SizedBox(height: 12),
                          // Subtitle.
                          Text(
                            'Premium control for your professional desktop environment.',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w300,
                            ),
                            textAlign: TextAlign.center,
                          ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Network Scan Panel.
                    GlassCard(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      borderRadius: 24,
                      child: Stack(
                        children: [
                          // Scanning sweep animation.
                          AnimatedBuilder(
                            animation: _scanController,
                            builder: (context, child) {
                              return Positioned.fill(
                                child: FractionalTranslation(
                                  translation: Offset(0.0, _scanController.value * 2 - 1),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          AppColors.accentLight.withValues(alpha: 0.08),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Pulsing Green dot.
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.accent.withValues(alpha: 0.6),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ).animate(onPlay: (c) => c.repeat()).scale(
                                        begin: const Offset(0.8, 0.8),
                                        end: const Offset(1.3, 1.3),
                                        duration: 1000.ms,
                                        curve: Curves.easeInOut,
                                      ).then().scale(
                                        begin: const Offset(1.3, 1.3),
                                        end: const Offset(0.8, 0.8),
                                        duration: 1000.ms,
                                        curve: Curves.easeInOut,
                                      ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'SCANNING NETWORK',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.accent.withValues(alpha: 0.8),
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Searching for desktop agent...',
                                style: AppTextStyles.headlineSmall.copyWith(
                                  color: AppColors.textPrimary.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ensuring local discovery is active',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textTertiary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 300.ms, duration: 400.ms).slideY(begin: 0.15, end: 0),
                    const SizedBox(height: 24),

                    // Connection Requirements cards.
                    Column(
                      children: [
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingL,
                            vertical: AppTheme.spacingM,
                          ),
                          borderRadius: 20,
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: const Icon(
                                  Icons.wifi_rounded,
                                  color: AppColors.accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Network Match',
                                      style: AppTextStyles.labelLarge.copyWith(color: AppColors.textPrimary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Same Wi-Fi network required.',
                                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingL,
                            vertical: AppTheme.spacingM,
                          ),
                          borderRadius: 20,
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: const Icon(
                                  Icons.desktop_windows_rounded,
                                  color: AppColors.accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Agent Running',
                                      style: AppTextStyles.labelLarge.copyWith(color: AppColors.textPrimary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Open DeckFlow Agent on your PC.',
                                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms, duration: 400.ms).slideY(begin: 0.15, end: 0),
                    const SizedBox(height: 32),

                    // Manual Connection Action.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => context.go(AppRoutes.connect),
                              child: GlassCard(
                                padding: EdgeInsets.zero,
                                borderRadius: 28,
                                tintColor: Colors.white.withValues(alpha: 0.05),
                                borderColor: Colors.white.withValues(alpha: 0.12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.add_link_rounded,
                                      color: AppColors.textPrimary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Manual Connection',
                                      style: AppTextStyles.button.copyWith(color: AppColors.textPrimary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: 500.ms, duration: 400.ms).slideY(begin: 0.15, end: 0),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // Bottom Nav Bar.
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              height: 56,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                borderRadius: 28,
                tintColor: Colors.white.withValues(alpha: 0.03),
                borderColor: Colors.white.withValues(alpha: 0.08),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.grid_view_rounded,
                        color: AppColors.accent,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.analytics_rounded,
                        color: AppColors.textSecondary,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.textSecondary,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: AppColors.textSecondary,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
