import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'routes.dart';
import 'services/settings_service.dart';
import 'services/supabase_service.dart';
import 'theme.dart';

Future<void> main() async {
  // Needed before using plugins (shared_preferences, assets…) in main().
  WidgetsFlutterBinding.ensureInitialized();

  // Load the settings from .env (Supabase keys, AI server address). If
  // the AI server address is missing, AI features show "AI unavailable".
  await dotenv.load(fileName: '.env', isOptional: true);

  // Connect to Supabase (auth, database, storage). Also restores the
  // saved session, so a logged-in user stays logged in.
  await SupabaseService.init();

  await SettingsService.instance.load();

  runApp(const ScanWiseApp());
}

class ScanWiseApp extends StatelessWidget {
  const ScanWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    // Rebuild the whole app when the language, theme or motion setting changes.
    return ListenableBuilder(
      listenable: Listenable.merge([
        settings.locale,
        settings.themeMode,
        settings.reduceMotion,
      ]),
      builder: (context, _) {
        final arabic = settings.locale.value.languageCode == 'ar';
        return MaterialApp(
          title: 'ScanWise',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(arabic: arabic),
          darkTheme: AppTheme.dark(arabic: arabic),
          themeMode: settings.themeMode.value,
          // Localization: FR / EN / AR. Arabic switches the layout to RTL
          // automatically thanks to GlobalWidgetsLocalizations.
          locale: settings.locale.value,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        );
      },
    );
  }
}
