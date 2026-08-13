import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GridConfig {
  final int rows;
  final int cols;
  final String label;

  const GridConfig(this.rows, this.cols, this.label);
}

class GridConfigNotifier extends Notifier<GridConfig> {
  @override
  GridConfig build() {
    return const GridConfig(3, 3, '3 x 3 (Standard)');
  }

  void update(GridConfig config) {
    state = config;
  }
}

final gridConfigProvider = NotifierProvider<GridConfigNotifier, GridConfig>(
  GridConfigNotifier.new,
);

class AppSettings {
  final bool pushNotifications;
  final bool connectionAlerts;
  final bool hapticFeedback;
  final bool playClickSounds;
  final bool autoSync;

  const AppSettings({
    this.pushNotifications = true,
    this.connectionAlerts = true,
    this.hapticFeedback = true,
    this.playClickSounds = false,
    this.autoSync = true,
  });

  AppSettings copyWith({
    bool? pushNotifications,
    bool? connectionAlerts,
    bool? hapticFeedback,
    bool? playClickSounds,
    bool? autoSync,
  }) {
    return AppSettings(
      pushNotifications: pushNotifications ?? this.pushNotifications,
      connectionAlerts: connectionAlerts ?? this.connectionAlerts,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      playClickSounds: playClickSounds ?? this.playClickSounds,
      autoSync: autoSync ?? this.autoSync,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  SharedPreferences? _prefs;

  @override
  AppSettings build() {
    _loadSettings();
    return const AppSettings();
  }

  Future<void> _loadSettings() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      state = AppSettings(
        pushNotifications: _prefs?.getBool('pushNotifications') ?? true,
        connectionAlerts: _prefs?.getBool('connectionAlerts') ?? true,
        hapticFeedback: _prefs?.getBool('hapticFeedback') ?? true,
        playClickSounds: _prefs?.getBool('playClickSounds') ?? false,
        autoSync: _prefs?.getBool('autoSync') ?? true,
      );
    } catch (_) {
      // Fallback to default state if SharedPreferences fails
    }
  }

  Future<void> updateSetting(String key, bool value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setBool(key, value);
    } catch (_) {
      // Ignore storage write errors in runtime
    }
    
    switch (key) {
      case 'pushNotifications':
        state = state.copyWith(pushNotifications: value);
        break;
      case 'connectionAlerts':
        state = state.copyWith(connectionAlerts: value);
        break;
      case 'hapticFeedback':
        state = state.copyWith(hapticFeedback: value);
        break;
      case 'playClickSounds':
        state = state.copyWith(playClickSounds: value);
        break;
      case 'autoSync':
        state = state.copyWith(autoSync: value);
        break;
    }
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);

class ProfilePhotoNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    _loadAll();
    return const {};
  }

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      final map = <String, String>{};
      for (final key in keys) {
        if (key.startsWith('profile_photo_')) {
          final uid = key.replaceFirst('profile_photo_', '');
          final val = prefs.getString(key);
          if (val != null) {
            map[uid] = val;
          }
        }
      }
      state = map;
    } catch (_) {}
  }

  Future<void> updatePhoto(String uid, String? base64Photo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (base64Photo != null) {
        await prefs.setString('profile_photo_$uid', base64Photo);
      } else {
        await prefs.remove('profile_photo_$uid');
      }
    } catch (_) {}

    final newMap = Map<String, String>.from(state);
    if (base64Photo != null) {
      newMap[uid] = base64Photo;
    } else {
      newMap.remove(uid);
    }
    state = newMap;
  }
}

final profilePhotoProvider = NotifierProvider<ProfilePhotoNotifier, Map<String, String>>(
  ProfilePhotoNotifier.new,
);
