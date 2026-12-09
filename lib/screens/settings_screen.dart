import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../services/profile_service.dart';
import '../services/settings_service.dart';

/// Language, theme, reduce motion and "edit profile".
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService.instance;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      child: Text(text.toUpperCase(), style: theme.textTheme.labelSmall),
    );

    return Scaffold(
      appBar: AppBar(title: Text(t.settings)),
      body: ListView(
        children: [
          sectionTitle(t.language),
          // RadioGroup holds the selected value for all the RadioListTiles.
          RadioGroup<String>(
            groupValue: _settings.languageCode,
            onChanged: (code) async {
              await _settings.setLanguage(code!);
              // Also remembered in the Supabase profile (for other phones).
              await ProfileService.instance.saveLanguage(code);
              setState(() {});
            },
            child: const Column(
              children: [
                RadioListTile(value: 'fr', title: Text('Français')),
                RadioListTile(value: 'en', title: Text('English')),
                RadioListTile(value: 'ar', title: Text('العربية')),
              ],
            ),
          ),
          const Divider(),
          sectionTitle(t.theme),
          RadioGroup<ThemeMode>(
            groupValue: _settings.themeMode.value,
            onChanged: (mode) async {
              await _settings.setThemeMode(mode!);
              setState(() {});
            },
            child: Column(
              children: [
                RadioListTile(
                  value: ThemeMode.system,
                  title: Text(t.themeSystem),
                ),
                RadioListTile(
                  value: ThemeMode.light,
                  title: Text(t.themeLight),
                ),
                RadioListTile(value: ThemeMode.dark, title: Text(t.themeDark)),
              ],
            ),
          ),
          const Divider(),
          SwitchListTile(
            value: _settings.reduceMotion.value,
            title: Text(t.reduceMotion),
            subtitle: Text(t.reduceMotionHint),
            onChanged: (v) async {
              await _settings.setReduceMotion(v);
              setState(() {});
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.tune_outlined),
            title: Text(t.editProfile),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.profileSetup,
              arguments: true,
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
