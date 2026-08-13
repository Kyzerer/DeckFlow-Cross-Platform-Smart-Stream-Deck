import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Top App Bar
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
                          IconButton(
                            onPressed: () => context.go(AppRoutes.deck),
                            icon: const Icon(
                              Icons.grid_view_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'DECKFLOW',
                            style: AppTextStyles.headlineMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2.0,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.sensors_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Scrollable Content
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section
                    Text(
                      'Settings',
                      style: AppTextStyles.displayMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 4),
                    Text(
                      'Manage your account and app configurations.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                      ),
                    ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
                    const SizedBox(height: 32),

                    // User Profile Card
                    Consumer(
                      builder: (context, ref, child) {
                        final authState = ref.watch(authStateProvider);
                        final user = authState.value;
                        final profileAsync = ref.watch(profileProvider);
                        final profile = profileAsync.value;

                        final name = profile?.displayName ?? user?.displayName ?? 'DeckFlow User';
                        final email = user?.email ?? 'No active session';
                        final initial = name.substring(0, 1).toUpperCase();

                        final photo = profile?.photoBase64 ?? user?.photoURL;
                        ImageProvider? imageProvider;
                        if (photo != null && photo.isNotEmpty) {
                          if (photo.startsWith('http://') || photo.startsWith('https://')) {
                            imageProvider = NetworkImage(photo);
                          } else {
                            try {
                              imageProvider = MemoryImage(base64Decode(photo));
                            } catch (_) {}
                          }
                        }

                        return GlassCard(
                          padding: const EdgeInsets.all(18),
                          borderRadius: 24,
                          tintColor: Colors.white.withValues(alpha: 0.03),
                          borderColor: Colors.white.withValues(alpha: 0.08),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      color: AppColors.accentSubtle,
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                                      image: imageProvider != null
                                          ? DecorationImage(
                                              image: imageProvider,
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: imageProvider == null
                                        ? Center(
                                            child: Text(
                                              initial,
                                              style: const TextStyle(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: -2,
                                    right: -2,
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0xFF0e0e0e), width: 2),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: AppTextStyles.headlineMedium.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Text(
                                          email,
                                          style: AppTextStyles.caption.copyWith(
                                            color: Colors.white.withValues(alpha: 0.4),
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ).animate().fadeIn(delay: 150.ms, duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 24),

                    // Settings categories list
                    Column(
                      children: [
                        _buildCategoryRow(
                          icon: Icons.person_rounded,
                          title: 'Account',
                          subtitle: 'Profile, email, security',
                          onTap: () => context.go(AppRoutes.accountSettings),
                        ),
                        const SizedBox(height: 10),
                        _buildCategoryRow(
                          icon: Icons.palette_rounded,
                          title: 'Appearance',
                          subtitle: 'Themes, layout, visuals',
                          onTap: () => _showGridSelector(context, ref),
                        ),
                        const SizedBox(height: 10),
                        _buildCategoryRow(
                          icon: Icons.notifications_rounded,
                          title: 'Notifications',
                          subtitle: 'Alerts and activity updates',
                          onTap: () => context.go(AppRoutes.notificationSettings),
                        ),
                        const SizedBox(height: 10),
                        _buildCategoryRow(
                          icon: Icons.help_rounded,
                          title: 'Help & Support',
                          subtitle: 'Guides and customer service',
                          onTap: () => context.go(AppRoutes.helpSettings),
                        ),
                        const SizedBox(height: 10),
                        _buildCategoryRow(
                          icon: Icons.phonelink_setup_rounded,
                          title: 'How to Connect',
                          subtitle: 'Setup mobile and desktop sync',
                          onTap: () => _showConnectionGuide(context),
                        ),
                      ],
                    ).animate().fadeIn(delay: 250.ms, duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 32),

                    // Sign Out Button
                    GestureDetector(
                      onTap: () async {
                        await ref.read(authServiceProvider).signOut();
                      },
                      child: Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Sign Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 300.ms, duration: 350.ms),
                    const SizedBox(height: 24),

                    // Version Footer
                    Center(
                      child: Text(
                        'VERSION 2.4.0 • BUILD 892',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.2),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ).animate().fadeIn(delay: 350.ms, duration: 350.ms),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Bottom Navigation Bar.
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              height: 64,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                borderRadius: 32,
                tintColor: Colors.white.withValues(alpha: 0.03),
                borderColor: Colors.white.withValues(alpha: 0.08),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    IconButton(
                      onPressed: () => context.go(AppRoutes.deck),
                      icon: const Icon(
                        Icons.dashboard_rounded,
                        color: AppColors.textTertiary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: () => context.go(AppRoutes.monitoring),
                      icon: const Icon(
                        Icons.analytics_rounded,
                        color: AppColors.textTertiary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: () => context.go(AppRoutes.profiles),
                      icon: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.textTertiary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: AppColors.accent,
                        size: 26,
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



  void _showConnectionGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            side: const BorderSide(color: AppColors.glassBorder),
          ),
          title: const Row(
            children: [
              Icon(Icons.phonelink_setup_rounded, color: AppColors.accent, size: 24),
              SizedBox(width: 12),
              Text(
                'How to Connect',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGuideStep(
                  stepNum: '1',
                  title: 'Start Desktop Agent',
                  description: 'Run the "python main.py" agent on your computer and keep it open.',
                ),
                const SizedBox(height: 16),
                _buildGuideStep(
                  stepNum: '2',
                  title: 'Connect to Same Wi-Fi',
                  description: 'Ensure both your phone and computer are on the same local Wi-Fi network.',
                ),
                const SizedBox(height: 16),
                _buildGuideStep(
                  stepNum: '3',
                  title: 'Link via IP or QR Code',
                  description: 'Go to the "Connect" screen on mobile and enter your PC\'s IP address or scan the QR code.',
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, color: AppColors.accent, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Synchronization is instant and runs in real-time!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Got it', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGuideStep({
    required String stepNum,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNum,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showGridSelector(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0e0e0e),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final current = ref.watch(gridConfigProvider);
        final options = [
          const GridConfig(3, 3, '3 x 3 (Standard)'),
          const GridConfig(3, 6, '3 x 6 (Medium)'),
          const GridConfig(4, 8, '4 x 8 (Wide Deck)'),
          const GridConfig(4, 4, '4 x 4 (Square Deck)'),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Landscape Grid Customization',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose the grid dimension for landscape stream deck mode.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: 18),
                for (final opt in options)
                  ListTile(
                    title: Text(
                      opt.label,
                      style: TextStyle(
                        color: current.label == opt.label ? AppColors.accent : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: current.label == opt.label
                        ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
                        : null,
                    onTap: () {
                      ref.read(gridConfigProvider.notifier).update(opt);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 74,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Icon(icon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.2),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
