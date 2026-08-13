import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../providers/settings_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);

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
                    children: [
                      IconButton(
                        onPressed: () => context.go(AppRoutes.settings),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Notification Settings',
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PREFERENCES',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Toggles
                    _buildToggleTile(
                      title: 'Push Notifications',
                      subtitle: 'Receive layout synchronization updates and server logs',
                      value: settings.pushNotifications,
                      onChanged: (val) {
                        ref.read(appSettingsProvider.notifier).updateSetting('pushNotifications', val);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildToggleTile(
                      title: 'Connection Status Alerts',
                      subtitle: 'Notify instantly when desktop agent disconnects',
                      value: settings.connectionAlerts,
                      onChanged: (val) {
                        ref.read(appSettingsProvider.notifier).updateSetting('connectionAlerts', val);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildToggleTile(
                      title: 'Haptic Key Feedback',
                      subtitle: 'Vibrate device on deck button presses',
                      value: settings.hapticFeedback,
                      onChanged: (val) {
                        ref.read(appSettingsProvider.notifier).updateSetting('hapticFeedback', val);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildToggleTile(
                      title: 'Play Click Sounds',
                      subtitle: 'Trigger audio click sound feedback on tap',
                      value: settings.playClickSounds,
                      onChanged: (val) {
                        ref.read(appSettingsProvider.notifier).updateSetting('playClickSounds', val);
                      },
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

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: 16,
      tintColor: Colors.white.withValues(alpha: 0.02),
      borderColor: Colors.white.withValues(alpha: 0.06),
      child: SwitchListTile(
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white30, fontSize: 11),
        ),
        value: value,
        activeThumbColor: AppColors.accent,
        onChanged: onChanged,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}
