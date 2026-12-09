import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/app_localizations.dart';
import '../services/location_service.dart';
import '../theme.dart';

/// Map of nearby supermarkets (flutter_map + OpenStreetMap tiles, no key).
/// Marjane, Carrefour, BIM and Aswak Assalam are highlighted in green.
class StoresMapScreen extends StatefulWidget {
  const StoresMapScreen({super.key});

  @override
  State<StoresMapScreen> createState() => _StoresMapScreenState();
}

class _StoresMapScreenState extends State<StoresMapScreen> {
  final _map = MapController();
  LatLng? _me; // null = GPS unavailable
  List<Store> _stores = [];
  bool _loading = true;
  bool _networkError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _networkError = false;
    });
    LatLng? me;
    try {
      me = await LocationService.getPosition();
    } catch (_) {
      me = null;
    }
    final center = me ?? LocationService.defaultCenter;
    try {
      final stores = await LocationService.nearbyStores(center);
      if (!mounted) return;
      setState(() {
        _me = me;
        _stores = stores;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _me = me;
        _loading = false;
        _networkError = true;
      });
    }
    if (mounted) _map.move(center, 13);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.nearbyStores),
        actions: [
          IconButton(
            tooltip: t.retry,
            icon: const Icon(Icons.my_location_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: LocationService.defaultCenter,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.scanwise.scanwise',
                ),
                MarkerLayer(
                  markers: [
                    for (final s in _stores)
                      Marker(
                        point: s.point,
                        width: 28,
                        height: 28,
                        child: _StorePin(isChain: s.chain != null),
                      ),
                    if (_me != null)
                      Marker(
                        point: _me!,
                        width: 22,
                        height: 22,
                        child: const _MePin(),
                      ),
                  ],
                ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            flex: 2,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              children: [
                // GPS off -> we searched around Casablanca instead.
                if (!_loading && _me == null)
                  Text(t.gpsUnavailable, style: theme.textTheme.bodySmall),
                // All map services failed: say it, and offer to try again.
                if (_networkError) ...[
                  Text(t.storesUnavailable, style: theme.textTheme.bodyLarge),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.retry),
                    ),
                  ),
                ],
                if (!_loading && !_networkError && _stores.isEmpty)
                  Text(t.noStores, style: theme.textTheme.bodyMedium),
                for (final s in _stores) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _StorePin(isChain: s.chain != null),
                    title: Text(s.name),
                    subtitle: s.chain == null ? null : Text(s.chain!),
                    trailing: Text(
                      _distance(s.distanceMeters),
                      style: AppTheme.mono(size: 13),
                    ),
                    onTap: () => _map.move(s.point, 16),
                  ),
                  const Divider(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _distance(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';
}

/// Store marker: green square for the Moroccan chains, ink for others.
class _StorePin extends StatelessWidget {
  final bool isChain;
  const _StorePin({required this.isChain});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: isChain ? AppColors.excellent : AppColors.ink,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: const Icon(
        Icons.storefront_outlined,
        size: 14,
        color: Colors.white,
      ),
    );
  }
}

/// "You are here" marker.
class _MePin extends StatelessWidget {
  const _MePin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bad,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
    );
  }
}
