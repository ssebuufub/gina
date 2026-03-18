import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'router.dart';
import 'theme.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(
      url: 'https://jxipwrmzjvxqmhhsmfln.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp4aXB3cm16anZ4cW1oaHNtZmxuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM4NTQxNDEsImV4cCI6MjA4OTQzMDE0MX0.vQ-j1PNQB0gxX5L9JlKeMIeSgdATYuRBSRfgc3wonlQ',
    );
    await NotificationService.initialize(null);

    // Check if user is logged in
    final prefs = await SharedPreferences.getInstance();
    final hasSession = prefs.containsKey('current_user_phone');

    runApp(ProviderScope(child: MyApp(isLoggedIn: hasSession)));
  } catch (e, stack) {
    // Print error to console and show fallback error UI
    debugPrint('Initialization error: $e\n$stack');
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Initialization failed: $e'),
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends ConsumerWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Gina',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      initialRoute: isLoggedIn ? '/home' : '/auth',
      onGenerateRoute: (settings) {
        return AppRouter.generateRoute(settings);
      },
    );
  }
}
