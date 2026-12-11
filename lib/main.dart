import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    // Automatic retries are off: every screen shows its own error with a
    // Retry button instead (core requirement 9).
    ProviderScope(retry: (_, _) => null, child: const ForkcastApp()),
  );
}
