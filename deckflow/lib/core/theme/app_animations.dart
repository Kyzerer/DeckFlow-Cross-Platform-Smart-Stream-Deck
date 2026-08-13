/// DeckFlow animation constants.
/// Consistent timing makes the app feel cohesive.
abstract class AppAnimations {
  // ── Durations ─────────────────────────────────────────────
  /// Instant feedback — button press scale.
  static const Duration instant = Duration(milliseconds: 100);

  /// Quick — tooltips, hover states.
  static const Duration quick = Duration(milliseconds: 150);

  /// Standard — most UI transitions.
  static const Duration standard = Duration(milliseconds: 250);

  /// Medium — page transitions, modals.
  static const Duration medium = Duration(milliseconds: 350);

  /// Slow — onboarding, splash.
  static const Duration slow = Duration(milliseconds: 500);

  /// Very slow — logo animations.
  static const Duration verySlow = Duration(milliseconds: 800);
}
