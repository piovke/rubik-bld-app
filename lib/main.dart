import 'package:flutter/material.dart';

import 'ui/core/app_dependencies.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await AppDependencies.createDefault();
  runApp(BldTrainerApp(deps: deps));
}

class BldTrainerApp extends StatelessWidget {
  const BldTrainerApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: deps.settingsRepository,
      builder: (context, _) {
        final s = deps.settingsRepository.settings;
        return MaterialApp(
          title: 'BLD Trainer',
          debugShowCheckedModeBanner: false,
          locale: Locale(s.languageCode),
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: s.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: HomeScreen(deps: deps),
        );
      },
    );
  }
}
