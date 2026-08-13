// This is a basic Flutter widget test for the DeckFlow placeholder screen.
//
// WHY THIS FILE EXISTS:
// flutter create auto-generates a starter test file. Real automated
// tests for DeckFlow's actual features come in later milestones —
// this just keeps the test suite passing instead of broken, since a
// failing test file blocks CI/CD pipelines later and is generally bad
// hygiene to leave broken in a "production-quality" project.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deckflow_mobile/main.dart';
import 'package:deckflow_mobile/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('DeckFlow app renders without crashing', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Wrapped in ProviderScope with authStateProvider overridden to avoid
    // Firebase initialization exceptions during unit tests.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const DeckFlowApp(),
      ),
    );

    // Pump frames to process the immediate navigation microtasks and route guards
    await tester.pump();
    await tester.pump();

    // Advance virtual time to allow initial animation startup timers (e.g. from flutter_animate) to fire
    await tester.pump(const Duration(milliseconds: 50));

    // Verify the app name text appears on screen.
    expect(find.text('Welcome to DeckFlow'), findsOneWidget);
  });
}