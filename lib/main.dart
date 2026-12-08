import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_provider.dart';
import 'screens/main_shell.dart';
import 'services/database_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dbService = DatabaseService();
  final settingsService = SettingsService();
  final appProvider = AppProvider(db: dbService, settings: settingsService);
  await appProvider.initialize();

  runApp(
    ChangeNotifierProvider<AppProvider>.value(
      value: appProvider,
      child: const TractorNanbanApp(),
    ),
  );
}

class TractorNanbanApp extends StatelessWidget {
  const TractorNanbanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainShell(),
    );
  }
}
