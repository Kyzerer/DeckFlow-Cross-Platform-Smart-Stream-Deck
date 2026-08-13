import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/connection_state.dart' as model;
import '../providers/connection_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  final _ipController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  void _onConnectTapped() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(connectionProvider.notifier).connect(_ipController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final connState = ref.watch(connectionProvider);

    ref.listen(connectionProvider, (_, next) {
      if (next.isConnected) {
        context.go(AppRoutes.deck);
      }
    });

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL, vertical: AppTheme.spacingM),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Brand Icon
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.white.withValues(alpha: 0.05),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.sensors_rounded,
                          color: AppColors.accent,
                          size: 32,
                        ),
                      ),
                    ).animate().fadeIn(duration: 350.ms).scale(),
                    const SizedBox(height: 24),
                    
                    // Welcome Title
                    Text(
                      'Welcome back',
                      style: AppTextStyles.displayMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
                    const SizedBox(height: 8),
                    
                    // Subtitle
                    Text(
                      'Connect your mobile device to your desktop agent.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w300,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 180.ms, duration: 350.ms),
                    const SizedBox(height: 36),

                    // Main Glass Card Form
                    GlassCard(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      borderRadius: 24,
                      tintColor: Colors.white.withValues(alpha: 0.04),
                      borderColor: Colors.white.withValues(alpha: 0.08),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DESKTOP AGENT IP',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textTertiary,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Deep-input style textfield
                            TextFormField(
                              controller: _ipController,
                              keyboardType: TextInputType.number,
                              style: AppTextStyles.bodyLarge.copyWith(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: '192.168.1.100',
                                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                                filled: true,
                                fillColor: Colors.black.withValues(alpha: 0.4),
                                prefixIcon: const Icon(
                                  Icons.router_rounded,
                                  color: AppColors.textTertiary,
                                  size: 20,
                                ),
                                border: inputBorder,
                                enabledBorder: inputBorder,
                                focusedBorder: inputBorder.copyWith(
                                  borderSide: const BorderSide(
                                    color: AppColors.accent,
                                    width: 1.2,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter an IP address';
                                }
                                if (!RegExp(
                                  r'^(\d{1,3}\.){3}\d{1,3}$',
                                ).hasMatch(value.trim())) {
                                  return 'Enter a valid IP address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                'To find your IP: Open Command Prompt (cmd) on your PC, type "ipconfig" and press Enter. Look for the "IPv4 Address" (e.g. 192.168.1.100).',
                                style: AppTextStyles.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  fontSize: 10.5,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            
                            // Connection Status Indicator Row
                            _ConnectionStatus(connState: connState),
                            const SizedBox(height: 24),
                            
                            // Premium Gradient Connection Button
                            GestureDetector(
                              onTap: connState.isConnecting || connState.isConnected
                                  ? null
                                  : _onConnectTapped,
                              child: Container(
                                width: double.infinity,
                                height: 50,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF4B8EFF),
                                      Color(0xFF002E69),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF002E69).withValues(alpha: 0.4),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: connState.isConnecting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          connState.isConnected ? 'Connected' : 'Connect Device',
                                          style: AppTextStyles.button.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            
                            if (connState.isConnected) ...[
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => ref.read(connectionProvider.notifier).disconnect(),
                                child: Container(
                                  width: double.infinity,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: AppColors.error.withValues(alpha: 0.15),
                                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Disconnect',
                                      style: AppTextStyles.button.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 260.ms, duration: 420.ms).slideY(begin: 0.15, end: 0),
                    const SizedBox(height: 24),
                    
                    // Connection hints/requirements rows
                    Row(
                      children: const [
                        Expanded(
                          child: _HintTile(
                            icon: Icons.phone_android_rounded,
                            title: 'Emulator target',
                            subtitle: 'Use 10.0.2.2',
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _HintTile(
                            icon: Icons.wifi_rounded,
                            title: 'Local network',
                            subtitle: 'Use desktop IP',
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 340.ms, duration: 420.ms),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HintTile extends StatelessWidget {
  const _HintTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      borderRadius: 16,
      tintColor: Colors.white.withValues(alpha: 0.02),
      borderColor: Colors.white.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accent, size: 18),
          const SizedBox(height: 10),
          Text(
            title,
            style: AppTextStyles.labelMedium.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }
}

class _ConnectionStatus extends StatelessWidget {
  const _ConnectionStatus({required this.connState});

  final model.DeviceConnectionState connState;

  @override
  Widget build(BuildContext context) {
    final (color, text, showSpinner) = switch (connState.status) {
      model.ConnectionStatus.disconnected => (
        AppColors.textTertiary,
        'Waiting to connect',
        false,
      ),
      model.ConnectionStatus.connecting => (
        AppColors.accent,
        'Opening secure local connection',
        true,
      ),
      model.ConnectionStatus.connected => (
        AppColors.success,
        'Connected to ${connState.deviceIp}',
        false,
      ),
      model.ConnectionStatus.error => (
        AppColors.error,
        connState.errorMessage ?? 'Connection failed',
        false,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          if (showSpinner)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.8, color: color),
            )
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.labelMedium.copyWith(color: color.withValues(alpha: 0.9), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
