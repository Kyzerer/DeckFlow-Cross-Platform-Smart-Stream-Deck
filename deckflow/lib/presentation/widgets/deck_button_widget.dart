import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/deck_button.dart';
import '../providers/settings_provider.dart';

class DeckButtonWidget extends ConsumerStatefulWidget {
  final DeckButton button;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool disabled;

  const DeckButtonWidget({
    super.key,
    required this.button,
    required this.onTap,
    this.onLongPress,
    this.disabled = false,
  });

  @override
  ConsumerState<DeckButtonWidget> createState() => _DeckButtonWidgetState();
}

class _DeckButtonWidgetState extends ConsumerState<DeckButtonWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.90,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (ref.read(appSettingsProvider).hapticFeedback) {
      HapticFeedback.vibrate();
    }
    await _controller.forward();
    await _controller.reverse();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.button.color;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final double iconSize = isLandscape ? 38.0 : 28.0;

    return Opacity(
      opacity: widget.disabled ? 0.4 : 1.0,
      child: GestureDetector(
        onTap: widget.disabled ? null : _handleTap,
        onLongPress: widget.disabled ? null : widget.onLongPress,
        onTapDown: widget.disabled ? null : (_) => setState(() => _isPressed = true),
        onTapUp: widget.disabled ? null : (_) => setState(() => _isPressed = false),
        onTapCancel: widget.disabled ? null : () => setState(() => _isPressed = false),
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _isPressed
                    ? [color.withValues(alpha: 0.12), const Color(0xFF08080A)]
                    : [const Color(0xFF131317), const Color(0xFF08080A)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isPressed
                    ? color.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.08),
                width: 1.2,
              ),
              boxShadow: _isPressed
                  ? []
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 16,
                        spreadRadius: 0,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: isLandscape ? 40 : 30,
                  height: 3,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                // Icon.
                () {
                  final iconWidget = widget.button.iconBase64 != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(widget.button.iconBase64!),
                            width: iconSize,
                            height: iconSize,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Icon(
                          widget.button.icon,
                          color: Colors.white,
                          size: iconSize,
                        );

                  final anim = widget.button.animationType;
                  if (anim == 'spin') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).rotate(duration: 4.seconds);
                  } else if (anim == 'pulse') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).scale(
                          begin: const Offset(0.85, 0.85),
                          end: const Offset(1.15, 1.15),
                          duration: 800.ms,
                        ).then().scale(
                          begin: const Offset(1.15, 1.15),
                          end: const Offset(0.85, 0.85),
                          duration: 800.ms,
                        );
                  } else if (anim == 'shimmer') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).shimmer(
                          duration: 1500.ms,
                          color: widget.button.color.withValues(alpha: 0.5),
                        );
                  } else if (anim == 'bounce') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).slideY(
                          begin: 0.0,
                          end: -0.2,
                          duration: 600.ms,
                          curve: Curves.easeInOut,
                        ).then().slideY(
                          begin: -0.2,
                          end: 0.0,
                          duration: 600.ms,
                          curve: Curves.easeInOut,
                        );
                  } else if (anim == 'shake') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).shake(duration: 800.ms, hz: 4);
                  } else if (anim == 'fade') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).fade(begin: 0.3, end: 1.0, duration: 1000.ms).then().fade(begin: 1.0, end: 0.3, duration: 1000.ms);
                  } else if (anim == 'flip') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).flip(duration: 2.seconds, direction: Axis.horizontal);
                  } else if (anim == 'slide') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).slideX(begin: -0.15, end: 0.15, duration: 1200.ms, curve: Curves.easeInOut).then().slideX(begin: 0.15, end: -0.15, duration: 1200.ms, curve: Curves.easeInOut);
                  } else if (anim == 'heartbeat') {
                    return iconWidget.animate(onPlay: (c) => c.repeat()).scale(begin: const Offset(1.0, 1.0), end: const Offset(1.2, 1.2), duration: 200.ms).then().scale(begin: const Offset(1.2, 1.2), end: const Offset(1.0, 1.0), duration: 200.ms).then().scale(begin: const Offset(1.0, 1.0), end: const Offset(1.2, 1.2), duration: 200.ms).then().scale(begin: const Offset(1.2, 1.2), end: const Offset(1.0, 1.0), duration: 600.ms);
                  }
                  return iconWidget;
                }(),

                const SizedBox(height: 8),

                // Label.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    widget.button.label,
                    style: AppTextStyles.deckButtonLabel.copyWith(
                      color: Colors.white70,
                      fontSize: isLandscape ? 12 : 10,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
