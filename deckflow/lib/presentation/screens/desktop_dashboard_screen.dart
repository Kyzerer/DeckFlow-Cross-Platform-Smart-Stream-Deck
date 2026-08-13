import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:path/path.dart' as p;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../widgets/glass_card.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/websocket_service.dart';
import '../../data/models/deck_button.dart';
import '../providers/buttons_provider.dart';
import '../providers/connection_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_router.dart';

class DesktopDashboardScreen extends ConsumerStatefulWidget {
  const DesktopDashboardScreen({super.key});

  @override
  ConsumerState<DesktopDashboardScreen> createState() => _DesktopDashboardScreenState();
}

class _DesktopDashboardScreenState extends ConsumerState<DesktopDashboardScreen>
    with TickerProviderStateMixin {
  bool _isEditingLayout = false;
  late AnimationController _ringRotationController;
  
  // Navigation state
  int _selectedNavIndex = 0;
  
  // Performance and connection values
  double _cpuUsage = 0.32;
  double _ramUsage = 0.54;
  int _cpuTemp = 42;
  int _fps = 144;
  late final Timer _performanceTimer;
  bool _useLiveStats = false;
  String _laptopIp = 'N/A';
  String _laptopBattery = 'N/A';

  final List<double> _cpuHistory = List.filled(20, 0.0, growable: true);
  final List<double> _ramHistory = List.filled(20, 0.0, growable: true);
  final List<double> _tempHistory = List.filled(20, 0.0, growable: true);
  final List<double> _fpsHistory = List.filled(20, 0.0, growable: true);

  Process? _backendProcess;
  WebSocketService get _wsService => ref.read(webSocketServiceProvider);
  StreamSubscription? _statsSubscription;
  StreamSubscription? _buttonsSubscription;
  List<Map<String, dynamic>> _currentButtons = [];

  // Button editor states
  String? _selectedEditingButtonId;
  final _editorLabelController = TextEditingController();
  final _editorPayloadController = TextEditingController();
  IconData _editorSelectedIcon = Icons.apps_rounded;
  Color _editorSelectedColor = const Color(0xFF6C5CE7);
  String _editorSelectedActionType = 'media_play_pause';
  String? _editorSelectedIconBase64;
  String _editorSelectedAnimationType = 'none';

  // Logs list
  final List<Map<String, dynamic>> _logs = [
    {
      'time': '[14:22:01]',
      'text': 'System loaded. Spawning daemon backend...',
      'boldText': '',
      'isWarning': false,
    }
  ];

  @override
  void initState() {
    super.initState();
    _ringRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // Periodically fluctuate CPU and RAM as fallback if connection not live
    final random = math.Random();
    _performanceTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted && !_useLiveStats) {
        setState(() {
          _cpuUsage = 0.25 + random.nextDouble() * 0.15;
          _ramUsage = 0.53 + random.nextDouble() * 0.03;
          _cpuTemp = 40 + random.nextInt(5);
          _fps = 140 + random.nextInt(8);

          _cpuHistory.removeAt(0);
          _cpuHistory.add(_cpuUsage);

          _ramHistory.removeAt(0);
          _ramHistory.add(_ramUsage);

          _tempHistory.removeAt(0);
          _tempHistory.add(_cpuTemp.toDouble() / 100.0);

          _fpsHistory.removeAt(0);
          _fpsHistory.add(_fps.toDouble() / 240.0);
        });
      }
    });

    _startBackendAndConnect();
  }

  String _getAgentWorkingDirectory() {
    // 1. Try to find the directory starting from the executable's directory
    try {
      final exePath = Platform.resolvedExecutable;
      if (exePath.isNotEmpty) {
        var dir = Directory(exePath).parent;
        // Traverse up to 6 levels to find 'deckflow_agent' directory containing 'main.py'
        for (int i = 0; i < 6; i++) {
          final candidate = Directory(p.join(dir.path, 'deckflow_agent'));
          if (candidate.existsSync() && File(p.join(candidate.path, 'main.py')).existsSync()) {
            return candidate.path;
          }
          final parent = dir.parent;
          if (parent.path == dir.path) break; // Reached root
          dir = parent;
        }
      }
    } catch (_) {}

    // 2. Try to find starting from Directory.current
    try {
      var dir = Directory.current;
      for (int i = 0; i < 6; i++) {
        final candidate = Directory(p.join(dir.path, 'deckflow_agent'));
        if (candidate.existsSync() && File(p.join(candidate.path, 'main.py')).existsSync()) {
          return candidate.path;
        }
        final parent = dir.parent;
        if (parent.path == dir.path) break; // Reached root
        dir = parent;
      }
    } catch (_) {}

    // 3. Fallback to hardcoded default if not found
    return 'd:\\streamdeckv3\\deckflow_agent';
  }

  Future<void> _startBackendAndConnect() async {
    try {
      _addConsoleLog('Booting headless Python server backend...');
      
      // Check if standalone compiled executable exists next to the Flutter app
      String? standaloneExePath;
      String? standaloneWorkingDir;
      try {
        final exePath = Platform.resolvedExecutable;
        if (exePath.isNotEmpty) {
          final exeDir = Directory(exePath).parent.path;
          final candidateExe = File(p.join(exeDir, 'deckflow_backend', 'deckflow_backend.exe'));
          if (candidateExe.existsSync()) {
            standaloneExePath = candidateExe.path;
            standaloneWorkingDir = p.join(exeDir, 'deckflow_backend');
          }
        }
      } catch (_) {}

      if (standaloneExePath != null && standaloneWorkingDir != null) {
        _addConsoleLog('Found standalone backend executable: $standaloneExePath');
        _backendProcess = await Process.start(
          standaloneExePath,
          ['--headless'],
          workingDirectory: standaloneWorkingDir,
        );
      } else {
        // Fallback to Python script development mode
        final workingDir = _getAgentWorkingDirectory();
        _addConsoleLog('Using agent python script working directory: $workingDir');
        _backendProcess = await Process.start(
          'python',
          ['main.py', '--headless'],
          workingDirectory: workingDir,
        );
      }

      _backendProcess!.stdout.transform(utf8.decoder).listen((data) {
        final cleanData = data.trim();
        if (cleanData.isNotEmpty) {
          _addConsoleLog(cleanData);
        }
      });

      _backendProcess!.stderr.transform(utf8.decoder).listen((data) {
        final cleanData = data.trim();
        if (cleanData.isNotEmpty) {
          _addConsoleLog('ERROR: $cleanData', isWarning: true);
        }
      });
    } catch (e) {
      _addConsoleLog('Python backend launch failed: $e. Make sure Python is in PATH.', isWarning: true);
    }

    _connectLocalWebSocket();
  }

  Future<void> _connectLocalWebSocket() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    try {
      _addConsoleLog('Connecting to local WebSocket agent server...');
      await ref.read(connectionProvider.notifier).connect('127.0.0.1');
      _addConsoleLog('WebSocket connected successfully on ws://127.0.0.1:8765');

      _statsSubscription = _wsService.systemStatsStream.listen((stats) {
        if (mounted) {
          setState(() {
            _useLiveStats = true;
            _cpuUsage = stats['cpu'] as double;
            _ramUsage = stats['ram'] as double;
            _cpuTemp = stats['temp'] as int;
            _fps = stats['fps'] as int;
            _laptopIp = stats['laptop_ip'] as String? ?? 'N/A';
            _laptopBattery = stats['laptop_battery'] as String? ?? 'N/A';

            _cpuHistory.removeAt(0);
            _cpuHistory.add(_cpuUsage);

            _ramHistory.removeAt(0);
            _ramHistory.add(_ramUsage);

            _tempHistory.removeAt(0);
            _tempHistory.add(_cpuTemp.toDouble() / 100.0);

            _fpsHistory.removeAt(0);
            _fpsHistory.add(_fps.toDouble() / 240.0);
          });
        }
      });

      _buttonsSubscription = _wsService.buttonConfigStream.listen((buttonsList) {
        if (mounted) {
          setState(() {
            _currentButtons = buttonsList.map((item) => Map<String, dynamic>.from(item)).toList();
          });
          _addConsoleLog('Received updated button configuration (${buttonsList.length} layouts).');
        }
      });
    } catch (e) {
      _addConsoleLog('WebSocket connection failed: $e. Retrying in 3 seconds...', isWarning: true);
      Future.delayed(const Duration(seconds: 3), _connectLocalWebSocket);
    }
  }

  void _addConsoleLog(String message, {bool isWarning = false}) {
    if (!mounted) return;
    final now = DateTime.now();
    final timeStr = '[${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}]';
    setState(() {
      _logs.insert(0, {
        'time': timeStr,
        'text': message,
        'boldText': '',
        'isWarning': isWarning,
      });
      if (_logs.length > 50) {
        _logs.removeLast();
      }
    });
  }

  @override
  void dispose() {
    _editorLabelController.dispose();
    _editorPayloadController.dispose();
    _ringRotationController.dispose();
    _performanceTimer.cancel();
    _statsSubscription?.cancel();
    _buttonsSubscription?.cancel();
    _backendProcess?.kill();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Row(
        children: [
          // Sidebar Panel
          _buildSidebar(context),

          // Main Content View
          Expanded(
            child: Stack(
              children: [
                // Deep Ambient Glows
                Positioned(
                  top: -200,
                  left: -200,
                  child: Container(
                    width: 500,
                    height: 500,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.1),
                          blurRadius: 140,
                          spreadRadius: 80,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: -150,
                  right: -150,
                  child: Container(
                    width: 400,
                    height: 400,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue[900]!.withValues(alpha: 0.08),
                          blurRadius: 140,
                          spreadRadius: 80,
                        ),
                      ],
                    ),
                  ),
                ),

                // Content Layout
                Column(
                  children: [
                    // Top Header Bar
                    _buildHeader(),

                    // Page Body (Preserves state of tabs)
                    Expanded(
                      child: IndexedStack(
                        index: _selectedNavIndex,
                        children: [
                          _buildDashboardContent(),
                          _buildButtonLayoutsContent(),
                          _buildSystemMonitorContent(),
                          _buildPlaceholderContent('Integrations'),
                          _buildSettingsContent(),
                        ],
                      ),
                    ),
                  ],
                ),

                // Floating Action Button
                Positioned(
                  bottom: 30,
                  right: 30,
                  child: _buildFAB(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top cards row (Connection status + performance metrics)
            _buildStatusRow(),
            const SizedBox(height: 32),

            // Control Surface Header
            _buildControlSurfaceHeader(),
            const SizedBox(height: 20),

            // Bento grid of buttons
            _buildBentoGrid(),
            const SizedBox(height: 32),

            // Command History console
            _buildConsoleLogs(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderContent(String title) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.construction_rounded, size: 48, color: Colors.white30),
          const SizedBox(height: 16),
          Text(
            title,
            style: AppTextStyles.headlineMedium.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            'This view is currently under construction.',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white30),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsContent() {
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.value;

    final name = profile?.displayName ?? user?.displayName ?? 'DeckFlow User';
    final email = user?.email ?? 'No active session';
    final initial = name.substring(0, 1).toUpperCase();
    final settings = ref.watch(appSettingsProvider);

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

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: AppTextStyles.displayMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Manage your cloud profile and application preferences.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 32),

            // User Profile Section
            Text(
              'CLOUD PROFILE',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white30,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(24),
              borderRadius: 24,
              tintColor: Colors.white.withValues(alpha: 0.02),
              borderColor: Colors.white.withValues(alpha: 0.08),
              child: Row(
                children: [
                  // Glowing avatar
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: AppColors.accentSubtle,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.25),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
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
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: AppTextStyles.headlineMedium.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Synced to Cloud',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Profile Settings List
            Text(
              'PREFERENCES',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white30,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 16),
            _buildSettingTile(
              icon: Icons.sync_rounded,
              title: 'Auto-Sync Configuration',
              subtitle: 'Automatically synchronize profile button changes to the cloud',
              trailing: Switch(
                value: settings.autoSync,
                onChanged: (val) {
                  ref.read(appSettingsProvider.notifier).updateSetting('autoSync', val);
                },
                activeThumbColor: AppColors.accent,
              ),
              onTap: () {
                ref.read(appSettingsProvider.notifier).updateSetting('autoSync', !settings.autoSync);
              },
            ),
            const SizedBox(height: 12),
            _buildSettingTile(
              icon: Icons.notifications_rounded,
              title: 'Show System Notifications',
              subtitle: 'Alert when layout syncs or agent connection status changes',
              trailing: Switch(
                value: settings.pushNotifications,
                onChanged: (val) {
                  ref.read(appSettingsProvider.notifier).updateSetting('pushNotifications', val);
                },
                activeThumbColor: AppColors.accent,
              ),
              onTap: () {
                ref.read(appSettingsProvider.notifier).updateSetting('pushNotifications', !settings.pushNotifications);
              },
            ),
            const SizedBox(height: 12),
            _buildSettingTile(
              icon: Icons.volume_up_rounded,
              title: 'Play Click Sounds',
              subtitle: 'Play audio feedback when deck buttons are pressed',
              trailing: Switch(
                value: settings.playClickSounds,
                onChanged: (val) {
                  ref.read(appSettingsProvider.notifier).updateSetting('playClickSounds', val);
                },
                activeThumbColor: AppColors.accent,
              ),
              onTap: () {
                ref.read(appSettingsProvider.notifier).updateSetting('playClickSounds', !settings.playClickSounds);
              },
            ),
            const SizedBox(height: 12),
            _buildSettingTile(
              icon: Icons.security_rounded,
              title: 'Reset Account Password',
              subtitle: 'Send password reset instructions to your registered email address',
              trailing: const Icon(Icons.send_rounded, color: AppColors.accent, size: 18),
              onTap: () {
                if (email != 'No active session') {
                  ref.read(authServiceProvider).sendPasswordResetEmail(email);
                  _addConsoleLog('Password reset email sent to $email');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password reset email sent!')),
                  );
                }
              },
            ),
            const SizedBox(height: 32),

            // Help & Support Section
            Text(
              'HELP & SUPPORT',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white30,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 16),
            _buildSettingTile(
              icon: Icons.menu_book_rounded,
              title: 'DeckFlow User Guide',
              subtitle: 'Read setup guides, hardware recommendations, and troubleshooting tips',
              trailing: const Icon(Icons.open_in_new_rounded, color: Colors.white30, size: 16),
              onTap: () {
                _addConsoleLog('Opening DeckFlow User Guide...');
              },
            ),
            const SizedBox(height: 12),
            _buildSettingTile(
              icon: Icons.email_rounded,
              title: 'Contact Engineering Support',
              subtitle: 'Submit bug reports or feature requests directly to developers',
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white30),
              onTap: () {
                _addConsoleLog('Support email: support@deckflow.com');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Support details logged in console!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      tintColor: Colors.white.withValues(alpha: 0.01),
      borderColor: Colors.white.withValues(alpha: 0.05),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(icon, color: AppColors.accent, size: 22),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white30,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButtonLayoutsContent() {
    final activeProfile = ref.watch(activeProfileProvider);
    final buttonsAsync = ref.watch(buttonsProvider);
    final buttons = buttonsAsync.value ?? [];

    DeckButton? selectedButton;
    if (_selectedEditingButtonId != null) {
      try {
        selectedButton = buttons.firstWhere((b) => b.id == _selectedEditingButtonId);
      } catch (_) {}
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Sidebar for Presets Selection
          Container(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LAYOUT PRESETS',
                  style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                ),
                const SizedBox(height: 16),
                ...ref.watch(profilesProvider).map((profileName) {
                  IconData profileIcon = Icons.dashboard_rounded;
                  String label = profileName;

                  if (profileName == 'default') {
                    label = 'Default Profile';
                    profileIcon = Icons.dashboard_rounded;
                  } else if (profileName == 'Streaming') {
                    label = 'Streaming Layout';
                    profileIcon = Icons.live_tv_rounded;
                  } else if (profileName == 'Gaming') {
                    label = 'Gaming Layout';
                    profileIcon = Icons.sports_esports_rounded;
                  } else if (profileName == 'Video Editing') {
                    label = 'Video Editing';
                    profileIcon = Icons.video_camera_back_rounded;
                  }

                  return _buildPresetItem(label, profileName, profileIcon, activeProfile);
                }).toList(),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _showCreateProfileDialog,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('New Custom Profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 32),

          // 2. Button Grid
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Customize Active Layout: $activeProfile',
                        style: AppTextStyles.headlineLarge.copyWith(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        final newId = 'btn_${DateTime.now().millisecondsSinceEpoch}';
                        final newButton = DeckButton(
                          id: newId,
                          label: 'NEW BUTTON',
                          icon: Icons.bolt_rounded,
                          color: const Color(0xFF6C5CE7),
                          action: const DeckAction(type: 'media_play_pause', payload: {}),
                        );
                        ref.read(buttonsProvider.notifier).addButton(newButton);
                        _selectButtonForEditing(newButton);
                      },
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add New Button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                        foregroundColor: AppColors.accent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: AppColors.accent.withValues(alpha: 0.25)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: buttons.isEmpty
                      ? const Center(
                          child: Text(
                            'No buttons configured for this layout.',
                            style: TextStyle(color: Colors.white30),
                          ),
                        )
                      : GridView.builder(
                          physics: const BouncingScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1,
                          ),
                          itemCount: buttons.length,
                          itemBuilder: (context, index) {
                            final btn = buttons[index];
                            final isSelected = btn.id == _selectedEditingButtonId;
                            return GestureDetector(
                              onTap: () => _selectButtonForEditing(btn),
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected ? AppColors.accent : Colors.white.withValues(alpha: 0.08),
                                      width: isSelected ? 2.0 : 1.0,
                                    ),
                                    boxShadow: isSelected
                                        ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.3), blurRadius: 12)]
                                        : null,
                                  ),
                                  child: GlassCard(
                                    padding: EdgeInsets.zero,
                                    borderRadius: 16,
                                    tintColor: isSelected
                                        ? AppColors.accent.withValues(alpha: 0.15)
                                        : Colors.white.withValues(alpha: 0.03),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: btn.color.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Center(
                                            child: () {
                                              final iconWidget = btn.iconBase64 != null
                                                  ? ClipRRect(
                                                      borderRadius: BorderRadius.circular(10),
                                                      child: Image.memory(
                                                        base64Decode(btn.iconBase64!),
                                                        width: 26,
                                                        height: 26,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  : Icon(btn.icon, color: btn.color, size: 26);

                                              final anim = btn.animationType;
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
                                                      color: btn.color.withValues(alpha: 0.5),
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
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          btn.label,
                                          style: AppTextStyles.caption.copyWith(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 32),

          // 3. Button Editor Panel
          Expanded(
            flex: 2,
            child: _buildEditorPanel(selectedButton),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetItem(String label, String value, IconData icon, String activeProfile) {
    final isActive = value == activeProfile;
    return GestureDetector(
      onTap: () {
        ref.read(buttonsProvider.notifier).switchProfile(value);
        setState(() {
          _selectedEditingButtonId = null;
        });
        _addConsoleLog('Switched layout preset to: $value');
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isActive ? const Border(left: BorderSide(color: AppColors.accent, width: 4)) : null,
          ),
          child: Row(
            children: [
              Icon(icon, color: isActive ? AppColors.accent : Colors.white54, size: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isActive ? Colors.white : Colors.white60,
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (value != 'default' && value != 'Streaming' && value != 'Gaming' && value != 'Video Editing') ...[
                IconButton(
                  onPressed: () {
                    _showRenameProfileDialog(value);
                  },
                  icon: const Icon(Icons.edit_rounded, size: 14, color: Colors.white38),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  hoverColor: Colors.white.withValues(alpha: 0.05),
                  tooltip: 'Rename Profile',
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () {
                    _showDeleteProfileDialog(value);
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 14, color: AppColors.error),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  hoverColor: AppColors.error.withValues(alpha: 0.05),
                  tooltip: 'Delete Profile',
                ),
              ],
            ],
          ),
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
                  _addConsoleLog('Renamed layout preset from "$oldName" to "$name"');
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
                _addConsoleLog('Deleted layout preset: $profileName');
                Navigator.pop(ctx);
              },
              child: const Text('Delete', style: TextStyle(color: AppColors.error)),
            ),
          ],
        );
      },
    );
  }

  void _showCreateProfileDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            side: const BorderSide(color: AppColors.glassBorder),
          ),
          title: const Text('Create New Custom Layout', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g. Photoshop Layout',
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
                if (name.isNotEmpty) {
                  ref.read(buttonsProvider.notifier).switchProfile(name);
                  setState(() {
                    _selectedEditingButtonId = null;
                  });
                  _addConsoleLog('Created and switched layout preset to: $name');
                }
                Navigator.pop(ctx);
              },
              child: const Text('Create', style: TextStyle(color: AppColors.accent)),
            ),
          ],
        );
      },
    );
  }

  void _selectButtonForEditing(DeckButton btn) {
    setState(() {
      _selectedEditingButtonId = btn.id;
      _editorLabelController.text = btn.label;
      _editorPayloadController.text = btn.action.type == 'open_app'
          ? (btn.action.payload['exe_path'] ?? '')
          : btn.action.type == 'text_macro'
              ? (btn.action.payload['text'] ?? '')
              : (btn.action.payload['keys'] ?? '');
      _editorSelectedIcon = btn.icon;
      _editorSelectedColor = btn.color;
      _editorSelectedActionType = btn.action.type;
      _editorSelectedIconBase64 = btn.iconBase64;
      _editorSelectedAnimationType = btn.animationType;
    });
  }

  Widget _buildEditorPanel(DeckButton? selectedButton) {
    if (selectedButton == null) {
      return GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: 24,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.touch_app_rounded, size: 48, color: Colors.white24),
              const SizedBox(height: 16),
              Text(
                'Customize Button',
                style: AppTextStyles.headlineMedium.copyWith(color: Colors.white54, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Click a button on the deck grid to edit its labels, actions, icons, and colors.',
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white24, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final actionTypes = [
      ('open_app', 'Open Executable (App)'),
      ('media_play_pause', 'Media Play/Pause'),
      ('media_next', 'Media Next Track'),
      ('media_previous', 'Media Previous Track'),
      ('volume_up', 'Volume Up'),
      ('volume_down', 'Volume Down'),
      ('volume_mute', 'Volume Mute'),
      ('screenshot', 'Screenshot'),
      ('lock_pc', 'Lock PC'),
      ('shortcut', 'Keyboard Shortcut'),
      ('text_macro', 'Shortkey (Text Macro)'),
      ('open_settings', 'Open Settings'),
    ];

    final colors = [
      const Color(0xFF6C5CE7),
      const Color(0xFF00CEC9),
      const Color(0xFF0984E3),
      const Color(0xFFE17055),
      const Color(0xFF00B894),
      const Color(0xFFFDCB6E),
      const Color(0xFFE84393),
      const Color(0xFFFF6B6B),
      const Color(0xFF636E72),
      const Color(0xFFFFFFFF),
    ];

    final availableIcons = [
      Icons.play_arrow_rounded,
      Icons.pause_rounded,
      Icons.skip_next_rounded,
      Icons.skip_previous_rounded,
      Icons.volume_up_rounded,
      Icons.volume_down_rounded,
      Icons.volume_off_rounded,
      Icons.screenshot_monitor_rounded,
      Icons.lock_rounded,
      Icons.monitor_heart_rounded,
      Icons.language_rounded,
      Icons.folder_rounded,
      Icons.settings_rounded,
      Icons.music_note_rounded,
      Icons.headphones_rounded,
      Icons.sports_esports_rounded,
      Icons.code_rounded,
      Icons.terminal_rounded,
      Icons.chat_rounded,
      Icons.video_call_rounded,
      Icons.mic_rounded,
      Icons.mic_off_rounded,
      Icons.camera_rounded,
      Icons.star_rounded,
      Icons.bolt_rounded,
      Icons.rocket_launch_rounded,
    ];

    return GlassCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 24,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Edit Button Config',
                  style: AppTextStyles.headlineMedium.copyWith(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () {
                    ref.read(buttonsProvider.notifier).deleteButton(selectedButton.id);
                    setState(() {
                      _selectedEditingButtonId = null;
                    });
                    _addConsoleLog('Deleted button: ${selectedButton.label}');
                  },
                  icon: const Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 20),
                  tooltip: 'Delete Button',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Live Preview of editing button
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _editorSelectedColor.withValues(alpha: 0.3)),
                  gradient: LinearGradient(
                    colors: [
                      _editorSelectedColor.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.02),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    () {
                      final iconWidget = _editorSelectedIconBase64 != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                base64Decode(_editorSelectedIconBase64!),
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(_editorSelectedIcon, color: _editorSelectedColor, size: 32);

                      if (_editorSelectedAnimationType == 'spin') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).rotate(duration: 4.seconds);
                      } else if (_editorSelectedAnimationType == 'pulse') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).scale(
                              begin: const Offset(0.85, 0.85),
                              end: const Offset(1.15, 1.15),
                              duration: 800.ms,
                            ).then().scale(
                              begin: const Offset(1.15, 1.15),
                              end: const Offset(0.85, 0.85),
                              duration: 800.ms,
                            );
                      } else if (_editorSelectedAnimationType == 'shimmer') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).shimmer(
                              duration: 1500.ms,
                              color: _editorSelectedColor.withValues(alpha: 0.5),
                            );
                      } else if (_editorSelectedAnimationType == 'bounce') {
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
                      } else if (_editorSelectedAnimationType == 'shake') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).shake(duration: 800.ms, hz: 4);
                      } else if (_editorSelectedAnimationType == 'fade') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).fade(begin: 0.3, end: 1.0, duration: 1000.ms).then().fade(begin: 1.0, end: 0.3, duration: 1000.ms);
                      } else if (_editorSelectedAnimationType == 'flip') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).flip(duration: 2.seconds, direction: Axis.horizontal);
                      } else if (_editorSelectedAnimationType == 'slide') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).slideX(begin: -0.15, end: 0.15, duration: 1200.ms, curve: Curves.easeInOut).then().slideX(begin: 0.15, end: -0.15, duration: 1200.ms, curve: Curves.easeInOut);
                      } else if (_editorSelectedAnimationType == 'heartbeat') {
                        return iconWidget.animate(onPlay: (c) => c.repeat()).scale(begin: const Offset(1.0, 1.0), end: const Offset(1.2, 1.2), duration: 200.ms).then().scale(begin: const Offset(1.2, 1.2), end: const Offset(1.0, 1.0), duration: 200.ms).then().scale(begin: const Offset(1.0, 1.0), end: const Offset(1.2, 1.2), duration: 200.ms).then().scale(begin: const Offset(1.2, 1.2), end: const Offset(1.0, 1.0), duration: 600.ms);
                      }
                      return iconWidget;
                    }(),
                    const SizedBox(height: 8),
                    Text(
                      _editorLabelController.text.isEmpty ? 'Label' : _editorLabelController.text,
                      style: AppTextStyles.caption.copyWith(color: Colors.white, fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Label Field
            Text('BUTTON LABEL', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _editorLabelController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'e.g. Discord',
                hintStyle: const TextStyle(color: Colors.white24),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),

            // Action Type Field
            Text('ACTION TYPE', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<String>(
                value: _editorSelectedActionType,
                isExpanded: true,
                dropdownColor: AppColors.surfaceElevated,
                underline: const SizedBox(),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                items: actionTypes.map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2))).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _editorSelectedActionType = val;
                      _editorPayloadController.clear();
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 20),

            // Animation Type Field
            Text('ANIMATION TYPE', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<String>(
                value: _editorSelectedAnimationType,
                isExpanded: true,
                dropdownColor: AppColors.surfaceElevated,
                underline: const SizedBox(),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: 'none', child: Text('None (No Animation)')),
                  DropdownMenuItem(value: 'spin', child: Text('Spin (Continuous Rotate)')),
                  DropdownMenuItem(value: 'pulse', child: Text('Pulse (Elastic Scaling)')),
                  DropdownMenuItem(value: 'shimmer', child: Text('Shimmer (Glow Sweep)')),
                  DropdownMenuItem(value: 'bounce', child: Text('Bounce (Up & Down)')),
                  DropdownMenuItem(value: 'shake', child: Text('Shake (Rapid Left-Right)')),
                  DropdownMenuItem(value: 'fade', child: Text('Fade (Breathing Opacity)')),
                  DropdownMenuItem(value: 'flip', child: Text('Flip (3D Horizontal)')),
                  DropdownMenuItem(value: 'slide', child: Text('Slide (Left-to-Right Loop)')),
                  DropdownMenuItem(value: 'heartbeat', child: Text('Heartbeat (Double Scale Pulse)')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _editorSelectedAnimationType = val;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 20),

            // Action Payload/Browse Executable
            if (_editorSelectedActionType == 'open_app') ...[
              Text('EXECUTABLE PATH (.EXE)', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _editorPayloadController,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'C:\\Program Files\\...',
                        hintStyle: const TextStyle(color: Colors.white24),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _browseExecutable,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    child: const Icon(Icons.folder_open_rounded, color: Colors.white, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ] else if (_editorSelectedActionType == 'shortcut') ...[
              Text('SHORTCUT KEYS', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: _editorPayloadController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'e.g. ctrl+shift+esc',
                  hintStyle: const TextStyle(color: Colors.white24),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
            ] else if (_editorSelectedActionType == 'text_macro') ...[
              Text('TEXT PHRASE / SHORTKEY', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: _editorPayloadController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'e.g. Hello, how can I help you today?',
                  hintStyle: const TextStyle(color: Colors.white24),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Colors Picker
            Text('COLOR ACCENT', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: colors.map((c) {
                final isSelected = c == _editorSelectedColor;
                return GestureDetector(
                  onTap: () => setState(() => _editorSelectedColor = c),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: isSelected ? Colors.white : Colors.transparent, width: 2),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Icon Picker
            if (_editorSelectedIconBase64 == null) ...[
              Text('ICON SELECT', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: availableIcons.length,
                  itemBuilder: (ctx, i) {
                    final icon = availableIcons[i];
                    final isSelected = icon == _editorSelectedIcon;
                    return GestureDetector(
                      onTap: () => setState(() => _editorSelectedIcon = icon),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? _editorSelectedColor.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.02),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSelected ? _editorSelectedColor : Colors.white.withValues(alpha: 0.05)),
                        ),
                        child: Icon(icon, color: isSelected ? _editorSelectedColor : Colors.white60, size: 18),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ] else ...[
              Text('CUSTOM ICON DETECTED', style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => setState(() => _editorSelectedIconBase64 = null),
                icon: const Icon(Icons.clear_rounded, color: AppColors.error, size: 14),
                label: const Text('Reset to Default Icon', style: TextStyle(color: AppColors.error, fontSize: 11)),
              ),
              const SizedBox(height: 20),
            ],

            // Save Button
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final pathOrKeys = _editorPayloadController.text.trim();
                      Map<String, dynamic> payload = {};
                      if (_editorSelectedActionType == 'open_app') {
                        payload = {'exe_path': pathOrKeys};
                      } else if (_editorSelectedActionType == 'shortcut') {
                        payload = {'keys': pathOrKeys};
                      } else if (_editorSelectedActionType == 'text_macro') {
                        payload = {'text': pathOrKeys};
                      }

                      final updatedBtn = DeckButton(
                        id: selectedButton.id,
                        label: _editorLabelController.text.trim(),
                        icon: _editorSelectedIcon,
                        color: _editorSelectedColor,
                        action: DeckAction(type: _editorSelectedActionType, payload: payload),
                        iconBase64: _editorSelectedIconBase64,
                        animationType: _editorSelectedAnimationType,
                      );

                      ref.read(buttonsProvider.notifier).updateButton(updatedBtn);
                      setState(() {
                        _selectedEditingButtonId = null;
                      });
                      _addConsoleLog('Updated button: ${updatedBtn.label}');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Save Configuration', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _browseExecutable() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['exe'],
        allowMultiple: false,
      );
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        setState(() {
          _editorPayloadController.text = path;
          if (_editorLabelController.text.trim().isEmpty || _editorLabelController.text.trim() == 'NEW BUTTON') {
            final filename = path.split('\\').last;
            _editorLabelController.text = filename.replaceAll('.exe', '').toUpperCase();
          }
        });

        _addConsoleLog('Extracting icon for executable: $path...');
        final response = await _wsService.sendAndReceiveCommand({
          'action': 'extract_icon',
          'payload': {'exe_path': path}
        });
        if (response != null && response['result'] != null && response['result'] is String) {
          final iconB64 = response['result'] as String;
          if (iconB64.isNotEmpty) {
            setState(() {
              _editorSelectedIconBase64 = iconB64;
            });
            _addConsoleLog('Icon extracted successfully.');
          } else {
            _addConsoleLog('No icon found, using default.', isWarning: true);
          }
        }
      }
    } catch (e) {
      _addConsoleLog('Error picking executable: $e', isWarning: true);
    }
  }

  Widget _buildSystemMonitorContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'System Monitor',
              style: AppTextStyles.displayMedium.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Real-time system telemetry and resource utilization',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white54,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 32),

            // Telemetry Grid
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column: CPU & Memory detailed graphs
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      // CPU Detailed Card
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        borderRadius: 24,
                        tintColor: Colors.white.withValues(alpha: 0.04),
                        borderColor: Colors.white.withValues(alpha: 0.08),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.memory_rounded, color: AppColors.accent, size: 24),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Processor (CPU)',
                                      style: AppTextStyles.headlineMedium.copyWith(fontSize: 18, color: Colors.white),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${(_cpuUsage * 100).toInt()}%',
                                  style: AppTextStyles.headlineMedium.copyWith(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 150,
                              child: CustomPaint(
                                painter: _SparklinePainter(_cpuHistory, AppColors.accent),
                                child: Container(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Trend: Last 40s', style: AppTextStyles.caption.copyWith(color: Colors.white30)),
                                Text('Usage: Live', style: AppTextStyles.caption.copyWith(color: AppColors.accent)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // RAM Detailed Card
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        borderRadius: 24,
                        tintColor: Colors.white.withValues(alpha: 0.04),
                        borderColor: Colors.white.withValues(alpha: 0.08),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.storage_rounded, color: Colors.purpleAccent, size: 24),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Physical Memory (RAM)',
                                      style: AppTextStyles.headlineMedium.copyWith(fontSize: 18, color: Colors.white),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${(_ramUsage * 100).toInt()}%',
                                  style: AppTextStyles.headlineMedium.copyWith(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purpleAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_ramUsage * 16).toStringAsFixed(1)} GB of 16.0 GB committed',
                              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white54),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 150,
                              child: CustomPaint(
                                painter: _SparklinePainter(_ramHistory, Colors.purpleAccent),
                                child: Container(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),

                // Right Column: Temp, FPS, and Active Services
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      // Temp & FPS Card Row
                      Row(
                        children: [
                          // Temp Card
                          Expanded(
                            child: GlassCard(
                              padding: const EdgeInsets.all(20),
                              borderRadius: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.thermostat_rounded, color: Colors.orange, size: 28),
                                  const SizedBox(height: 16),
                                  Text(
                                    '$_cpuTemp°C',
                                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'CPU TEMPERATURE',
                                    style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    height: 40,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.02),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                    child: CustomPaint(
                                      painter: _SparklinePainter(_tempHistory, Colors.orange),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // FPS Card
                          Expanded(
                            child: GlassCard(
                              padding: const EdgeInsets.all(20),
                              borderRadius: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.speed_rounded, color: Colors.tealAccent, size: 28),
                                  const SizedBox(height: 16),
                                  Text(
                                    '$_fps',
                                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'DISPLAY FPS',
                                    style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    height: 40,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.02),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                    child: CustomPaint(
                                      painter: _SparklinePainter(_fpsHistory, Colors.tealAccent),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Active Services
                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        borderRadius: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MONITORED PROCESSES',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white30,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildDesktopActiveService('OBS Studio', 'Running • Active', true),
                            const SizedBox(height: 12),
                            _buildDesktopActiveService('VoiceMeeter', 'Running • Idle', true),
                            const SizedBox(height: 12),
                            _buildDesktopActiveService('StreamDeck Agent', 'WebSocket Active', true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopActiveService(String name, String status, bool running) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: running ? AppColors.accent : Colors.grey,
              ),
            ),
            const SizedBox(width: 10),
            Text(name, style: AppTextStyles.labelMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        Text(status, style: AppTextStyles.caption.copyWith(color: Colors.white30)),
      ],
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: const Color(0xFF050505),
        border: Border(
          right: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sidebar Header
          Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DeckFlow Pro',
                  style: AppTextStyles.displayMedium.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView(
                children: [
                  _SidebarNavItem(
                    icon: Icons.dashboard_rounded,
                    label: 'Dashboard',
                    isActive: _selectedNavIndex == 0,
                    onTap: () => setState(() => _selectedNavIndex = 0),
                  ),
                  _SidebarNavItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Button Layouts',
                    isActive: _selectedNavIndex == 1,
                    onTap: () => setState(() => _selectedNavIndex = 1),
                  ),
                  _SidebarNavItem(
                    icon: Icons.analytics_rounded,
                    label: 'System Monitor',
                    isActive: _selectedNavIndex == 2,
                    onTap: () => setState(() => _selectedNavIndex = 2),
                  ),
                  _SidebarNavItem(
                    icon: Icons.extension_rounded,
                    label: 'Integrations',
                    isActive: _selectedNavIndex == 3,
                    onTap: () => setState(() => _selectedNavIndex = 3),
                  ),
                  _SidebarNavItem(
                    icon: Icons.settings_rounded,
                    label: 'Settings',
                    isActive: _selectedNavIndex == 4,
                    onTap: () => setState(() => _selectedNavIndex = 4),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Actions
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Support & Logout
                _SidebarActionItem(
                  icon: Icons.help_outline_rounded,
                  label: 'Support',
                  onTap: () {},
                ),
                const SizedBox(height: 8),
                _SidebarActionItem(
                  icon: Icons.logout_rounded,
                  label: 'Sign Out',
                  color: AppColors.error,
                  onTap: () async {
                    await ref.read(authServiceProvider).signOut();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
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

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Search Profiles input
          Container(
            width: 280,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, color: AppColors.accent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search profiles...',
                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Right Icons & Avatar info
          Row(
            children: [
              // Icons
              IconButton(
                onPressed: () {},
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_outlined, color: Colors.white60, size: 20),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.sensors_rounded, color: Colors.white60, size: 20),
              ),
              const SizedBox(width: 12),
              // Vertical divider
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              const SizedBox(width: 18),
              // Profile info
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ).animate(onPlay: (c) => c.repeat()).scale(
                            begin: const Offset(0.7, 0.7),
                            end: const Offset(1.3, 1.3),
                            duration: 700.ms,
                          ),
                      const SizedBox(width: 4),
                      Text(
                        user != null ? email : 'Live Session',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Profile Avatar
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentSubtle,
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.4), width: 1.5),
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
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow() {
    final deviceStatusAsync = ref.watch(deviceStatusProvider);
    final deviceStatus = deviceStatusAsync.value;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 800;

        final connectionCard = GlassCard(
          padding: const EdgeInsets.all(24),
          borderRadius: 24,
          tintColor: Colors.white.withValues(alpha: 0.04),
          borderColor: Colors.white.withValues(alpha: 0.08),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // WiFi Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        'LIVE AGENT',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.accent,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Welcome to DeckFlow',
                      style: AppTextStyles.headlineLarge.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        style: AppTextStyles.bodyMedium.copyWith(color: Colors.white60),
                        children: [
                          const TextSpan(text: 'Localized low-latency connection active. Response time: '),
                          TextSpan(
                            text: '4ms',
                            style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Dynamic details
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PLATFORM',
                              style: AppTextStyles.caption.copyWith(color: Colors.white30, letterSpacing: 0.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Windows',
                              style: AppTextStyles.labelLarge.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                        const SizedBox(width: 48),
                        // Vertical Line
                        Container(
                          width: 1,
                          height: 32,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        const SizedBox(width: 48),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STATUS',
                              style: AppTextStyles.caption.copyWith(color: Colors.white30, letterSpacing: 0.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Online',
                              style: AppTextStyles.labelLarge.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Rotating conic indicator
              Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _ringRotationController,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(
                          colors: [
                            Color(0xFF0078FF),
                            Color(0xFF00C6FF),
                            Color(0xFF00429A),
                            Color(0xFF0078FF),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.smartphone_rounded,
                        color: AppColors.accent,
                        size: 48,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final performanceCard = GlassCard(
          padding: const EdgeInsets.all(24),
          borderRadius: 24,
          tintColor: Colors.white.withValues(alpha: 0.04),
          borderColor: Colors.white.withValues(alpha: 0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SYSTEM PERFORMANCE',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 24),
              // CPU Graph
              _buildPerformanceGraph('CPU Usage', _cpuUsage, _cpuHistory, AppColors.accent),
              const SizedBox(height: 20),
              // RAM Graph
              _buildPerformanceGraph('RAM (16GB)', _ramUsage, _ramHistory, Colors.purpleAccent),
              const SizedBox(height: 20),
              // Divider
              Container(
                height: 1,
                color: Colors.white.withValues(alpha: 0.05),
              ),
              const SizedBox(height: 14),
              // Bottom metrics
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TEMP: $_cpuTemp°C',
                    style: AppTextStyles.caption.copyWith(color: Colors.white30, letterSpacing: 0.5),
                  ),
                  Text(
                    'FPS: $_fps',
                    style: AppTextStyles.caption.copyWith(color: Colors.white30, letterSpacing: 0.5),
                  ),
                ],
              ),
            ],
          ),
        );

        return Flex(
          direction: isCompact ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            isCompact
                ? connectionCard
                : Expanded(
                    flex: 2,
                    child: connectionCard,
                  ),
            if (isCompact) const SizedBox(height: 16) else const SizedBox(width: 24),
            isCompact
                ? performanceCard
                : Expanded(
                    flex: 1,
                    child: performanceCard,
                  ),
          ],
        );
      },
    );
  }

  Widget _buildPerformanceGraph(String label, double value, List<double> history, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(color: Colors.white70),
            ),
            Text(
              '${(value * 100).toInt()}%',
              style: AppTextStyles.labelMedium.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 52,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: CustomPaint(
            painter: _SparklinePainter(history, color),
          ),
        ),
      ],
    );
  }

  Widget _buildControlSurfaceHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Main Control Surface',
              style: AppTextStyles.headlineLarge.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            RichText(
              text: TextSpan(
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white30, fontSize: 13),
                children: const [
                  TextSpan(text: 'Active Button Layout: '),
                  TextSpan(
                    text: 'Stream_Default_v2',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          children: [
            // Edit Layout
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _isEditingLayout = !_isEditingLayout;
                });
              },
              icon: Icon(
                _isEditingLayout ? Icons.check_circle_outline_rounded : Icons.edit_outlined,
                size: 14,
              ),
              label: Text(_isEditingLayout ? 'Finish Editing' : 'Edit Layout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _isEditingLayout ? AppColors.accent : Colors.white,
                side: BorderSide(
                  color: _isEditingLayout ? AppColors.accent : Colors.white.withValues(alpha: 0.1),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(width: 12),
            // New Tile
            ElevatedButton.icon(
              onPressed: () {
                context.push(AppRoutes.buttonEditor, extra: null);
              },
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('New Tile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                foregroundColor: AppColors.accent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: AppColors.accent.withValues(alpha: 0.25)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBentoGrid() {
    final List<_BentoTileData> tiles = [];
    final buttonsAsync = ref.watch(buttonsProvider);
    final buttons = buttonsAsync.value ?? [];

    if (buttons.isNotEmpty) {
      for (final btn in buttons) {
        tiles.add(
          _BentoTileData(
            icon: btn.icon,
            label: btn.label,
            color: btn.color,
            iconBase64: btn.iconBase64,
            animationType: btn.animationType,
            onTap: () {
              if (_isEditingLayout) {
                context.push(AppRoutes.buttonEditor, extra: btn);
              } else {
                final cmd = btn.toCommand();
                _wsService.sendCommand(cmd);
                _addConsoleLog('Triggered: ${btn.label} (${btn.action.type})');
              }
            },
          ),
        );
      }
    } else {
      // Fallback default static mock tiles
      tiles.addAll([
        _BentoTileData(
          icon: Icons.music_note_rounded,
          label: 'SPOTIFY',
          color: const Color(0xFF1DB954),
          onTap: () {
            _wsService.sendCommand({'action': 'media_play_pause', 'payload': {}});
            _addConsoleLog('Triggered: SPOTIFY Play/Pause (media_play_pause)');
          },
        ),
        _BentoTileData(
          icon: Icons.videocam_rounded,
          label: 'OBS LIVE',
          color: AppColors.error,
          isLive: true,
          onTap: () {
            _addConsoleLog('Triggered: OBS LIVE Toggle (mock)');
          },
        ),
        _BentoTileData(
          icon: Icons.mic_off_rounded,
          label: 'MUTED',
          color: Colors.white,
          backgroundColor: AppColors.accent,
          isActive: true,
          onTap: () {
            _wsService.sendCommand({'action': 'volume_mute', 'payload': {}});
            _addConsoleLog('Triggered: MIC MUTED Toggle (volume_mute)');
          },
        ),
        _BentoTileData(
          icon: Icons.volume_up_rounded,
          label: 'VOL +',
          color: Colors.white,
          onTap: () {
            _wsService.sendCommand({'action': 'volume_up', 'payload': {}});
            _addConsoleLog('Triggered: VOLUME UP (volume_up)');
          },
        ),
        _BentoTileData(
          icon: Icons.forum_rounded,
          label: 'DISCORD',
          color: const Color(0xFF5865F2),
          onTap: () {
            _addConsoleLog('Triggered: DISCORD Focus (mock)');
          },
        ),
        _BentoTileData(
          icon: Icons.circle,
          label: 'REC',
          color: Colors.white,
          onTap: () {
            _addConsoleLog('Triggered: REC Start/Stop (mock)');
          },
        ),
        _BentoTileData(
          icon: Icons.movie_filter_rounded,
          label: 'SCENE',
          color: AppColors.accent,
          onTap: () {
            _addConsoleLog('Triggered: SCENE Switch (mock)');
          },
        ),
        _BentoTileData(
          icon: Icons.screenshot_monitor_rounded,
          label: 'CAPTURE',
          color: Colors.white,
          onTap: () {
            _wsService.sendCommand({'action': 'screenshot', 'payload': {}});
            _addConsoleLog('Triggered: SCREEN CAPTURE (screenshot)');
          },
        ),
      ]);
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1,
      ),
      itemCount: 12, // 8 tiles + 4 placeholders
      itemBuilder: (context, index) {
        if (index >= tiles.length) {
          // Placeholder slots
          return GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: 16,
            tintColor: Colors.white.withValues(alpha: 0.01),
            borderColor: Colors.white.withValues(alpha: 0.04),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  context.push(AppRoutes.buttonEditor, extra: null);
                },
                borderRadius: BorderRadius.circular(16),
                child: Opacity(
                  opacity: 0.2,
                  child: const Center(
                    child: Icon(Icons.add_rounded, color: Colors.white, size: 24),
                  ),
                ),
              ),
            ),
          );
        }

        final tile = tiles[index];
        final decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isEditingLayout
                ? AppColors.accent
                : (tile.isActive
                    ? AppColors.accent.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.08)),
            width: _isEditingLayout ? 1.5 : 1.0,
          ),
          boxShadow: tile.isActive || _isEditingLayout
              ? [
                  BoxShadow(
                    color: _isEditingLayout
                        ? AppColors.accent.withValues(alpha: 0.15)
                        : AppColors.accent.withValues(alpha: 0.25),
                    blurRadius: 20,
                  )
                ]
              : null,
        );

        final tileWidget = GlassCard(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          tintColor: tile.isActive
              ? AppColors.accent.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.03),
          borderColor: Colors.transparent,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: tile.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: tile.backgroundColor ?? tile.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: tile.isActive
                          ? [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : null,
                    ),
                    child: Center(
                      child: () {
                        final iconWidget = tile.iconBase64 != null && tile.iconBase64!.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  base64Decode(tile.iconBase64!),
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Icon(
                                tile.icon,
                                color: tile.isActive ? Colors.white : tile.color,
                                size: 26,
                              );

                        final anim = tile.animationType;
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
                                color: tile.color.withValues(alpha: 0.5),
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
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tile.label,
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: _HoverScaleCard(
            decoration: decoration,
            child: _isEditingLayout
                ? Stack(
                    children: [
                      tileWidget,
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            color: Colors.white,
                            size: 10,
                          ),
                        ),
                      ),
                    ],
                  )
                : tileWidget,
          ),
        );
      },
    );
  }

  Widget _buildConsoleLogs() {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 24,
      tintColor: Colors.white.withValues(alpha: 0.03),
      borderColor: Colors.white.withValues(alpha: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.terminal_rounded, color: AppColors.accent, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'COMMAND HISTORY',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _logs.clear();
                  });
                },
                child: Text(
                  'CLEAR LOGS',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Console box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _logs.isEmpty
                ? Text(
                    'Console log is empty.',
                    style: TextStyle(
                      fontFamily: 'Consolas',
                      color: Colors.white.withValues(alpha: 0.2),
                      fontSize: 13,
                    ),
                  )
                : Column(
                    children: _logs.map((log) {
                      final isWarn = log['isWarning'] as bool;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: isWarn ? const EdgeInsets.all(6) : null,
                        decoration: isWarn
                            ? BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.05),
                                border: Border(
                                  left: BorderSide(color: AppColors.error, width: 2),
                                ),
                              )
                            : null,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${log['time']} ',
                              style: TextStyle(
                                fontFamily: 'Consolas',
                                color: isWarn
                                    ? AppColors.error.withValues(alpha: 0.7)
                                    : AppColors.accent.withValues(alpha: 0.7),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'Consolas',
                                    color: isWarn ? AppColors.error : Colors.white70,
                                    fontSize: 13,
                                  ),
                                  children: [
                                    TextSpan(text: log['text']),
                                    TextSpan(
                                      text: log['boldText'],
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return _HoverScaleCard(
      child: Tooltip(
        message: 'Macro Quick-Run',
        preferBelow: false,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent,
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.4),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.bolt_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.accent.withValues(alpha: 0.15)
                : (_isHovered ? Colors.white.withValues(alpha: 0.03) : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
            border: widget.isActive
                ? const Border(right: BorderSide(color: AppColors.accent, width: 4))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                color: widget.isActive ? AppColors.accent : Colors.white54,
                size: 20,
              ),
              const SizedBox(width: 14),
              Text(
                widget.label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: widget.isActive ? Colors.white : Colors.white60,
                  fontSize: 13,
                  fontWeight: widget.isActive ? FontWeight.bold : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarActionItem extends StatefulWidget {
  const _SidebarActionItem({
    required this.icon,
    required this.label,
    this.color = Colors.white54,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_SidebarActionItem> createState() => _SidebarActionItemState();
}

class _SidebarActionItemState extends State<_SidebarActionItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _isHovered ? Colors.white.withValues(alpha: 0.03) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: widget.color.withValues(alpha: 0.8), size: 18),
              const SizedBox(width: 12),
              Text(
                widget.label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: widget.color.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoverScaleCard extends StatefulWidget {
  const _HoverScaleCard({required this.child, this.decoration});

  final Widget child;
  final Decoration? decoration;

  @override
  State<_HoverScaleCard> createState() => _HoverScaleCardState();
}

class _HoverScaleCardState extends State<_HoverScaleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: widget.decoration,
        transform: _hovered
            ? Matrix4.diagonal3Values(1.04, 1.04, 1.0)
            : Matrix4.identity(),
        transformAlignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

class _BentoTileData {
  _BentoTileData({
    required this.icon,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.isActive = false,
    this.isLive = false,
    this.onTap,
    this.iconBase64,
    this.animationType = 'none',
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color? backgroundColor;
  final bool isActive;
  final bool isLive;
  final VoidCallback? onTap;
  final String? iconBase64;
  final String animationType;
}

IconData _iconFromName(String? name) {
  switch (name) {
    case 'play_arrow_rounded':
      return Icons.play_arrow_rounded;
    case 'pause_rounded':
      return Icons.pause_rounded;
    case 'skip_next_rounded':
      return Icons.skip_next_rounded;
    case 'skip_previous_rounded':
      return Icons.skip_previous_rounded;
    case 'volume_up_rounded':
      return Icons.volume_up_rounded;
    case 'volume_down_rounded':
      return Icons.volume_down_rounded;
    case 'volume_off_rounded':
      return Icons.volume_off_rounded;
    case 'screenshot_monitor_rounded':
      return Icons.screenshot_monitor_rounded;
    case 'lock_rounded':
      return Icons.lock_rounded;
    case 'monitor_heart_rounded':
      return Icons.monitor_heart_rounded;
    case 'settings_rounded':
      return Icons.settings_rounded;
    case 'folder_rounded':
      return Icons.folder_rounded;
    case 'language_rounded':
      return Icons.language_rounded;
    case 'music_note_rounded':
      return Icons.music_note_rounded;
    case 'headphones_rounded':
      return Icons.headphones_rounded;
    case 'sports_esports_rounded':
      return Icons.sports_esports_rounded;
    case 'code_rounded':
      return Icons.code_rounded;
    case 'terminal_rounded':
      return Icons.terminal_rounded;
    case 'chat_rounded':
      return Icons.chat_rounded;
    case 'camera_rounded':
      return Icons.camera_rounded;
    case 'mic_rounded':
      return Icons.mic_rounded;
    case 'mic_off_rounded':
      return Icons.mic_off_rounded;
    case 'star_rounded':
      return Icons.star_rounded;
    case 'bolt_rounded':
      return Icons.bolt_rounded;
    case 'rocket_launch_rounded':
      return Icons.rocket_launch_rounded;
    default:
      return Icons.apps_rounded;
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> history;
  final Color color;

  _SparklinePainter(this.history, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withOpacity(0.25), color.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final stepX = size.width / (history.length - 1);
    
    final startY = size.height * (1.0 - history[0]);
    path.moveTo(0, startY);
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(0, startY);

    for (int i = 1; i < history.length; i++) {
      final x = i * stepX;
      final y = size.height * (1.0 - history[i]);
      path.lineTo(x, y);
      fillPath.lineTo(x, y);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.history != history || oldDelegate.color != color;
  }
}
