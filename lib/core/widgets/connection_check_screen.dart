import 'package:flutter/material.dart';

import '../../injection_container.dart';
import '../services/supabase_connection_checker.dart';

/// Shows whether the app can reach Supabase (Settings → Backend connection).
class ConnectionCheckScreen extends StatefulWidget {
  const ConnectionCheckScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const ConnectionCheckScreen());

  @override
  State<ConnectionCheckScreen> createState() => _ConnectionCheckScreenState();
}

class _ConnectionCheckScreenState extends State<ConnectionCheckScreen> {
  late Future<ConnectionCheckResult> _result;

  @override
  void initState() {
    super.initState();
    _result = sl<SupabaseConnectionChecker>().check();
  }

  void _retry() {
    setState(() {
      _result = sl<SupabaseConnectionChecker>().check();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backend connection')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FutureBuilder<ConnectionCheckResult>(
            future: _result,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Checking Supabase connection...'),
                  ],
                );
              }
              return _ResultCard(result: snapshot.requireData, onRetry: _retry);
            },
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onRetry});

  final ConnectionCheckResult result;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ok = result.isConnected;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ok ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                size: 56,
                color: ok ? colors.primary : colors.error,
              ),
              const SizedBox(height: 16),
              Text(
                ok ? 'Connected to Supabase' : 'Connection failed',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(result.message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Check again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
