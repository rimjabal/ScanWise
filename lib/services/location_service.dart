import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// A supermarket found near the user.
class Store {
  final String name;
  final String? chain; // "Marjane", "Carrefour", "BIM", "Aswak Assalam" or null
  final LatLng point;
  final double distanceMeters;

  const Store({
    required this.name,
    required this.chain,
    required this.point,
    required this.distanceMeters,
  });
}

/// GPS position (geolocator) + nearby stores from OpenStreetMap.
class LocationService {
  /// Casablanca: used when GPS is off or refused.
  static final defaultCenter = LatLng(33.5731, -7.5898);

  /// The 4 Moroccan chains we highlight, and the words that identify them.
  static const chains = {
    'Marjane': ['marjane'],
    'Carrefour': ['carrefour'],
    'BIM': ['bim'],
    'Aswak Assalam': ['aswak', 'assalam'],
  };

  /// Asks for permission if needed, then returns the position (or null).
  static Future<LatLng?> getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(position.latitude, position.longitude);
  }

  static const _userAgent = {
    'User-Agent': 'ScanWise/1.0 (university lab project)',
  };

  /// Supermarkets within about 6 km (OpenStreetMap data, no key).
  /// Moroccan chains first, then the closest.
  ///
  /// The public Overpass servers are sometimes overloaded, so:
  ///  1. we try Overpass (the most complete source),
  ///  2. if it fails: Nominatim ("supermarket" near me) + Photon (one
  ///     search per chain: Marjane, Carrefour, BIM, Aswak Assalam),
  ///  3. if everything fails we throw: the screen shows "couldn't load"
  ///     (not "no supermarket", which would be wrong).
  static Future<List<Store>> nearbyStores(LatLng me) async {
    var places = <_Place>[];
    try {
      places = await _fromOverpass(me);
    } catch (_) {
      // Overpass busy: use the two other OpenStreetMap services together.
      final results = await Future.wait([
        _safe(_fromNominatim(me)),
        for (final chain in chains.keys) _safe(_fromPhoton(me, chain)),
      ]);
      if (results.every((r) => r == null)) {
        throw Exception('All store services are unavailable');
      }
      places = results.whereType<List<_Place>>().expand((r) => r).toList();
    }

    // Same store found twice (by 2 services)? Keep one: same name and
    // less than 50 m apart.
    final stores = <Store>[];
    for (final place in places) {
      final distance = Geolocator.distanceBetween(
        me.latitude,
        me.longitude,
        place.point.latitude,
        place.point.longitude,
      );
      if (distance > 7000) continue; // Photon can return far away places
      final duplicate = stores.any(
        (s) =>
            s.name.toLowerCase() == place.name.toLowerCase() &&
            Geolocator.distanceBetween(
                  s.point.latitude,
                  s.point.longitude,
                  place.point.latitude,
                  place.point.longitude,
                ) <
                50,
      );
      if (duplicate) continue;
      stores.add(
        Store(
          name: place.name,
          chain: _chainOf(place.name),
          point: place.point,
          distanceMeters: distance,
        ),
      );
    }

    stores.sort((a, b) {
      // Known chains first, then by distance.
      final aIsChain = a.chain != null;
      final bIsChain = b.chain != null;
      if (aIsChain != bIsChain) return aIsChain ? -1 : 1;
      return a.distanceMeters.compareTo(b.distanceMeters);
    });
    return stores.take(40).toList();
  }

  /// Runs a request and returns null instead of throwing.
  static Future<List<_Place>?> _safe(Future<List<_Place>> request) async {
    try {
      return await request;
    } catch (_) {
      return null;
    }
  }

  /// A box of about ±6 km around me: "minLon,minLat,maxLon,maxLat".
  static String _box(LatLng me) {
    const d = 0.055; // degrees ≈ 6 km
    return '${me.longitude - d},${me.latitude - d},'
        '${me.longitude + d},${me.latitude + d}';
  }

  /// 1. Overpass: every node/way tagged shop=supermarket|hypermarket.
  static Future<List<_Place>> _fromOverpass(LatLng me) async {
    final query =
        '''
[out:json][timeout:15];
nwr["shop"~"^(supermarket|hypermarket)\$"](around:6000,${me.latitude},${me.longitude});
out center 80;''';
    final response = await http
        .post(
          Uri.parse('https://overpass-api.de/api/interpreter'),
          headers: _userAgent,
          body: {'data': query},
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Overpass HTTP ${response.statusCode}');
    }
    final elements =
        jsonDecode(utf8.decode(response.bodyBytes))['elements'] as List;
    return [
      for (final e in elements)
        // Nodes have lat/lon; buildings (ways) have a "center".
        if ((e['lat'] ?? e['center']?['lat']) != null &&
            (e['tags']?['name'] ?? e['tags']?['brand']) != null)
          _Place(
            (e['tags']['name'] ?? e['tags']['brand']).toString(),
            LatLng(
              ((e['lat'] ?? e['center']['lat']) as num).toDouble(),
              ((e['lon'] ?? e['center']['lon']) as num).toDouble(),
            ),
          ),
    ];
  }

  /// 2a. Nominatim: places called "supermarket" inside the box.
  static Future<List<_Place>> _fromNominatim(LatLng me) async {
    final url = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': 'supermarket',
      'format': 'jsonv2',
      'viewbox': _box(me),
      'bounded': '1',
      'limit': '40',
    });
    final response = await http
        .get(url, headers: _userAgent)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Nominatim error');
    final list = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return [
      for (final x in list)
        if (x['category'] == 'shop' && (x['name'] ?? '') != '')
          _Place(
            x['name'] as String,
            LatLng(double.parse(x['lat']), double.parse(x['lon'])),
          ),
    ];
  }

  /// 2b. Photon (Komoot): shops called [chain] inside the box.
  static Future<List<_Place>> _fromPhoton(LatLng me, String chain) async {
    final url = Uri.https('photon.komoot.io', '/api/', {
      'q': chain,
      'lat': '${me.latitude}',
      'lon': '${me.longitude}',
      'bbox': _box(me),
      'osm_tag': 'shop',
      'limit': '30',
    });
    final response = await http
        .get(url, headers: _userAgent)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Photon error');
    final features =
        jsonDecode(utf8.decode(response.bodyBytes))['features'] as List;
    return [
      for (final f in features)
        if ((f['properties']['name'] ?? '') != '')
          _Place(
            f['properties']['name'] as String,
            // GeoJSON order is [longitude, latitude].
            LatLng(
              (f['geometry']['coordinates'][1] as num).toDouble(),
              (f['geometry']['coordinates'][0] as num).toDouble(),
            ),
          ),
    ];
  }

  static String? _chainOf(String text) {
    // "BİM" (Turkish dotted İ, used by the BIM chain) -> "bim".
    final lower = text.replaceAll('İ', 'I').toLowerCase();
    for (final entry in chains.entries) {
      // Whole words only: "bim" must not match "bimo".
      if (entry.value.any((w) => RegExp('\\b$w\\b').hasMatch(lower))) {
        return entry.key;
      }
    }
    return null;
  }
}

/// A shop found by one of the services, before we compute its distance.
class _Place {
  final String name;
  final LatLng point;
  const _Place(this.name, this.point);
}
