import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/score_level.dart';
import '../routes.dart';
import '../services/profile_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'food_search_screen.dart';
import 'gym_screen.dart';
import '../widgets/effects/press_3d_button.dart';
import '../widgets/effects/tilt_card_stack.dart';
import '../widgets/manual_barcode_dialog.dart';
import '../widgets/product_tile.dart';
import '../widgets/section_title.dart';

/// Home: greeting, 3D hero, big Scan button and the recent scans.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<SavedProduct> _recent = []; // the 5 newest, listed under the button
  List<SavedProduct> _cards = []; // the 3D cards: up to 20 scans to swipe
  int _tab = 0; // selected bottom tab
  DateTime? _lastBack; // when Back was last pressed on the Scan tab

  @override
  void initState() {
    super.initState();
    _loadRecent(); // the phone's copy, shown at once
    _loadRecent(refresh: true); // then again once synced with Supabase
  }

  /// [refresh] = sync with Supabase first; otherwise read the local cache.
  Future<void> _loadRecent({bool refresh = false}) async {
    final history = await StorageService.instance.getHistory(refresh: refresh);
    if (!mounted) return;
    setState(() {
      _recent = history.take(5).toList();
      // Photos of ingredients have no product page to open.
      _cards = history.where((s) => !s.isPhoto).take(20).toList();
    });
  }

  /// Opens a screen, then refreshes the recent scans when we come back.
  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    _loadRecent();
  }

  /// Android Back button: from Food or Gym, go back to the Scan tab;
  /// on the Scan tab, press twice within 2 seconds to leave the app
  /// (one accidental press doesn't close it).
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    if (_tab != 0) {
      setState(() => _tab = 0);
      _loadRecent();
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    final t = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(t.pressBackAgainToExit),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _manualEntry() async {
    final code = await showManualBarcodeDialog(context);
    if (code != null) _open(AppRoutes.product, arguments: code);
  }

  /// Cards for the 3D hero: the scans (swipe for older ones), or examples
  /// for a new user.
  List<StackCardData> _heroCards(AppLocalizations t) {
    StackCardData card(int score, String name) =>
        StackCardData(score, levelLabel(t, ScoreLevel.fromScore(score)), name);

    if (_cards.isEmpty) {
      return [
        card(86, t.sampleYogurt),
        card(42, t.sampleBiscuits),
        card(12, t.sampleSoda),
      ];
    }
    return _cards.map((s) => card(s.score, s.product.name)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = ProfileService.instance.current?.name.split(' ').first ?? '';

    // Bottom tabs: 0 = Scan (this page), 1 = Food search, 2 = Gym.
    final titles = ['ScanWise', t.foodSearch, t.gym];
    final Widget body;
    if (_tab == 1) {
      body = const FoodSearchScreen(embedded: true);
    } else if (_tab == 2) {
      body = const GymScreen(embedded: true);
    } else {
      body = _scanTab(t, theme, name);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: _scaffold(t, titles, body),
    );
  }

  Widget _scaffold(AppLocalizations t, List<String> titles, Widget body) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[_tab])),
      drawer: const AppDrawer(),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 0) _loadRecent(); // refresh when coming back
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.qr_code_scanner),
            label: t.scan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_outlined),
            label: t.foodTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center_outlined),
            label: t.gym,
          ),
        ],
      ),
    );
  }

  /// The original Home page: greeting, 3D hero, Scan button, recent scans.
  Widget _scanTab(AppLocalizations t, ThemeData theme, String name) {
    // Pull down to sync the recent scans with Supabase.
    return RefreshIndicator(
      onRefresh: () => _loadRecent(refresh: true),
      child: _scanList(t, theme, name),
    );
  }

  Widget _scanList(AppLocalizations t, ThemeData theme, String name) {
    return ListView(
      // always scrollable, so pull-to-refresh works on a short page too
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        Text(t.hello(name), style: theme.textTheme.displaySmall),
        const SizedBox(height: 8),
        Text(t.homeSubtitle, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 24),
        TiltCardStack(
          cards: _heroCards(t),
          // A tap opens the product of the front card (not the examples).
          onTap: _cards.isEmpty
              ? null
              : (i) => _open(
                  AppRoutes.product,
                  arguments: _cards[i].product.barcode,
                ),
        ),
        const SizedBox(height: 32),
        Press3DButton(
          color: theme.colorScheme.onSurface,
          baseColor: AppColors.excellent,
          onPressed: () => _open(AppRoutes.scanner),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.qr_code_scanner,
                color: theme.colorScheme.surface,
                size: 28,
              ),
              const SizedBox(width: 14),
              Text(
                t.scanProduct,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.surface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Secondary actions as simple text links.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(onPressed: _manualEntry, child: Text(t.enterBarcode)),
            TextButton(
              onPressed: () => _open(AppRoutes.ingredientPhoto),
              child: Text(t.ingredientPhoto),
            ),
          ],
        ),
        // General nutrition chat (no product needed).
        OutlinedButton.icon(
          onPressed: () => _open(AppRoutes.chat),
          icon: const Icon(Icons.chat_bubble_outline),
          label: Text(t.askNutritionQuestion),
        ),
        SectionTitle(
          t.recentScans,
          trailing: _recent.isEmpty ? null : '${_recent.length}',
        ),
        if (_recent.isEmpty)
          Text(t.noScansYet, style: theme.textTheme.bodyMedium)
        else
          for (final item in _recent) ...[
            ProductTile(
              product: item.product,
              score: item.score,
              onTap: () =>
                  _open(AppRoutes.product, arguments: item.product.barcode),
            ),
            const Divider(),
          ],
        // The full history is also in the menu: a shortcut from here.
        if (_recent.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => _open(AppRoutes.history),
              child: Text(t.seeAllHistory),
            ),
          ),
      ],
    );
  }
}
