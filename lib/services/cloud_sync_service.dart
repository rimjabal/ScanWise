import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

/// Copies the local history / favorites to Supabase and back.
/// Used by StorageService.sync(). Any error (offline…) just stops the sync:
/// the rows stay "not synced" and are sent next time.
class CloudSyncService {
  /// The sync in progress, if any. A second caller waits for it instead
  /// of starting another one: so a screen that asks for the history while
  /// the splash screen's sync is still running gets the downloaded rows.
  static Future<void>? _current;

  static SupabaseClient get _cloud => SupabaseService.client;

  static Future<void> sync(Database db, String uid) {
    if (!SupabaseService.isConfigured || uid.isEmpty) return Future.value();
    return _current ??= _run(db, uid).whenComplete(() => _current = null);
  }

  static Future<void> _run(Database db, String uid) async {
    try {
      await _pushScans(db, uid);
      await _pushFavorites(db, uid);
      await _pullScans(db, uid);
      await _pullFavorites(db, uid);
    } catch (_) {
      // Offline or server error: try again at the next sync.
    }
  }

  // ------------------------------------------------------------ upload

  static Future<void> _pushScans(Database db, String uid) async {
    // 1. New scans -> insert in Supabase, remember the id it gives us.
    final pending = await db.query(
      'scans',
      where: 'user_id = ? AND synced = 0 AND deleted = 0',
      whereArgs: [uid],
    );
    for (final row in pending) {
      final inserted = await _cloud
          .from('scans')
          .insert({
            'user_id': uid,
            'barcode': row['barcode'],
            'product_name': row['product_name'],
            'brand': row['brand'],
            'image_url': row['image_url'],
            'category': row['category'],
            'general_score': row['general_score'],
            'personal_score': row['personal_score'],
            'source': row['source'],
            'created_at': _toIso(row['created_at'] as int),
          })
          .select('id') // ask Supabase to return the new row's id
          .single();
      await db.update(
        'scans',
        {'remote_id': inserted['id'], 'synced': 1},
        where: 'local_id = ?',
        whereArgs: [row['local_id']],
      );
    }

    // 2. Deleted scans -> delete in Supabase, then for real on the phone.
    final deleted = await db.query(
      'scans',
      where: 'user_id = ? AND deleted = 1',
      whereArgs: [uid],
    );
    final remoteIds = deleted
        .map((r) => r['remote_id'])
        .whereType<String>()
        .toList();
    if (remoteIds.isNotEmpty) {
      await _cloud.from('scans').delete().inFilter('id', remoteIds);
    }
    await db.delete(
      'scans',
      where: 'user_id = ? AND deleted = 1',
      whereArgs: [uid],
    );
  }

  static Future<void> _pushFavorites(Database db, String uid) async {
    final pending = await db.query(
      'favorites',
      where: 'user_id = ? AND synced = 0 AND deleted = 0',
      whereArgs: [uid],
    );
    for (final row in pending) {
      // upsert = insert, or update if (user_id, barcode) already exists.
      await _cloud.from('favorites').upsert({
        'user_id': uid,
        'barcode': row['barcode'],
        'product_name': row['product_name'],
        'image_url': row['image_url'],
        'score': row['score'],
        'created_at': _toIso(row['created_at'] as int),
      }, onConflict: 'user_id,barcode');
      await db.update(
        'favorites',
        {'synced': 1},
        where: 'user_id = ? AND barcode = ?',
        whereArgs: [uid, row['barcode']],
      );
    }

    final deleted = await db.query(
      'favorites',
      where: 'user_id = ? AND deleted = 1',
      whereArgs: [uid],
    );
    final barcodes = deleted.map((r) => r['barcode'] as String).toList();
    if (barcodes.isNotEmpty) {
      await _cloud
          .from('favorites')
          .delete()
          .eq('user_id', uid)
          .inFilter('barcode', barcodes);
      await db.delete(
        'favorites',
        where: 'user_id = ? AND deleted = 1',
        whereArgs: [uid],
      );
    }
  }

  // ---------------------------------------------------------- download

  /// Adds the scans made on other phones (the ones we don't have yet).
  static Future<void> _pullScans(Database db, String uid) async {
    final rows = await _cloud
        .from('scans')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(200);
    final known = (await db.query(
      'scans',
      columns: ['remote_id'],
      where: 'user_id = ? AND remote_id IS NOT NULL',
      whereArgs: [uid],
    )).map((r) => r['remote_id']).toSet();

    final batch = db.batch();
    for (final row in rows) {
      if (known.contains(row['id'])) continue;
      batch.insert('scans', {
        'user_id': uid,
        'remote_id': row['id'],
        'barcode': row['barcode'],
        'product_name': row['product_name'],
        'brand': row['brand'],
        'image_url': row['image_url'],
        'category': row['category'],
        'general_score': row['general_score'],
        'personal_score': row['personal_score'],
        'source': row['source'],
        'created_at': _fromIso(row['created_at'] as String),
        'synced': 1,
      });
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _pullFavorites(Database db, String uid) async {
    final rows = await _cloud.from('favorites').select().eq('user_id', uid);
    final batch = db.batch();
    for (final row in rows) {
      // "ignore": keep our local row if we already have this barcode.
      batch.insert('favorites', {
        'user_id': uid,
        'barcode': row['barcode'],
        'product_name': row['product_name'],
        'image_url': row['image_url'],
        'score': row['score'],
        'created_at': _fromIso(row['created_at'] as String),
        'synced': 1,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  // Dates: milliseconds on the phone, ISO 8601 text in Supabase.
  static String _toIso(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis).toUtc().toIso8601String();

  static int _fromIso(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;
}
