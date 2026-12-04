import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'data/budget_repository.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final themeMode = await AppSettings.loadThemeMode();
  final systemColors = await AppSettings.loadSystemColorsEnabled() ?? false;

  try {
    final database = await AppDatabase.open();
    runApp(
      MyPocketApp(
        repository: BudgetRepository(database.db),
        initialThemeMode: themeMode,
        initialSystemColors: systemColors,
      ),
    );
  } catch (error) {
    runApp(StartupErrorApp(error: error));
  }
}

/// Shown when the database cannot be opened, instead of crashing.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Pocket',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.storage_outlined, size: 64),
                const SizedBox(height: 12),
                const Text(
                  'Database tidak dapat dibuka',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
