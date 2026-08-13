import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../providers/buttons_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class ProfilesScreen extends ConsumerStatefulWidget {
  const ProfilesScreen({super.key});

  @override
  ConsumerState<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends ConsumerState<ProfilesScreen> {
  @override
  Widget build(BuildContext context) {
    final activeProfile = ref.watch(activeProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Top AppBar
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
                              color: AppColors.accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'DECKFLOW',
                            style: AppTextStyles.headlineMedium.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          // Synced indicator
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ).animate(onPlay: (c) => c.repeat()).scale(
                                      begin: const Offset(0.7, 0.7),
                                      end: const Offset(1.3, 1.3),
                                      duration: 800.ms,
                                    ).then().scale(
                                      begin: const Offset(1.3, 1.3),
                                      end: const Offset(0.7, 0.7),
                                      duration: 800.ms,
                                    ),
                                const SizedBox(width: 6),
                                Text(
                                  'SYNCED',
                                  style: AppTextStyles.caption.copyWith(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(
                              Icons.sensors_rounded,
                              color: AppColors.accent,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Scrollable Main Content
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
                    // Header title
                    Text(
                      'Button Layouts',
                      style: AppTextStyles.displayMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 4),
                    Text(
                      'Select your active control surface preset.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w300,
                      ),
                    ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
                    const SizedBox(height: 28),

                    // Profiles list
                    ...ref.watch(profilesProvider).map((profileName) {
                      IconData profileIcon = Icons.dashboard_rounded;
                      String subtitle = 'Custom User Button Layout';
                      String title = profileName;

                      if (profileName == 'default') {
                        title = 'Default Profile';
                        subtitle = 'General Media & PC Utility Layout';
                        profileIcon = Icons.dashboard_rounded;
                      } else if (profileName == 'Streaming') {
                        title = 'Streaming';
                        subtitle = 'OBS, Twitch, Chat, Alerts';
                        profileIcon = Icons.live_tv_rounded;
                      } else if (profileName == 'Gaming') {
                        title = 'Gaming';
                        subtitle = 'Discord, Spotify, In-game Macros';
                        profileIcon = Icons.sports_esports_rounded;
                      } else if (profileName == 'Video Editing') {
                        title = 'Video Editing';
                        subtitle = 'Premiere Pro, DaVinci, Timelines';
                        profileIcon = Icons.video_camera_back_rounded;
                      }

                      final isPreset = profileName == 'default' || profileName == 'Streaming' || profileName == 'Gaming' || profileName == 'Video Editing';
                      return Column(
                        children: [
                          _buildProfileCard(
                            title: title,
                            subtitle: subtitle,
                            icon: profileIcon,
                            isActive: activeProfile == profileName,
                            onTap: () => ref.read(buttonsProvider.notifier).switchProfile(profileName),
                            onRename: isPreset ? null : () => _showRenameProfileDialog(profileName),
                            onDelete: isPreset ? null : () => _showDeleteProfileDialog(profileName),
                          ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),
                          const SizedBox(height: 16),
                        ],
                      );
                    }).toList(),

                    // Session Health
                    _buildSessionHealthCard()
                        .animate()
                        .fadeIn(delay: 350.ms, duration: 350.ms),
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
                      onPressed: () {},
                      icon: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.accent,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: () => context.go(AppRoutes.settings),
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: AppColors.textTertiary,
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

  void _showRenameProfileDialog(String oldName) {
    final controller = TextEditingController(text: oldName);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            side: const BorderSide(color: AppColors.glassBorder),
          ),
          title: const Text('Rename Custom Layout', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'New layout name',
              hintStyle: TextStyle(color: Colors.white24),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty && name != oldName) {
                  ref.read(buttonsProvider.notifier).renameProfile(oldName, name);
                }
                Navigator.pop(ctx);
              },
              child: const Text('Rename', style: TextStyle(color: AppColors.accent)),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteProfileDialog(String profileName) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            side: const BorderSide(color: AppColors.glassBorder),
          ),
          title: const Text('Delete Custom Layout', style: TextStyle(color: Colors.white)),
          content: Text(
            'Are you sure you want to delete "$profileName"? This action cannot be undone.',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                ref.read(buttonsProvider.notifier).deleteProfile(profileName);
                Navigator.pop(ctx);
              },
              child: const Text('Delete', style: TextStyle(color: AppColors.error)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    VoidCallback? onRename,
    VoidCallback? onDelete,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(22),
      borderRadius: 24,
      borderColor: isActive ? AppColors.accent.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.08),
      tintColor: isActive ? AppColors.accent.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.03),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accent.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isActive ? AppColors.accent.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05)),
                ),
                child: Icon(
                  icon,
                  color: isActive ? AppColors.accent : AppColors.textSecondary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onRename != null) ...[
                    IconButton(
                      onPressed: onRename,
                      icon: const Icon(Icons.edit_rounded, size: 18, color: Colors.white54),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (onDelete != null) ...[
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ACTIVE',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: 46,
              decoration: BoxDecoration(
                color: isActive ? AppColors.accent.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isActive ? AppColors.accent.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.08)),
              ),
              child: Center(
                child: Text(
                  isActive ? 'Active preset' : 'Set Active',
                  style: TextStyle(
                    color: isActive ? AppColors.accent : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionHealthCard() {
    return GlassCard(
      padding: const EdgeInsets.all(22),
      borderRadius: 24,
      borderColor: AppColors.accent.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SESSION HEALTH',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  fontSize: 10,
                ),
              ),
              const Icon(Icons.bolt_rounded, color: AppColors.accent, size: 18),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -1.0,
                      ),
                      children: [
                        TextSpan(text: '4'),
                        TextSpan(
                          text: 'ms',
                          style: TextStyle(fontSize: 16, color: Colors.white54, fontWeight: FontWeight.normal),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'NETWORK LATENCY',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
              // Sparkline graph
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(width: 5, height: 16, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 4),
                  Container(width: 5, height: 28, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 4),
                  Container(width: 5, height: 24, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 4),
                  Container(width: 5, height: 40, decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(4), boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 10)])),
                  const SizedBox(width: 4),
                  Container(width: 5, height: 32, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(4))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
