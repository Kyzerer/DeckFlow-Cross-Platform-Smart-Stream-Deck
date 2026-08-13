import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/settings_provider.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/deck_button.dart';
import '../providers/auth_provider.dart';
import '../providers/buttons_provider.dart';
import '../providers/connection_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/deck_button_widget.dart';
import '../widgets/glass_card.dart';

class DeckScreen extends ConsumerStatefulWidget {
  const DeckScreen({super.key});

  @override
  ConsumerState<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends ConsumerState<DeckScreen> {
  void _onButtonTapped(DeckButton button) {
    if (ref.read(accountMatchStateProvider) != AccountMatchState.matched) {
      return;
    }
    if (ref.read(appSettingsProvider).hapticFeedback) {
      HapticFeedback.vibrate();
    }
    final service = ref.read(webSocketServiceProvider);
    service.sendCommand(button.toCommand());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Triggered: ${button.label}',
          style: AppTextStyles.labelMedium.copyWith(color: Colors.white),
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildAccountMismatchOverlay(AccountMatchState state) {
    IconData icon;
    Color tintColor;
    Color borderColor;
    Color iconColor;
    String title;
    String description;
    bool showSpinner = false;

    switch (state) {
      case AccountMatchState.checking:
        icon = Icons.sync_rounded;
        tintColor = AppColors.accent.withValues(alpha: 0.05);
        borderColor = AppColors.accent.withValues(alpha: 0.2);
        iconColor = AppColors.accent;
        title = 'Verifying Account';
        description = 'Synchronizing credentials with the desktop agent. Please wait...';
        showSpinner = true;
        break;
      case AccountMatchState.desktopNotAuthenticated:
        icon = Icons.desktop_access_disabled_rounded;
        tintColor = Colors.orange.withValues(alpha: 0.05);
        borderColor = Colors.orange.withValues(alpha: 0.2);
        iconColor = Colors.orange;
        title = 'Desktop Agent Logged Out';
        description = 'Please sign into your account on the desktop agent app to enable buttons.';
        break;
      case AccountMatchState.mobileNotAuthenticated:
        icon = Icons.no_accounts_rounded;
        tintColor = Colors.red.withValues(alpha: 0.05);
        borderColor = Colors.red.withValues(alpha: 0.2);
        iconColor = Colors.red;
        title = 'Sign In Required';
        description = 'Please sign into your account on this mobile device.';
        break;
      case AccountMatchState.mismatched:
        icon = Icons.vpn_key_off_rounded;
        tintColor = AppColors.error.withValues(alpha: 0.1);
        borderColor = AppColors.error.withValues(alpha: 0.3);
        iconColor = AppColors.error;
        title = 'Account Mismatch';
        description = 'No buttons are functional because the account on this device does not match the desktop agent account. Please log into the same account on both.';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: SizedBox(
          width: 340,
          child: GlassCard(
            padding: const EdgeInsets.all(28),
            borderRadius: 24,
            tintColor: tintColor,
            borderColor: borderColor,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: showSpinner
                      ? const SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            color: AppColors.accent,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          icon,
                          color: iconColor,
                          size: 32,
                        ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (state != AccountMatchState.checking) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.02),
                      ),
                      onPressed: () async {
                        try {
                          await ref.read(authServiceProvider).signOut();
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Logout failed: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(
                        'LOG OUT',
                        style: AppTextStyles.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  @override
  Widget build(BuildContext context) {
    final connState = ref.watch(connectionProvider);

    ref.listen(connectionProvider, (_, next) {
      if (!next.isConnected) {
        context.go(AppRoutes.connect);
      }
    });

    final buttonsAsync = ref.watch(buttonsProvider);
    final gridConfig = ref.watch(gridConfigProvider);
    final matchState = ref.watch(accountMatchStateProvider);
    final showOverlay = matchState != AccountMatchState.matched && matchState != AccountMatchState.unavailable;
    final handshakeTimeout = ref.watch(handshakeTimeoutProvider);

    // Log the current UI state branch
    if (showOverlay) {
      if (matchState == AccountMatchState.checking) {
        print('[AUTH-UI] SHOWING VERIFYING ACCOUNT SCREEN');
        print('[AUTH-UI] accountMatchState: $matchState');
        print('[AUTH-UI] handshakeTimeout: $handshakeTimeout');
        print('[AUTH-UI] connectionState: $connState');
        print('[AUTH-UI] CHECKING -> showing verification');
      } else if (matchState == AccountMatchState.desktopNotAuthenticated) {
        print('[AUTH-UI] DESKTOP NOT AUTHENTICATED');
      } else if (matchState == AccountMatchState.mobileNotAuthenticated) {
        print('[AUTH-UI] MOBILE NOT AUTHENTICATED');
      } else if (matchState == AccountMatchState.mismatched) {
        print('[AUTH-UI] MISMATCHED -> showing mismatch');
      }
    } else {
      if (matchState == AccountMatchState.matched) {
        print('[AUTH-UI] MATCHED -> showing controls');
      } else if (matchState == AccountMatchState.unavailable) {
        print('[AUTH-UI] UNAVAILABLE');
      }
    }

    // If landscape mode: render fullscreen buttons grid ONLY
    if (MediaQuery.of(context).orientation == Orientation.landscape) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final R = gridConfig.rows;
                    final C = gridConfig.cols;
                    
                    // Premium uniform spacing (18px for 3x3, 12px for 4x4)
                    final double spacing = R == 3 ? 18.0 : 12.0;

                    // Calculate perfect cell size so buttons are square and fit the vertical constraints
                    final cellSize = (constraints.maxHeight - (R - 1) * spacing) / R;

                    final viewportHeight = R * cellSize + (R - 1) * spacing;
                    final viewportWidth = C * cellSize + (C - 1) * spacing;

                    final itemsPerPage = R * C;

                    return buttonsAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                      error: (err, _) => Center(child: Text('Error loading buttons', style: TextStyle(color: AppColors.error))),
                      data: (buttons) {
                        final totalItems = buttons.length + 1; // plus 1 for add button
                        final pageCount = (totalItems / itemsPerPage).ceil();

                        return PageView.builder(
                          itemCount: pageCount,
                          physics: const BouncingScrollPhysics(),
                          itemBuilder: (context, pageIndex) {
                            return Center(
                              child: Container(
                                width: viewportWidth,
                                height: viewportHeight,
                                alignment: Alignment.center,
                                child: GridView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: C, // Columns count
                                    crossAxisSpacing: spacing, // Tight, clean uniform spacing
                                    mainAxisSpacing: spacing,
                                    childAspectRatio: 1.0, // Perfect square buttons!
                                  ),
                                  itemCount: itemsPerPage,
                                  itemBuilder: (context, localIndex) {
                                    final globalIndex = pageIndex * itemsPerPage + localIndex;
                                    if (globalIndex < buttons.length) {
                                      final button = buttons[globalIndex];
                                      return DeckButtonWidget(
                                        key: ValueKey(button.id),
                                        button: button,
                                        onTap: () => _onButtonTapped(button),
                                        onLongPress: () => context.push(AppRoutes.buttonEditor, extra: button),
                                        disabled: showOverlay,
                                      );
                                    } else if (globalIndex == buttons.length) {
                                      return _AddButtonSlot(
                                        onTap: () => context.push(AppRoutes.buttonEditor, extra: null),
                                        disabled: showOverlay,
                                      );
                                    } else {
                                      return const _EmptySlotPlaceholder();
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            // Tiny floating exit button in top-right corner
            Positioned(
              top: 12,
              right: 12,
              child: Opacity(
                opacity: 0.3,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_exit_rounded, color: Colors.white, size: 20),
                    onPressed: () {
                      // Force portrait
                      SystemChrome.setPreferredOrientations([
                        DeviceOrientation.portraitUp,
                        DeviceOrientation.portraitDown,
                      ]);
                      // Re-allow auto rotate
                      SystemChrome.setPreferredOrientations([
                        DeviceOrientation.portraitUp,
                        DeviceOrientation.portraitDown,
                        DeviceOrientation.landscapeLeft,
                        DeviceOrientation.landscapeRight,
                      ]);
                    },
                  ),
                ),
              ),
            ),
            if (showOverlay) _buildAccountMismatchOverlay(matchState),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Top App Bar.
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
                            Icons.grid_view_rounded,
                            color: AppColors.accent,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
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
                          // Landscape mode trigger button
                          IconButton(
                            icon: const Icon(
                              Icons.screen_rotation_rounded,
                              color: AppColors.accent,
                              size: 20,
                            ),
                            tooltip: 'Landscape Deck Mode',
                            onPressed: () {
                              // Force landscape
                              SystemChrome.setPreferredOrientations([
                                DeviceOrientation.landscapeLeft,
                              ]);
                            },
                          ),
                          const SizedBox(width: 8),
                          // Live Indicator.
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ).animate(onPlay: (c) => c.repeat()).scale(
                                      begin: const Offset(0.7, 0.7),
                                      end: const Offset(1.3, 1.3),
                                      duration: 800.ms,
                                      curve: Curves.easeInOut,
                                    ).then().scale(
                                      begin: const Offset(1.3, 1.3),
                                      end: const Offset(0.7, 0.7),
                                      duration: 800.ms,
                                      curve: Curves.easeInOut,
                                    ),
                                const SizedBox(width: 6),
                                Text(
                                  'LIVE',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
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
                              color: AppColors.textSecondary,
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

            // Scrollable main canvas.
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
                    // Connection Status Card
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      borderRadius: 20,
                      tintColor: Colors.white.withValues(alpha: 0.04),
                      borderColor: Colors.white.withValues(alpha: 0.08),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.desktop_windows_rounded,
                                color: AppColors.accent,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (connState.deviceIp ?? 'DESKTOP-AGENT').toUpperCase(),
                                    style: AppTextStyles.labelLarge.copyWith(
                                      color: AppColors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        'LATENCY: ',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.textTertiary,
                                          fontSize: 10,
                                        ),
                                      ),
                                      Text(
                                        '12ms',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.accent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
                            ),
                            child: Text(
                              'CONNECTED',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 9,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 20),

                    // Grid of buttons
                    buttonsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                        ),
                      ),
                      error: (err, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'Error loading buttons',
                            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
                          ),
                        ),
                      ),
                      data: (buttons) {
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1,
                          ),
                          itemCount: buttons.length + 1,
                          itemBuilder: (context, index) {
                            if (index == buttons.length) {
                              return _AddButtonSlot(
                                onTap: () => context.push(AppRoutes.buttonEditor, extra: null),
                                disabled: showOverlay,
                              );
                            }
                            final button = buttons[index];
                            return DeckButtonWidget(
                              key: ValueKey(button.id),
                              button: button,
                              onTap: () => _onButtonTapped(button),
                              onLongPress: () => context.push(AppRoutes.buttonEditor, extra: button),
                              disabled: showOverlay,
                            ).animate().fadeIn(
                                  delay: Duration(milliseconds: index * 40),
                                  duration: 300.ms,
                                );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Active Context Preview Card
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          children: [
                            // Background Image
                            Positioned.fill(
                              child: Image.network(
                                'https://lh3.googleusercontent.com/aida-public/AB6AXuDPwcq9uByP-yn1o6C_LbGFNnlXVz4p0kNOW0xokSFCyHXSrNbbr9QwuqJYw55tVJjBNmCx3cmCWJSQmpj7g8_QaIZM1rPrgfwIDxp2VsQVoCOGeci3gB9tbdPM6wiJq6bKnk29tAj7A0dq3-YODMr3NgkQ7GK_EuHJSCqEkzTncX9_Vjpv_Tllnb9XZY4aQ1J13MTyM0OtT8X3vrhMHlx1lmqMgx1cl3m-4MjDRLgs77KltYMc0pEA6Vrv3X_uErlmdqFGEgDx0lw',
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Container(color: Colors.black45);
                                },
                                errorBuilder: (c, e, s) => Container(color: Colors.black45),
                              ),
                            ),
                            // Black gradient overlay
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.5),
                                      Colors.black,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Content info
                            Positioned(
                              left: 20,
                              right: 20,
                              bottom: 18,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NOW STREAMING',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Elden Ring: Shadow of the Erdtree',
                                    style: AppTextStyles.headlineMedium.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '1,204 Viewers • 02:14:32',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 200.ms, duration: 400.ms).slideY(begin: 0.15, end: 0),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Bottom Nav Bar.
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
                      onPressed: () {},
                      icon: const Icon(
                        Icons.grid_view_rounded,
                        color: AppColors.accent,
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
            if (showOverlay) _buildAccountMismatchOverlay(matchState),
          ],
        ),
      ),
    );
  }
}

class _AddButtonSlot extends StatelessWidget {
  const _AddButtonSlot({required this.onTap, this.disabled = false});

  final VoidCallback onTap;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: GlassCard(
        onTap: disabled ? null : onTap,
        borderRadius: 20,
        tintColor: Colors.white.withValues(alpha: 0.02),
        borderColor: Colors.white.withValues(alpha: 0.06),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, color: AppColors.textSecondary, size: 24),
            const SizedBox(height: 6),
            Text(
              'New Tile',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySlotPlaceholder extends StatelessWidget {
  const _EmptySlotPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.01),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 1,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.add_rounded,
          color: Colors.white.withValues(alpha: 0.03),
          size: 20,
        ),
      ),
    );
  }
}
