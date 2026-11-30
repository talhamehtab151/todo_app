import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:todo_app/core/services/supabase_connection_checker.dart';

void main() {
  SupabaseConnectionChecker checkerThatThrows(Object error) =>
      SupabaseConnectionChecker(() async => throw error);

  group('SupabaseConnectionChecker', () {
    test('reports connected when the probe succeeds', () async {
      final checker = SupabaseConnectionChecker(() async => <dynamic>[]);

      final result = await checker.check();

      expect(result.status, ConnectionStatus.connected);
    });

    test('reports connected when the probe table is not found', () async {
      final checker = checkerThatThrows(
        const PostgrestException(
          message: "Could not find the table 'public._connection_probe'",
          code: 'PGRST205',
        ),
      );

      final result = await checker.check();

      expect(result.status, ConnectionStatus.connected);
    });

    test('reports invalidKey when Supabase rejects the API key', () async {
      final checker = checkerThatThrows(
        const PostgrestException(message: 'Invalid API key', code: '401'),
      );

      final result = await checker.check();

      expect(result.status, ConnectionStatus.invalidKey);
    });

    test('reports unreachable on a network error', () async {
      final checker = checkerThatThrows(Exception('Failed host lookup'));

      final result = await checker.check();

      expect(result.status, ConnectionStatus.unreachable);
    });

    test('reports unreachable when the request times out', () async {
      final checker = SupabaseConnectionChecker(
        () => Completer<Object?>().future, // never completes
        timeout: const Duration(milliseconds: 10),
      );

      final result = await checker.check();

      expect(result.status, ConnectionStatus.unreachable);
    });

    test(
      'reports unexpected for other PostgREST errors without raw details',
      () async {
        final checker = checkerThatThrows(
          const PostgrestException(message: 'internal SQL detail', code: '500'),
        );

        final result = await checker.check();

        expect(result.status, ConnectionStatus.unexpected);
        expect(result.message, isNot(contains('internal SQL detail')));
      },
    );
  });
}
