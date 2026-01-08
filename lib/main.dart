import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// import 'firebase_options.dart'; // Handled in Service
import 'providers/app_state.dart';
import 'services/storage_service.dart';
// import 'screens/home_screen.dart'; // Deprecated
import 'theme/app_theme.dart';
import 'widgets/animated_shell.dart';
import 'screens/login_screen.dart';
import 'screens/pending_approval_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase is initialized in AppState via FirebaseService
  final storageService = StorageService();
  await storageService.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const SportsMeetApp(),
    ),
  );
}

class SportsMeetApp extends StatelessWidget {
  const SportsMeetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Athletic Fiesta 2026',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system, // Or force ThemeMode.dark for that "Super UI" feel
      home: Consumer<AppState>(
        builder: (context, appState, child) {
          if (!appState.isLoggedIn) {
            return const LoginScreen();
          }
          if (appState.isApproved == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (appState.isApproved == false && !appState.isAdmin) {
            return const PendingApprovalScreen();
          }
          return const AnimatedShell();
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
