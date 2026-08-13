import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/constants/app_constants.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _buttonConfigController = StreamController<List<dynamic>>.broadcast();
  final _systemStatsController = StreamController<Map<String, dynamic>>.broadcast();
  final _activeProfileController = StreamController<String>.broadcast();
  final _profilesController = StreamController<List<String>>.broadcast();
  final _userProfileController = StreamController<Map<String, dynamic>>.broadcast();
  final _deviceStatusController = StreamController<Map<String, dynamic>>.broadcast();
  final _desktopAuthStateController = StreamController<Map<String, dynamic>>.broadcast();

  Map<String, dynamic>? _lastDesktopAuthState;
  Map<String, dynamic>? get lastDesktopAuthState => _lastDesktopAuthState;

  List<dynamic>? _lastButtonConfig;
  List<dynamic>? get lastButtonConfig => _lastButtonConfig;

  String? _lastActiveProfile;
  String? get lastActiveProfile => _lastActiveProfile;

  List<String>? _lastProfiles;
  List<String>? get lastProfiles => _lastProfiles;

  Map<String, dynamic>? _lastDeviceStatus;
  Map<String, dynamic>? get lastDeviceStatus => _lastDeviceStatus;

  /// Regular command responses.
  Stream<Map<String, dynamic>> get messages => _messageController.stream;

  /// User profile updates stream.
  Stream<Map<String, dynamic>> get userProfileStream =>
      _userProfileController.stream;

  /// Connected device status stream.
  Stream<Map<String, dynamic>> get deviceStatusStream =>
      _deviceStatusController.stream;

  /// Button config pushes from desktop.
  Stream<List<dynamic>> get buttonConfigStream =>
      _buttonConfigController.stream;

  /// Real-time system performance stats.
  Stream<Map<String, dynamic>> get systemStatsStream =>
      _systemStatsController.stream;

  /// Active profile stream.
  Stream<String> get activeProfileStream =>
      _activeProfileController.stream;

  /// Available profiles stream.
  Stream<List<String>> get profilesStream =>
      _profilesController.stream;

  /// Desktop authentication state stream.
  Stream<Map<String, dynamic>> get desktopAuthStateStream =>
      _desktopAuthStateController.stream;

  bool get isConnected => _channel != null;

  /// Callback for connection status updates.
  void Function(bool isConnected)? onConnectionStatusChanged;


  Future<void> connect(String ip) async {
    await disconnect();
    final uri = Uri.parse('ws://$ip:${AppConstants.webSocketPort}');
    debugPrint('[WebSocketService] Connecting to $uri');

    try {
      _channel = WebSocketChannel.connect(uri);
      await _channel!.ready;
      debugPrint('[WebSocketService] Connected.');
      print('[AUTH-HANDSHAKE] Mobile WebSocket connected');
      onConnectionStatusChanged?.call(true);

      _subscription = _channel!.stream.listen(
        (raw) {
          try {
            print('[AUTH-HANDSHAKE] RAW MESSAGE RECEIVED: $raw');
            final parsed = jsonDecode(raw as String) as Map<String, dynamic>;
            print('[AUTH-HANDSHAKE] MESSAGE TYPE: ${parsed['type']}');

            if (parsed['type'] == 'desktop_auth_state') {
              print('[AUTH-HANDSHAKE] desktop_auth_state RECEIVED');
              print('[AUTH-HANDSHAKE] authenticated: ${parsed['authenticated']}');
              print('[AUTH-HANDSHAKE] uid: ${parsed['uid']}');
              _lastDesktopAuthState = parsed;
              _desktopAuthStateController.add(parsed);
              debugPrint('[AUTH] Received desktop_auth_state: $parsed');
            } else if (parsed['type'] == 'button_config') {
              final buttons = parsed['buttons'] as List<dynamic>;
              _lastButtonConfig = buttons;
              _buttonConfigController.add(buttons);
              debugPrint(
                '[WebSocketService] Received ${buttons.length} buttons.',
              );
              if (parsed.containsKey('active_profile')) {
                _lastActiveProfile = parsed['active_profile'] as String;
                _activeProfileController.add(_lastActiveProfile!);
              }
              if (parsed.containsKey('profiles')) {
                final list = (parsed['profiles'] as List).map((e) => e as String).toList();
                _lastProfiles = list;
                _profilesController.add(list);
              }
              if (parsed.containsKey('user_profile')) {
                final userProfile = parsed['user_profile'];
                if (userProfile is Map<String, dynamic>) {
                  _userProfileController.add(userProfile);
                }
              }
              if (parsed.containsKey('device_status')) {
                final deviceStatus = parsed['device_status'];
                if (deviceStatus is Map<String, dynamic>) {
                  _lastDeviceStatus = deviceStatus;
                  _deviceStatusController.add(deviceStatus);
                }
              }
            } else if (parsed['type'] == 'system_stats') {
              _systemStatsController.add(parsed);
            } else if (parsed['type'] == 'device_status') {
              _lastDeviceStatus = parsed;
              _deviceStatusController.add(parsed);
            } else {
              _messageController.add(parsed);
            }
          } catch (e) {
            debugPrint('[WebSocketService] Parse error: $e');
          }
        },
        onError: (error) {
          debugPrint('[WebSocketService] Stream error: $error');
          _messageController.addError(error);
        },
        onDone: () {
          debugPrint('[WebSocketService] Connection closed.');
          _channel = null;
          onConnectionStatusChanged?.call(false);
        },
      );
    } catch (e) {
      _channel = null;
      onConnectionStatusChanged?.call(false);
      rethrow;
    }
  }

  void sendCommand(Map<String, dynamic> command) {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode(command));
  }

  Future<Map<String, dynamic>?> sendAndReceiveCommand(Map<String, dynamic> command, {Duration timeout = const Duration(seconds: 5)}) async {
    if (_channel == null) return null;
    final action = command['action'] as String;
    final completer = Completer<Map<String, dynamic>?>();

    StreamSubscription? sub;
    sub = messages.listen((msg) {
      if (msg['action'] == action) {
        completer.complete(msg);
        sub?.cancel();
      }
    }, onError: (err) {
      if (!completer.isCompleted) completer.complete(null);
      sub?.cancel();
    });

    sendCommand(command);

    Future.delayed(timeout, () {
      if (!completer.isCompleted) {
        completer.complete(null);
        sub?.cancel();
      }
    });

    return completer.future;
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _subscription = null;
    _lastDesktopAuthState = null;
    _lastButtonConfig = null;
    _lastActiveProfile = null;
    _lastProfiles = null;
    _lastDeviceStatus = null;
    onConnectionStatusChanged?.call(false);
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _buttonConfigController.close();
    _systemStatsController.close();
    _activeProfileController.close();
    _profilesController.close();
    _userProfileController.close();
    _desktopAuthStateController.close();
  }
}
