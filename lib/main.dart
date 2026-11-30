import 'package:flutter/material.dart';

import 'app/app.dart';
import 'injection_container.dart';

Future<void> main() async {
  // Required before calling plugins (Supabase uses device storage) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  await initDependencies();

  runApp(const TodoApp());
}
