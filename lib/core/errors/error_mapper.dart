import 'dart:async';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/result.dart';
import 'failures.dart';

/// Converts any exception thrown by the data layer into a user-safe [Failure].
///
/// This is the one place that knows about Supabase error formats, so error
/// handling stays consistent across every repository.
abstract final class ErrorMapper {
  static Failure map(Object error, [StackTrace? stackTrace]) {
    // Keep the technical details in the debug log, never in the UI.
    developer.log(
      'Mapped error: $error',
      name: 'ErrorMapper',
      error: error,
      stackTrace: stackTrace,
    );

    return switch (error) {
      AuthRetryableFetchException() => const NetworkFailure(),
      AuthException() => _fromAuth(error),
      PostgrestException() => _fromPostgrest(error),
      TimeoutException() => const NetworkFailure(
        'The request timed out. Please try again.',
      ),
      _ when _looksLikeNetworkError(error) => const NetworkFailure(),
      _ => const UnexpectedFailure(),
    };
  }

  /// Runs [action] and wraps the outcome in a [Result].
  static Future<Result<T>> guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } catch (error, stackTrace) {
      return Err(map(error, stackTrace));
    }
  }

  static Failure _fromAuth(AuthException e) {
    final code = e.code ?? '';
    final message = e.message.toLowerCase();

    if (code == 'invalid_credentials' ||
        message.contains('invalid login credentials')) {
      return const AuthFailure('Incorrect email or password.');
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        message.contains('already registered')) {
      return const AuthFailure('An account with this email already exists.');
    }
    if (code == 'email_not_confirmed' ||
        message.contains('email not confirmed')) {
      return const AuthFailure(
        'Please confirm your email first. Check your inbox for the link.',
      );
    }
    if (code == 'weak_password' || message.contains('password should be')) {
      return const AuthFailure(
        'Password is too weak. Use at least 8 characters with letters and numbers.',
      );
    }
    if (code == 'same_password') {
      return const AuthFailure(
        'New password must be different from the old one.',
      );
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        e.statusCode == '429') {
      return const AuthFailure(
        'Too many attempts. Please wait a minute and try again.',
      );
    }
    if (code == 'session_not_found' || code == 'refresh_token_not_found') {
      return const AuthFailure('Your session expired. Please log in again.');
    }
    if (code == 'validation_failed' || message.contains('invalid email')) {
      return const AuthFailure('Please enter a valid email address.');
    }
    return const AuthFailure('Authentication failed. Please try again.');
  }

  static Failure _fromPostgrest(PostgrestException e) {
    switch (e.code) {
      // No rows returned by .single()
      case 'PGRST116':
        return const NotFoundFailure();
      // insufficient_privilege / RLS violation
      case '42501':
        return const PermissionFailure();
      // check_violation, not_null_violation, string too long
      case '23514' || '23502' || '22001':
        return const ValidationFailure(
          'Some of the information is invalid. Please review and try again.',
        );
      // foreign_key_violation
      case '23503':
        return const ValidationFailure('A related record could not be found.');
      // JWT expired / invalid
      case 'PGRST301' || 'PGRST303' || '401':
        return const AuthFailure('Your session expired. Please log in again.');
      default:
        return const ServerFailure();
    }
  }

  static bool _looksLikeNetworkError(Object error) {
    // package:http's ClientException, dart:io's SocketException and browser
    // XMLHttpRequest errors are not importable on every platform, so we check
    // the type name and message instead.
    final text = '${error.runtimeType} $error';
    return text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Failed host lookup') ||
        text.contains('XMLHttpRequest') ||
        text.contains('Connection refused') ||
        text.contains('Network is unreachable');
  }
}
