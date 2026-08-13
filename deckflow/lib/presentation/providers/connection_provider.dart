import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '../../data/models/connection_state.dart' as model;
import '../../data/services/websocket_service.dart';
import 'auth_provider.dart';
import 'profile_provider.dart';

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  final service = WebSocketService();
  ref.onDispose(service.dispose);
  return service;
});

class ConnectionNotifier extends Notifier<model.DeviceConnectionState> {
  late WebSocketService _service;
  Timer? _statusTimer;
  Timer? _reconnectTimer;
  String? _lastConnectedIp;
  bool _isManuallyDisconnected = false;

  @override
  model.DeviceConnectionState build() {
    _service = ref.watch(webSocketServiceProvider);
    _service.onConnectionStatusChanged = _handleConnectionStatusChanged;
    
    ref.onDispose(() {
      _statusTimer?.cancel();
      _reconnectTimer?.cancel();
    });
    return const model.DeviceConnectionState.disconnected();
  }

  void _handleConnectionStatusChanged(bool isConnected) {
    if (!isConnected && !_isManuallyDisconnected) {
      final currentIp = _lastConnectedIp;
      if (currentIp != null) {
        state = model.DeviceConnectionState.error(
          'Connection lost. Reconnecting to $currentIp...',
        );
        _startAutoReconnect(currentIp);
      } else {
        state = const model.DeviceConnectionState.disconnected();
      }
    }
  }

  void _startAutoReconnect(String ip) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_service.isConnected) {
        timer.cancel();
        return;
      }
      debugPrint('[ConnectionNotifier] Attempting auto-reconnect to $ip...');
      try {
        await _service.connect(ip);
        state = model.DeviceConnectionState.connected(ip);
        _pushDeviceStatus();
        timer.cancel();
        debugPrint('[ConnectionNotifier] Auto-reconnect successful.');
      } catch (e) {
        debugPrint('[ConnectionNotifier] Auto-reconnect failed: $e. Retrying...');
        state = model.DeviceConnectionState.error(
          'Connection lost. Reconnecting to $ip...',
        );
      }
    });
  }

  Future<void> connect(String ip) async {
    _isManuallyDisconnected = false;
    _lastConnectedIp = ip;
    _reconnectTimer?.cancel();

    state = model.DeviceConnectionState.connecting(ip);
    try {
      await _service.connect(ip);
      state = model.DeviceConnectionState.connected(ip);

      // Push initial device status
      _pushDeviceStatus();

      // Set up periodic status updates every 30 seconds
      _statusTimer?.cancel();
      _statusTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (_service.isConnected) {
          _pushDeviceStatus();
        }
      });
    } catch (e) {
      state = model.DeviceConnectionState.error(
        'Could not connect to $ip. Is the agent running?',
      );
    }
  }

  Future<void> disconnect() async {
    _isManuallyDisconnected = true;
    _reconnectTimer?.cancel();
    _statusTimer?.cancel();
    await _service.disconnect();
    state = const model.DeviceConnectionState.disconnected();
  }

  Future<void> _pushDeviceStatus() async {
    try {
      final battery = Battery();
      final batteryLevel = await battery.batteryLevel;

      final deviceInfo = DeviceInfoPlugin();
      String deviceName = 'Mobile Device';

      if (kIsWeb) {
        deviceName = 'Web Browser';
      } else if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceName = '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceName = iosInfo.name;
      } else if (Platform.isWindows) {
        deviceName = 'Windows PC';
      } else if (Platform.isMacOS) {
        deviceName = 'Mac';
      }

      String localIp = 'Unknown';
      try {
        for (var interface in await NetworkInterface.list()) {
          for (var addr in interface.addresses) {
            if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
              localIp = addr.address;
              break;
            }
          }
        }
      } catch (_) {}

      _service.sendCommand({
        'action': 'update_device_status',
        'payload': {
          'deviceName': deviceName,
          'batteryLevel': '$batteryLevel%',
          'deviceIp': localIp,
        }
      });
    } catch (e) {
      debugPrint('[ConnectionNotifier] Failed to push device status: $e');
    }
  }
}

final connectionProvider =
    NotifierProvider<ConnectionNotifier, model.DeviceConnectionState>(
      ConnectionNotifier.new,
    );

class DeviceStatus {
  final String deviceName;
  final String batteryLevel;
  final String deviceIp;

  const DeviceStatus({
    required this.deviceName,
    required this.batteryLevel,
    required this.deviceIp,
  });

  factory DeviceStatus.fromJson(Map<String, dynamic> json) {
    return DeviceStatus(
      deviceName: json['deviceName'] as String? ?? 'No Device Connected',
      batteryLevel: json['batteryLevel'] as String? ?? 'N/A',
      deviceIp: json['deviceIp'] as String? ?? 'N/A',
    );
  }
}

final deviceStatusProvider = StreamProvider<DeviceStatus>((ref) {
  final connState = ref.watch(connectionProvider);
  final wsService = ref.watch(webSocketServiceProvider);

  if (!connState.isConnected) {
    return const Stream.empty();
  }

  final controller = StreamController<DeviceStatus>();
  
  if (wsService.lastDeviceStatus != null) {
    controller.add(DeviceStatus.fromJson(wsService.lastDeviceStatus!));
  }

  final sub = wsService.deviceStatusStream.listen(
    (event) => controller.add(DeviceStatus.fromJson(event)),
    onError: (err) => controller.addError(err),
    onDone: () => controller.close(),
  );

  ref.onDispose(() {
    sub.cancel();
    controller.close();
  });

  return controller.stream;
});

enum AccountMatchState {
  checking,
  matched,
  mismatched,
  desktopNotAuthenticated,
  mobileNotAuthenticated,
  unavailable,
}

final desktopAuthStateProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final connState = ref.watch(connectionProvider);
  print('[AUTH-STREAM] desktopAuthStateProvider REBUILT, connectionState=${connState.isConnected ? "connected" : "disconnected"}');
  final wsService = ref.watch(webSocketServiceProvider);

  if (!connState.isConnected) {
    return const Stream.empty();
  }

  final controller = StreamController<Map<String, dynamic>?>();
  
  controller.add(wsService.lastDesktopAuthState);

  final sub = wsService.desktopAuthStateStream.listen(
    (event) => controller.add(event),
    onError: (err) => controller.addError(err),
    onDone: () => controller.close(),
  );

  ref.onDispose(() {
    sub.cancel();
    controller.close();
  });

  return controller.stream;
});

final profileSyncProvider = Provider<void>((ref) {
  // Only execute this logic on the Desktop client (Windows/macOS)
  if (!(Platform.isWindows || Platform.isMacOS)) return;

  final connState = ref.watch(connectionProvider);
  final wsService = ref.watch(webSocketServiceProvider);
  final authState = ref.watch(authStateProvider);
  final profileState = ref.watch(profileProvider);

  if (connState.isConnected) {
    if (authState.isLoading || profileState.isLoading) {
      // Wait for loading states to settle
      return;
    }

    final user = authState.value;
    final profile = profileState.value;

    if (user != null) {
      debugPrint('[AUTH] Firebase user changed. Desktop UID: ${user.uid}. Sending desktop_auth_state to Agent');
      wsService.sendCommand({
        'action': 'desktop_auth_state',
        'payload': {
          'authenticated': true,
          'uid': user.uid,
          'displayName': profile?.displayName ?? user.displayName,
          'photoBase64': profile?.photoBase64,
        }
      });
    } else {
      debugPrint('[AUTH] Firebase user changed. Desktop signed out. Sending desktop_auth_state (unauthenticated) to Agent');
      wsService.sendCommand({
        'action': 'desktop_auth_state',
        'payload': {
          'authenticated': false,
          'uid': null,
        }
      });
    }
  }
});

class HandshakeTimeoutNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(connectionProvider);
    return false;
  }

  void setTimeout(bool val) {
    state = val;
  }
}

final handshakeTimeoutProvider = NotifierProvider<HandshakeTimeoutNotifier, bool>(HandshakeTimeoutNotifier.new);

Timer? _handshakeTimer;

final mobileAuthSyncProvider = Provider<void>((ref) {
  print('[AUTH-HANDSHAKE] mobileAuthSyncProvider CREATED');
  ref.onDispose(() {
    print('[AUTH-HANDSHAKE] mobileAuthSyncProvider DISPOSED');
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
  });

  // Only execute this logic on the Mobile client (Android/iOS)
  if (!(Platform.isAndroid || Platform.isIOS)) return;

  final connState = ref.watch(connectionProvider);
  final wsService = ref.watch(webSocketServiceProvider);
  final authState = ref.watch(authStateProvider);

  // Synchronously listen to desktopAuthStateProvider to cancel the timer immediately when the auth state becomes available
  ref.listen<AsyncValue<Map<String, dynamic>?>>(desktopAuthStateProvider, (_, next) {
    final desktopAuth = next.value;
    print('[AUTH-TIMEOUT] desktopAuthStateProvider listener inside mobileAuthSyncProvider: val = $desktopAuth');
    if (desktopAuth != null) {
      print('[AUTH-TIMEOUT] Cancelling handshake timer because desktopAuth != null');
      _handshakeTimer?.cancel();
      _handshakeTimer = null;
      Future.microtask(() {
        ref.read(handshakeTimeoutProvider.notifier).setTimeout(false);
      });
    }
  });

  if (connState.isConnected) {
    if (authState.isLoading) {
      return;
    }

    final user = authState.value;

    if (user != null) {
      debugPrint('[AUTH] Mobile Firebase UID: ${user.uid}. Sending mobile_auth_state to Agent');
      wsService.sendCommand({
        'action': 'mobile_auth_state',
        'payload': {
          'uid': user.uid,
        }
      });
    } else {
      debugPrint('[AUTH] Mobile user is signed out.');
      wsService.sendCommand({
        'action': 'mobile_auth_state',
        'payload': {
          'uid': null,
        }
      });
    }

    // Always request the current desktop auth state upon connection or auth state change
    debugPrint('[AUTH] Requesting desktop auth state from Agent');
    print('[AUTH-HANDSHAKE] Sending get_desktop_auth_state');
    wsService.sendCommand({
      'action': 'get_desktop_auth_state',
    });

    Future.microtask(() {
      ref.read(handshakeTimeoutProvider.notifier).setTimeout(false);
    });
    _handshakeTimer?.cancel();
    _handshakeTimer = Timer(const Duration(seconds: 7), () {
      print('[AUTH-TIMEOUT] 7 second timer fired');
      final desktopAuth = ref.read(desktopAuthStateProvider).value;
      print('[AUTH-TIMEOUT] desktop auth state = $desktopAuth');
      if (desktopAuth == null) {
        print('[AUTH-TIMEOUT] Setting handshakeTimeoutProvider = true');
        ref.read(handshakeTimeoutProvider.notifier).setTimeout(true);
        print('[AUTH-TIMEOUT] handshakeTimeoutProvider now = true');
      }
    });
  } else {
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
  }
});

final accountMatchStateProvider = Provider<AccountMatchState>((ref) {
  final connState = ref.watch(connectionProvider);
  if (!connState.isConnected) {
    return AccountMatchState.unavailable;
  }

  final isTimeout = ref.watch(handshakeTimeoutProvider);
  print('[AUTH-TIMEOUT] accountMatchStateProvider sees timeout = $isTimeout');
  if (isTimeout) {
    print('[AUTH-HANDSHAKE] Match state: AccountMatchState.unavailable (due to Handshake Timeout)');
    print('[AUTH-STATE] accountMatchStateProvider calculated: AccountMatchState.unavailable');
    return AccountMatchState.unavailable;
  }

  final auth = ref.watch(authStateProvider);
  final desktopAuthAsync = ref.watch(desktopAuthStateProvider);

  final myUid = auth.value?.uid;
  final desktopAuth = desktopAuthAsync.value;
  final desktopUid = desktopAuth?['uid'] as String?;

  AccountMatchState state;
  if (auth.isLoading || desktopAuthAsync.isLoading) {
    state = AccountMatchState.checking;
  } else if (myUid == null) {
    state = AccountMatchState.mobileNotAuthenticated;
  } else if (desktopAuth == null) {
    state = AccountMatchState.checking;
  } else if (!(desktopAuth['authenticated'] as bool? ?? false)) {
    state = AccountMatchState.desktopNotAuthenticated;
  } else if (desktopUid == null) {
    state = AccountMatchState.checking;
  } else if (myUid == desktopUid) {
    state = AccountMatchState.matched;
  } else {
    state = AccountMatchState.mismatched;
  }

  print('[AUTH-HANDSHAKE] Mobile UID: $myUid');
  print('[AUTH-HANDSHAKE] Desktop UID: $desktopUid');
  print('[AUTH-HANDSHAKE] Match state: $state');
  print('[AUTH-STATE] accountMatchStateProvider calculated: $state');
  if (state != AccountMatchState.checking && desktopAuth != null) {
    print('[AUTH-STATE] Desktop auth state provider UPDATED');
  }

  return state;
});
