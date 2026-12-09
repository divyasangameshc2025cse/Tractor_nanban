import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tractor_nanban/providers/app_provider.dart';
import 'package:tractor_nanban/screens/more/settings_screen.dart';
import 'package:tractor_nanban/services/database_service.dart';
import 'package:tractor_nanban/services/settings_service.dart';

void main() {
  sqfliteFfiInit();

  testWidgets('Settings GPay dialog tap input and Cancel does not throw _dependents.isEmpty',
      (tester) async {
    late DatabaseService db;
    late AppProvider provider;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      db = DatabaseService(
        customDbPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      provider = AppProvider(db: db, settings: SettingsService(prefs));
      await provider.initialize();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('GPay / UPI ID'));
    await tester.pumpAndSettle();

    // Tap into the first TextFormField inside the dialog
    await tester.tap(find.byType(TextFormField).first);
    await tester.pump();

    // Tap Cancel without making any changes
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Wait past delayed disposal
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async => db.close());
  });
}
