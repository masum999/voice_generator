import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'core/app_theme.dart';
import 'core/constants.dart';
import 'presentation/router.dart';
import 'providers/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox<String>(AppConstants.settingsBox);
  runApp(const ProviderScope(child: VoiceGeneratorApp()));
}

class VoiceGeneratorApp extends ConsumerWidget {
  const VoiceGeneratorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.values[themeMode],
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
