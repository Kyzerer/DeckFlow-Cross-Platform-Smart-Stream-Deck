import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';

enum AppButtonStyle { primary, secondary, ghost, danger }

/// Premium button with press animation and haptic feedback.
class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final AppButtonStyle style;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  const AppButton({
    super.key,
    required this.label,
    this.onTap,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.96,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (widget.onTap == null || widget.isLoading) return;
    HapticFeedback.lightImpact();
    await _controller.forward();
    await _controller.reverse();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final (bgColor, textColor, borderColor) = switch (widget.style) {
      AppButtonStyle.primary => (
        AppColors.glassTintElevated,
        AppColors.textPrimary,
        AppColors.glassBorderFocus,
      ),
      AppButtonStyle.secondary => (
        AppColors.glassTint,
        AppColors.textPrimary,
        AppColors.glassBorder,
      ),
      AppButtonStyle.ghost => (
        Colors.transparent,
        AppColors.textSecondary,
        Colors.transparent,
      ),
      AppButtonStyle.danger => (
        AppColors.errorSubtle,
        AppColors.error,
        AppColors.error,
      ),
    };

    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
          decoration: BoxDecoration(
            gradient: widget.style == AppButtonStyle.primary
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.glassTintElevated,
                      AppColors.accentSubtle,
                    ],
                  )
                : null,
            color: widget.style == AppButtonStyle.primary ? null : bgColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: widget.style == AppButtonStyle.primary
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: widget.fullWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            children: [
              if (widget.isLoading) ...[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: textColor,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingS),
              ] else if (widget.icon != null) ...[
                Icon(widget.icon, color: textColor, size: 18),
                const SizedBox(width: AppTheme.spacingS),
              ],
              Text(
                widget.isLoading ? 'Loading...' : widget.label,
                style: AppTextStyles.button.copyWith(
                  color: textColor,
                  fontWeight: widget.style == AppButtonStyle.primary
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
