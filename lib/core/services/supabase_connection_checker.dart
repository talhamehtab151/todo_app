import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum ConnectionStatus { connected, invalidKey, unreachable, unexpected }

class ConnectionCheckResult extends Equatable {
  const ConnectionCheckResult(this.status, this.message);

  final ConnectionStatus status;
  final String message;

  bool get isConnected => status == ConnectionStatus.connected;

  @override
  List<Object?> get props => [status, message];
}

/// Phase 1 helper that proves the app can reach the Supabase project.
///
/// It sends a read request for a table that does not exist yet. A
/// "table not found" answer means the request reached Supabase's REST API
/// (PostgREST) and the publishable key was accepted, so the connection works.
/// This is replaced by the auth flow in Phase 2.
class SupabaseConnectionChecker {
  /// [probe] is the request to run. Tests pass a fake, and the app uses
  /// [SupabaseConnectionChecker.fromClient].
  SupabaseConnectionChecker(this._probe, {Duration? timeout})
    : _timeout = timeout ?? const Duration(seconds: 10);

  factory SupabaseConnectionChecker.fromClient(SupabaseClient client) {
    return SupabaseConnectionChecker(
      () => client.from(probeTable).select().limit(1),
    );
  }

  static const String probeTable = '_connection_probe';

  /// PostgREST error code for "table not found in the schema cache".
  static const String tableNotFoundCode = 'PGRST205';

  final Future<Object?> Function() _probe;
  final Duration _timeout;

  Future<ConnectionCheckResult> check() async {
    try {
      await _probe().timeout(_timeout);
      return const ConnectionCheckResult(
        ConnectionStatus.connected,
        'Connected to Supabase.',
      );
    } on PostgrestException catch (e) {
      return _fromPostgrestError(e);
    } on TimeoutException {
      return const ConnectionCheckResult(
        ConnectionStatus.unreachable,
        'Supabase did not respond in time. Check your internet connection.',
      );
    } catch (_) {
      // Any other error from the request is a network-level failure:
      // DNS lookup failed, no internet, or a wrong SUPABASE_URL.
      return const ConnectionCheckResult(
        ConnectionStatus.unreachable,
        'Could not reach Supabase. Check SUPABASE_URL and your internet '
        'connection.',
      );
    }
  }

  ConnectionCheckResult _fromPostgrestError(PostgrestException e) {
    if (e.code == tableNotFoundCode || e.code == '404') {
      return const ConnectionCheckResult(
        ConnectionStatus.connected,
        'Connected to Supabase. The server answered and accepted your key.',
      );
    }

    final isAuthError =
        e.code == '401' ||
        e.code == '403' ||
        e.message.toLowerCase().contains('api key');
    if (isAuthError) {
      return const ConnectionCheckResult(
        ConnectionStatus.invalidKey,
        'Supabase rejected the key. Check SUPABASE_PUBLISHABLE_KEY in '
        'config/dev.json.',
      );
    }

    return ConnectionCheckResult(
      ConnectionStatus.unexpected,
      'Supabase answered with an unexpected error (code ${e.code ?? 'none'}).',
    );
  }
}
