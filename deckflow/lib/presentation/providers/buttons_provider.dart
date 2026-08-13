import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/deck_button.dart';
import '../../data/services/database_service.dart';
import 'connection_provider.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

// Maps icon_name strings from desktop to Flutter IconData.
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

// Maps Flutter IconData back to strings for syncing to agent.
String _nameFromIcon(IconData icon) {
  if (icon == Icons.play_arrow_rounded) return 'play_arrow_rounded';
  if (icon == Icons.pause_rounded) return 'pause_rounded';
  if (icon == Icons.skip_next_rounded) return 'skip_next_rounded';
  if (icon == Icons.skip_previous_rounded) return 'skip_previous_rounded';
  if (icon == Icons.volume_up_rounded) return 'volume_up_rounded';
  if (icon == Icons.volume_down_rounded) return 'volume_down_rounded';
  if (icon == Icons.volume_off_rounded) return 'volume_off_rounded';
  if (icon == Icons.screenshot_monitor_rounded) return 'screenshot_monitor_rounded';
  if (icon == Icons.lock_rounded) return 'lock_rounded';
  if (icon == Icons.monitor_heart_rounded) return 'monitor_heart_rounded';
  if (icon == Icons.settings_rounded) return 'settings_rounded';
  if (icon == Icons.folder_rounded) return 'folder_rounded';
  if (icon == Icons.language_rounded) return 'language_rounded';
  if (icon == Icons.music_note_rounded) return 'music_note_rounded';
  if (icon == Icons.headphones_rounded) return 'headphones_rounded';
  if (icon == Icons.sports_esports_rounded) return 'sports_esports_rounded';
  if (icon == Icons.code_rounded) return 'code_rounded';
  if (icon == Icons.terminal_rounded) return 'terminal_rounded';
  if (icon == Icons.chat_rounded) return 'chat_rounded';
  if (icon == Icons.camera_rounded) return 'camera_rounded';
  if (icon == Icons.mic_rounded) return 'mic_rounded';
  if (icon == Icons.mic_off_rounded) return 'mic_off_rounded';
  if (icon == Icons.star_rounded) return 'star_rounded';
  if (icon == Icons.bolt_rounded) return 'bolt_rounded';
  if (icon == Icons.rocket_launch_rounded) return 'rocket_launch_rounded';
  return 'apps_rounded';
}

class ActiveProfileNotifier extends Notifier<String> {
  @override
  String build() {
    final streamValue = ref.watch(activeProfileStreamProvider);
    return streamValue.when(
      data: (profile) => profile,
      loading: () => 'default',
      error: (_, __) => 'default',
    );
  }

  void setProfile(String val) {
    state = val;
  }
}

final activeProfileProvider = NotifierProvider<ActiveProfileNotifier, String>(ActiveProfileNotifier.new);

final activeProfileStreamProvider = StreamProvider<String>((ref) async* {
  final wsService = ref.watch(webSocketServiceProvider);
  yield* wsService.activeProfileStream;
});

class ProfilesListNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    final connState = ref.watch(connectionProvider);
    if (connState.isConnected) {
      final streamValue = ref.watch(profilesStreamProvider);
      return streamValue.when(
        data: (list) => list,
        loading: () => ['default', 'Streaming', 'Gaming', 'Video Editing'],
        error: (_, __) => ['default', 'Streaming', 'Gaming', 'Video Editing'],
      );
    } else {
      return ['default', 'Streaming', 'Gaming', 'Video Editing'];
    }
  }

  void addProfile(String val) {
    if (!state.contains(val)) {
      state = [...state, val];
    }
  }
}

final profilesProvider = NotifierProvider<ProfilesListNotifier, List<String>>(ProfilesListNotifier.new);

final profilesStreamProvider = StreamProvider<List<String>>((ref) async* {
  final wsService = ref.watch(webSocketServiceProvider);
  yield* wsService.profilesStream;
});

class ButtonsNotifier extends AsyncNotifier<List<DeckButton>> {
  late DatabaseService _db;

  @override
  Future<List<DeckButton>> build() async {
    _db = ref.watch(databaseServiceProvider);
    final connState = ref.watch(connectionProvider);

    // Listen for active profile switches pushed from desktop.
    ref.listen(activeProfileStreamProvider, (_, next) {
      next.whenData((profile) {
        ref.read(activeProfileProvider.notifier).setProfile(profile);
      });
    });

    if (connState.isConnected) {
      final configAsync = ref.watch(buttonConfigStreamProvider);
      return configAsync.when(
        data: (buttons) => buttons,
        loading: () => _db.loadButtons(),
        error: (err, _) {
          debugPrint('[ButtonsNotifier] Error loading buttons from WS: $err');
          return _db.loadButtons();
        },
      );
    } else {
      return _db.loadButtons();
    }
  }

  Future<void> switchProfile(String profile) async {
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'switch_profile',
        'payload': {'profile': profile}
      });
    } else {
      ref.read(activeProfileProvider.notifier).setProfile(profile);
    }
  }

  Future<void> renameProfile(String oldName, String newName) async {
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'rename_profile',
        'payload': {'old_name': oldName, 'new_name': newName}
      });
    }
  }

  Future<void> deleteProfile(String name) async {
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'delete_profile',
        'payload': {'profile': name}
      });
    }
  }

  Future<void> addButton(DeckButton button) async {
    final current = state.value ?? [];
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'add_button',
        'payload': {
          'id': button.id,
          'label': button.label,
          'action_type': button.action.type,
          'action_payload': button.action.payload,
          'color': '#${button.color.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
          'icon_name': _nameFromIcon(button.icon),
          'icon_base64': button.iconBase64,
          'profile': ref.read(activeProfileProvider),
          'animation_type': button.animationType,
        }
      });
    } else {
      await _db.saveButton(button, current.length);
      state = AsyncData([...current, button]);
    }
  }

  Future<void> updateButton(DeckButton updated) async {
    final current = state.value ?? [];
    final index = current.indexWhere((b) => b.id == updated.id);
    if (index == -1) return;

    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'update_button',
        'payload': {
          'id': updated.id,
          'label': updated.label,
          'action_type': updated.action.type,
          'action_payload': updated.action.payload,
          'color': '#${updated.color.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
          'icon_name': _nameFromIcon(updated.icon),
          'icon_base64': updated.iconBase64,
          'profile': ref.read(activeProfileProvider),
          'animation_type': updated.animationType,
        }
      });
    } else {
      await _db.saveButton(updated, index);
      final newList = [...current];
      newList[index] = updated;
      state = AsyncData(newList);
    }
  }

  Future<void> deleteButton(String id) async {
    final current = state.value ?? [];
    final connState = ref.read(connectionProvider);
    if (connState.isConnected) {
      final wsService = ref.read(webSocketServiceProvider);
      wsService.sendCommand({
        'action': 'delete_button',
        'payload': {'id': id}
      });
    } else {
      await _db.deleteButton(id);
      state = AsyncData(current.where((b) => b.id != id).toList());
    }
  }
}

/// Converts the raw button config JSON from desktop into DeckButton list.
final buttonConfigStreamProvider = StreamProvider<List<DeckButton>>((
  ref,
) async* {
  ref.watch(connectionProvider);
  final wsService = ref.watch(webSocketServiceProvider);

  List<DeckButton> mapButtons(List<dynamic> rawList) {
    return rawList.map((item) {
      final map = item as Map<String, dynamic>;

      final colorStr = map['color'] as String? ?? '#6C5CE7';
      final colorInt = int.parse(colorStr.replaceFirst('#', '0xFF'));

      return DeckButton(
        id: map['id'] as String,
        label: map['label'] as String,
        icon: _iconFromName(map['icon_name'] as String?),
        color: Color(colorInt),
        action: DeckAction(
          type: map['action_type'] as String,
          payload: Map<String, dynamic>.from(
            map['action_payload'] as Map? ?? {},
          ),
        ),
        iconBase64: map['icon_base64'] as String?,
        animationType: map['animation_type'] as String? ?? 'none',
      );
    }).toList();
  }

  if (wsService.lastButtonConfig != null) {
    yield mapButtons(wsService.lastButtonConfig!);
  }

  await for (final rawList in wsService.buttonConfigStream) {
    yield mapButtons(rawList);
  }
});

final buttonsProvider =
    AsyncNotifierProvider<ButtonsNotifier, List<DeckButton>>(
      ButtonsNotifier.new,
    );
