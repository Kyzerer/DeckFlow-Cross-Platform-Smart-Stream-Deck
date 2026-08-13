import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/websocket_service.dart';
import '../providers/connection_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class MonitoringScreen extends ConsumerStatefulWidget {
  const MonitoringScreen({super.key});

  @override
  ConsumerState<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends ConsumerState<MonitoringScreen> {
  final WebSocketService _localWsService = WebSocketService();
  StreamSubscription? _statsSubscription;

  double _cpuUsage = 0.42;
  double _ramUsage = 0.38;
  int _temp = 68;
  int _fps = 144;
  bool _useLiveStats = false;
  late final Timer _simTimer;

  final List<double> _tempHistory = List.filled(5, 0.5, growable: true);

  @override
  void initState() {
    super.initState();

    // Fallback simulation timer if offline
    final random = math.Random();
    _simTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted && !_useLiveStats) {
        setState(() {
          _cpuUsage = 0.35 + random.nextDouble() * 0.20;
          _ramUsage = 0.36 + random.nextDouble() * 0.04;
          _temp = 60 + random.nextInt(12);

          _tempHistory.removeAt(0);
          _tempHistory.add(_temp / 100.0);
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConnectionAndSubscribe();
    });
  }

  void _checkConnectionAndSubscribe() {
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      _subscribeToGlobalService();
    } else {
      _connectAndListenLocal();
    }
  }

  void _subscribeToGlobalService() {
    _statsSubscription?.cancel();
    final globalWs = ref.read(webSocketServiceProvider);
    _statsSubscription = globalWs.systemStatsStream.listen((stats) {
      if (mounted) {
        setState(() {
          _useLiveStats = true;
          _cpuUsage = stats['cpu'] as double;
          _ramUsage = stats['ram'] as double;
          _temp = stats['temp'] as int;
          _fps = stats['fps'] as int;

          _tempHistory.removeAt(0);
          _tempHistory.add(_temp / 100.0);
        });
      }
    });
  }

  Future<void> _connectAndListenLocal() async {
    try {
      await _localWsService.connect('127.0.0.1'); // Attempt local loopback first
      _statsSubscription?.cancel();
      _statsSubscription = _localWsService.systemStatsStream.listen((stats) {
        if (mounted) {
          setState(() {
            _useLiveStats = true;
            _cpuUsage = stats['cpu'] as double;
            _ramUsage = stats['ram'] as double;
            _temp = stats['temp'] as int;
            _fps = stats['fps'] as int;

            _tempHistory.removeAt(0);
            _tempHistory.add(_temp / 100.0);
          });
        }
      });
    } catch (_) {
      // Local fail, fallback to simulation
    }
  }

  @override
  void dispose() {
    _simTimer.cancel();
    _statsSubscription?.cancel();
    _localWsService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(connectionProvider, (prev, next) {
      if (next.isConnected) {
        _subscribeToGlobalService();
      } else {
        _statsSubscription?.cancel();
        if (mounted) {
          setState(() {
            _useLiveStats = false;
          });
        }
        _connectAndListenLocal();
      }
    });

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
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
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
                                    ).then().scale(
                                      begin: const Offset(1.3, 1.3),
                                      end: const Offset(0.7, 0.7),
                                      duration: 800.ms,
                                    ),
                                const SizedBox(width: 6),
                                Text(
                                  _useLiveStats ? 'LIVE' : 'SIMULATED',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.accent,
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
                    // Header
                    Text(
                      'System Monitoring',
                      style: AppTextStyles.displayMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 4),
                    Text(
                      'Real-time performance telemetry',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w300,
                      ),
                    ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
                    const SizedBox(height: 24),

                    // Grid of CPU & Temp
                    Row(
                      children: [
                        // CPU Card
                        Expanded(
                          child: GlassCard(
                            padding: const EdgeInsets.all(18),
                            borderRadius: 24,
                            child: SizedBox(
                              height: 140,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Icon(Icons.memory_rounded, color: AppColors.accent, size: 28),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.accent.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                                        ),
                                        child: Text(
                                          '4.2 GHz',
                                          style: AppTextStyles.caption.copyWith(color: AppColors.accent, fontSize: 8),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '${(_cpuUsage * 100).toInt()}',
                                            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -1.0),
                                          ),
                                          const SizedBox(width: 2),
                                          const Text('%', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'CPU LOAD',
                                        style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 9, letterSpacing: 1.0, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        // Temp Card
                        Expanded(
                          child: GlassCard(
                            padding: const EdgeInsets.all(18),
                            borderRadius: 24,
                            child: SizedBox(
                              height: 140,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Icon(Icons.thermostat_rounded, color: Colors.orange, size: 28),
                                      Row(
                                        children: [
                                          Container(width: 3, height: 10, decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(2))),
                                          const SizedBox(width: 2),
                                          Container(width: 3, height: 10, decoration: BoxDecoration(color: Colors.orange.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
                                          const SizedBox(width: 2),
                                          Container(width: 3, height: 10, decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(2))),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '$_temp',
                                            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -1.0),
                                          ),
                                          const SizedBox(width: 2),
                                          const Text('°C', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'CPU TEMP',
                                        style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 9, letterSpacing: 1.0, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 150.ms, duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 14),

                    // RAM Usage Card
                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      borderRadius: 24,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.storage_rounded, color: Colors.purpleAccent, size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Memory Usage', style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                                      Text('${(_ramUsage * 32).toStringAsFixed(1)} GB / 32 GB', style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary)),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                '${(_ramUsage * 100).toInt()}%',
                                style: AppTextStyles.headlineMedium.copyWith(color: Colors.purpleAccent, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Container(
                            height: 6,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: _ramUsage,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Colors.purple, Colors.purpleAccent],
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.purpleAccent.withOpacity(0.4),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('LOW LOAD', style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 8, letterSpacing: 1.0)),
                              Text('STABLE', style: AppTextStyles.caption.copyWith(color: Colors.purpleAccent.withOpacity(0.8), fontSize: 8, letterSpacing: 1.0)),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms, duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 14),

                    // Connection Card
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      borderRadius: 24,
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.accent.withValues(alpha: 0.1),
                                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                                ),
                                child: const Center(
                                  child: Icon(Icons.wifi_rounded, color: AppColors.accent, size: 20),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Desktop Connection', style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                                Text('Latency: ${_useLiveStats ? 4 : 14}ms • FPS: $_fps', style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary)),
                              ],
                            ),
                          ),
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.08)),
                            ),
                            child: IconButton(
                              onPressed: () {},
                              icon: const Icon(Icons.settings_rounded, color: Colors.white60, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 250.ms, duration: 350.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 24),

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
                      onPressed: () {},
                      icon: const Icon(
                        Icons.analytics_rounded,
                        color: AppColors.accent,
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
          ],
        ),
      ),
    );
  }

  Widget _buildActiveService({required String name, required String status, required String logoUrl}) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.network(
                    logoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[900]),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(status, style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 11)),
                ],
              ),
            ],
          ),
          const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 20),
        ],
      ),
    );
  }
}
