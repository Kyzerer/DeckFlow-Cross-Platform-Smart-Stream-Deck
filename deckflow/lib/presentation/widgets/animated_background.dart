import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with TickerProviderStateMixin {
  late final List<_Orb> _orbs;

  @override
  void initState() {
    super.initState();
    _orbs = List.generate(5, (index) => _Orb(vsync: this, index: index));
  }

  @override
  void dispose() {
    for (final orb in _orbs) {
      orb.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF020202), Color(0xFF060709), Color(0xFF101114)],
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.04),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                    ],
                  ),
                ),
              ),
            ),
            ..._orbs.map((orb) => _OrbWidget(orb: orb, constraints: constraints)),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.03),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
            widget.child,
          ],
        );
      },
    );
  }
}

class _Orb {
  _Orb({required TickerProvider vsync, required int index}) {
    final rng = math.Random(index * 41 + 9);
    color = _palette[index % _palette.length];
    size = 180 + rng.nextDouble() * 220;
    startX = rng.nextDouble();
    startY = rng.nextDouble();
    _dx = (rng.nextDouble() - 0.5) * 0.12;
    _dy = (rng.nextDouble() - 0.5) * 0.12;
    _controller = AnimationController(
      vsync: vsync,
      duration: Duration(seconds: 10 + index * 2),
    )..repeat(reverse: true);
    animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  static const _palette = [
    AppColors.orbPurple,
    AppColors.orbBlue,
    AppColors.orbWhite,
    AppColors.accentSecondarySubtle,
    AppColors.accentSubtle,
  ];

  late final Color color;
  late final double size;
  late final double startX;
  late final double startY;
  late final double _dx;
  late final double _dy;
  late final AnimationController _controller;
  late final Animation<double> animation;

  double get x => startX + _dx * animation.value;
  double get y => startY + _dy * animation.value;

  void dispose() => _controller.dispose();
}

class _OrbWidget extends StatelessWidget {
  const _OrbWidget({required this.orb, required this.constraints});

  final _Orb orb;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: orb.animation,
      builder: (context, child) {
        return Positioned(
          left: orb.x * constraints.maxWidth - orb.size / 2,
          top: orb.y * constraints.maxHeight - orb.size / 2,
          child: Opacity(
            opacity: 0.45 + 0.25 * math.sin(orb.animation.value * math.pi),
            child: Container(
              width: orb.size,
              height: orb.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [orb.color, orb.color.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
