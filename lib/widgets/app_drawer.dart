import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import 'avatar_picker.dart';

/// Side menu: DrawerHeader with the user avatar, then links to every screen.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ProfileService.instance.current;

    // Closes the drawer, then opens the screen.
    void open(String route) {
      Navigator.pop(context);
      Navigator.pushNamed(context, route);
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: theme.colorScheme.onSurface),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Tap to change the photo (Supabase Storage).
                const AvatarPicker(),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? '',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.surface,
                  ),
                ),
                Text(
                  user?.email ?? '',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.surface,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: Text(t.home),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.qr_code_scanner_outlined),
            title: Text(t.scan),
            onTap: () => open(AppRoutes.scanner),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(t.ingredientPhoto),
            onTap: () => open(AppRoutes.ingredientPhoto),
          ),
          ListTile(
            leading: const Icon(Icons.restaurant_outlined),
            title: Text(t.foodSearch),
            onTap: () => open(AppRoutes.foodSearch),
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: Text(t.askNutritionQuestion),
            onTap: () => open(AppRoutes.chat),
          ),
          ListTile(
            leading: const Icon(Icons.fitness_center_outlined),
            title: Text(t.gym),
            onTap: () => open(AppRoutes.gym),
          ),
          ListTile(
            leading: const Icon(Icons.history_outlined),
            title: Text(t.history),
            onTap: () => open(AppRoutes.history),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: Text(t.favorites),
            onTap: () => open(AppRoutes.favorites),
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(t.nearbyStores),
            onTap: () => open(AppRoutes.storesMap),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(t.settings),
            onTap: () => open(AppRoutes.settings),
          ),
          ListTile(
            leading: const Icon(Icons.logout_outlined),
            title: Text(t.logout),
            onTap: () async {
              await AuthService.instance.logout();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (r) => false,
              );
            },
          ),
          // Author credit at the bottom of the menu.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: Text(
              t.madeBy('Rim Jabal & Yassine Jaabouk'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
