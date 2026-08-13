/// App-wide constant values.
///
/// WHY THIS FILE EXISTS:
/// Hardcoding values like "8080" or "DeckFlow" directly inside widgets or
/// services makes them impossible to find and update consistently, and
/// gives future readers (including future-you) no context about what the
/// value means. Centralizing them here means:
///   1. One place to update if something changes (e.g. the WebSocket port).
///   2. Self-documenting code: `AppConstants.webSocketPort` tells you what
///      it is, where `8080` alone does not.
///
/// This class is never instantiated — all members are `static const`,
/// so you access them directly as `AppConstants.appName` without ever
/// writing `AppConstants()`.
class AppConstants {
  // Private constructor prevents anyone from accidentally doing
  // `AppConstants()` — this class is a pure namespace, not an object.
  AppConstants._();

  // ---------------------------------------------------------------------
  // App Identity
  // ---------------------------------------------------------------------

  /// Display name shown in app title bars, splash screens, etc.
  static const String appName = 'DeckFlow';

  /// Current app version. Update this manually with each release.
  static const String appVersion = '0.1.0';

  // ---------------------------------------------------------------------
  // Networking — WebSocket connection to the desktop agent
  // ---------------------------------------------------------------------

  /// The TCP port the Python desktop agent listens on by default.
  /// Must match the port configured in deckflow_agent's server config.
  static const int webSocketPort = 8765;

  /// How long (in seconds) the app waits for a connection attempt
  /// before giving up and showing a "couldn't connect" error.
  static const int connectionTimeoutSeconds = 5;

  /// How often (in seconds) the app sends a "ping" message to the desktop
  /// agent to confirm the connection is still alive. Without this, a
  /// dropped WiFi connection might not be noticed until the user tries
  /// to send a command and it silently fails.
  static const int heartbeatIntervalSeconds = 10;

  // ---------------------------------------------------------------------
  // UI / Animation timing
  // ---------------------------------------------------------------------

  /// Standard duration for most UI transitions (page changes, fades).
  /// Keeping this as one constant means every animation in the app
  /// feels consistent rather than each screen inventing its own timing.
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);

  /// Shorter duration for micro-interactions like button press feedback.
  static const Duration quickAnimationDuration = Duration(milliseconds: 150);

  // ---------------------------------------------------------------------
  // Local storage keys (used with SharedPreferences)
  // ---------------------------------------------------------------------

  /// Key under which the last-connected device's IP address is stored,
  /// so the app can attempt to reconnect automatically next launch.
  static const String prefKeyLastDeviceIp = 'last_device_ip';

  /// Key for storing the user's preferred theme mode (light/dark/system).
  static const String prefKeyThemeMode = 'theme_mode';
}
