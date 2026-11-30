import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/services/supabase_connection_checker.dart';
import 'package:todo_app/core/widgets/connection_check_screen.dart';
import 'package:todo_app/injection_container.dart';

class MockConnectionChecker extends Mock implements SupabaseConnectionChecker {}

void main() {
  late MockConnectionChecker checker;

  setUp(() {
    checker = MockConnectionChecker();
    sl.registerSingleton<SupabaseConnectionChecker>(checker);
  });

  tearDown(() => sl.reset());

  Future<void> pumpScreen(WidgetTester tester) =>
      tester.pumpWidget(const MaterialApp(home: ConnectionCheckScreen()));

  testWidgets('shows a loader, then the success state', (tester) async {
    final completer = Completer<ConnectionCheckResult>();
    when(() => checker.check()).thenAnswer((_) => completer.future);

    await pumpScreen(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      const ConnectionCheckResult(ConnectionStatus.connected, 'All good.'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connected to Supabase'), findsOneWidget);
    expect(find.text('All good.'), findsOneWidget);
  });

  testWidgets('shows the error state and retries on tap', (tester) async {
    when(() => checker.check()).thenAnswer(
      (_) async => const ConnectionCheckResult(
        ConnectionStatus.invalidKey,
        'Supabase rejected the key.',
      ),
    );

    await pumpScreen(tester);
    await tester.pumpAndSettle();

    expect(find.text('Connection failed'), findsOneWidget);
    expect(find.text('Supabase rejected the key.'), findsOneWidget);

    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();

    verify(() => checker.check()).called(2);
  });
}
