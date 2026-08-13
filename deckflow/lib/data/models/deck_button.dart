import 'package:flutter/material.dart';

class DeckButton {
  final String id;
  final String label;
  final IconData icon;
  final DeckAction action;
  final Color color;
  final String? iconBase64;
  final String animationType;

  const DeckButton({
    required this.id,
    required this.label,
    required this.icon,
    required this.action,
    required this.color,
    this.iconBase64,
    this.animationType = 'none',
  });

  Map<String, dynamic> toCommand() {
    return {'action': action.type, 'payload': action.payload};
  }
}

class DeckAction {
  final String type;
  final Map<String, dynamic> payload;

  const DeckAction({required this.type, required this.payload});
}

/// Default buttons — shown when no desktop config has been received yet.
/// Once the desktop agent connects and sends its button config,
/// these get replaced by the user's custom buttons.
final List<DeckButton> defaultButtons = [
  // ── Media Controls ──────────────────────────────────────────
  DeckButton(
    id: 'media_prev',
    label: 'Previous',
    icon: Icons.skip_previous_rounded,
    color: Color(0xFF6C5CE7),
    action: DeckAction(type: 'media_previous', payload: {}),
  ),
  DeckButton(
    id: 'media_play',
    label: 'Play/Pause',
    icon: Icons.play_arrow_rounded,
    color: Color(0xFF00CEC9),
    action: DeckAction(type: 'media_play_pause', payload: {}),
  ),
  DeckButton(
    id: 'media_next',
    label: 'Next',
    icon: Icons.skip_next_rounded,
    color: Color(0xFF6C5CE7),
    action: DeckAction(type: 'media_next', payload: {}),
  ),
  // ── Volume ───────────────────────────────────────────────────
  DeckButton(
    id: 'vol_down',
    label: 'Vol Down',
    icon: Icons.volume_down_rounded,
    color: Color(0xFF0984E3),
    action: DeckAction(type: 'volume_down', payload: {}),
  ),
  DeckButton(
    id: 'vol_mute',
    label: 'Mute',
    icon: Icons.volume_off_rounded,
    color: Color(0xFFE17055),
    action: DeckAction(type: 'volume_mute', payload: {}),
  ),
  DeckButton(
    id: 'vol_up',
    label: 'Vol Up',
    icon: Icons.volume_up_rounded,
    color: Color(0xFF0984E3),
    action: DeckAction(type: 'volume_up', payload: {}),
  ),
  // ── System ──────────────────────────────────────────────────
  DeckButton(
    id: 'screenshot',
    label: 'Screenshot',
    icon: Icons.screenshot_monitor_rounded,
    color: Color(0xFF00B894),
    action: DeckAction(type: 'screenshot', payload: {}),
  ),
  DeckButton(
    id: 'lock',
    label: 'Lock PC',
    icon: Icons.lock_rounded,
    color: Color(0xFFE17055),
    action: DeckAction(type: 'lock_pc', payload: {}),
  ),
  DeckButton(
    id: 'task_manager',
    label: 'Task Mgr',
    icon: Icons.monitor_heart_rounded,
    color: Color(0xFF6C5CE7),
    action: DeckAction(type: 'shortcut', payload: {'keys': 'ctrl+shift+esc'}),
  ),
  // ── Apps ────────────────────────────────────────────────────
  DeckButton(
    id: 'open_browser',
    label: 'Browser',
    icon: Icons.language_rounded,
    color: Color(0xFF0984E3),
    action: DeckAction(type: 'open_app', payload: {'app': 'chrome'}),
  ),
  DeckButton(
    id: 'open_explorer',
    label: 'Explorer',
    icon: Icons.folder_rounded,
    color: Color(0xFFFDCB6E),
    action: DeckAction(type: 'open_app', payload: {'app': 'explorer'}),
  ),
  DeckButton(
    id: 'settings',
    label: 'Settings',
    icon: Icons.settings_rounded,
    color: Color(0xFF636E72),
    action: DeckAction(type: 'open_settings', payload: {}),
  ),
];
