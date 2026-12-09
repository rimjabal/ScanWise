import 'dart:async';
import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';
import '../models/score_result.dart';
import 'cloud_sync_service.dart';
import 'supabase_service.dart';

/// One card of the History or Favorites screen.
class SavedProduct {
  final Product product;
  final int score;
  final DateTime date;
  final bool isPhoto; // ingredient photo (no barcode, can't be reopened)
  final int? localId; // id in the local "scans" table (history only)

  const SavedProduct(
    this.product,
    this.score,
    this.date, {
    this.isPhoto = false,
    this.localId,
  });

  /// Unique key for the lists.
  String get key => isPhoto ? 'photo-$localId' : product.barcode;
}

/// History and favorites: "local first, then cloud".
///
///  1. Every change is written to the local SQLite database (sqflite)
///     right away, with `synced = 0`. It works even without internet.
///  2. Then [sync] sends the pending rows to Supabase and marks them
///     `synced = 1`. Deleted rows are only flagged `deleted = 1` until
///     Supabase confirms the delete.
///  3. When online, [sync] also downloads the rows created on another phone.
///
/// The local copy also keeps the full product JSON, so a product scanned
/// before can be opened offline.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  Database? _db;

  /// Rows always belong to the logged-in user (several accounts can share
  /// a phone).
  String get _uid => SupabaseService.userId ?? '';

  Future<Database> get _database async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), 'scanwise.db'),
      version: 2,
      onCreate: (db, version) => _createTables(db),
      // Version 1 had local-only tables: replace them by the new ones.
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.execute('DROP TABLE IF EXISTS history');
        await db.execute('DROP TABLE IF EXISTS favorites');
        await _createTables(db);
      },
    );
    return _db!;
  }

  Future<void> _createTables(Database db) async {
    // Same columns as the Supabase tables + a few local ones:
    // remote_id (id in Supabase), product_json, synced, deleted.
    await db.execute('''
      CREATE TABLE scans (
        local_id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        remote_id TEXT,
        barcode TEXT,
        product_name TEXT NOT NULL,
        brand TEXT,
        image_url TEXT,
        category TEXT,
        general_score INTEGER NOT NULL,
        personal_score INTEGER NOT NULL,
        source TEXT NOT NULL,
        product_json TEXT,
        created_at INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE favorites (
        user_id TEXT NOT NULL,
        barcode TEXT NOT NULL,
        product_name TEXT NOT NULL,
        image_url TEXT,
        score INTEGER NOT NULL,
        product_json TEXT,
        created_at INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, barcode)
      )''');
  }

  /// Sends pending changes to Supabase and downloads new rows.
  /// Does nothing (no error) when offline.
  Future<void> sync() async => CloudSyncService.sync(await _database, _uid);

  // ------------------------------------------------------------ history

  /// Saves a barcode scan.
  Future<void> addScan(Product product, ScoreResult score) async {
    final db = await _database;
    await db.insert('scans', {
      'user_id': _uid,
      'barcode': product.barcode,
      'product_name': product.name,
      'brand': product.brand,
      'image_url': product.imageUrl,
      'category': product.categoryName,
      'general_score': score.general,
      'personal_score': score.personal,
      'source': 'barcode',
      'product_json': jsonEncode(product.toJson()),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    unawaited(sync()); // upload in the background
  }

  /// Saves an ingredient-photo analysis (no barcode).
  Future<void> addPhotoScan(String name, int general, int personal) async {
    final db = await _database;
    await db.insert('scans', {
      'user_id': _uid,
      'product_name': name,
      'general_score': general,
      'personal_score': personal,
      'source': 'photo',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    unawaited(sync());
  }

  /// History, newest first, one card per product.
  /// [refresh] = sync with Supabase first (skipped silently when offline).
  Future<List<SavedProduct>> getHistory({bool refresh = true}) async {
    if (refresh) await sync();
    final db = await _database;
    final rows = await db.query(
      'scans',
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [_uid],
      orderBy: 'created_at DESC',
    );

    final seen = <String>{};
    final items = <SavedProduct>[];
    for (final row in rows) {
      final barcode = row['barcode'] as String?;
      // A product scanned 3 times appears once (the latest scan).
      if (barcode != null && !seen.add(barcode)) continue;
      items.add(
        SavedProduct(
          _productFromRow(row),
          row['general_score'] as int,
          DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
          isPhoto: row['source'] == 'photo',
          localId: row['local_id'] as int,
        ),
      );
    }
    return items;
  }

  /// Deletes a history card (all the scans of that product).
  Future<void> deleteScan(SavedProduct item) async {
    final db = await _database;
    if (item.isPhoto) {
      await db.update(
        'scans',
        {'deleted': 1},
        where: 'local_id = ?',
        whereArgs: [item.localId],
      );
    } else {
      await db.update(
        'scans',
        {'deleted': 1},
        where: 'user_id = ? AND barcode = ?',
        whereArgs: [_uid, item.product.barcode],
      );
    }
    unawaited(sync());
  }

  Future<void> clearHistory() async {
    final db = await _database;
    await db.update(
      'scans',
      {'deleted': 1},
      where: 'user_id = ?',
      whereArgs: [_uid],
    );
    unawaited(sync());
  }

  /// Offline mode: the full product saved the last time we scanned it.
  Future<Product?> getCachedProduct(String barcode) async {
    final db = await _database;
    for (final table in ['scans', 'favorites']) {
      final rows = await db.query(
        table,
        columns: ['product_json'],
        where: 'user_id = ? AND barcode = ? AND product_json IS NOT NULL',
        whereArgs: [_uid, barcode],
        orderBy: 'created_at DESC',
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return Product.fromJson(
          jsonDecode(rows.first['product_json'] as String),
        );
      }
    }
    return null;
  }

  // ---------------------------------------------------------- favorites

  Future<List<SavedProduct>> getFavorites({bool refresh = true}) async {
    if (refresh) await sync();
    final db = await _database;
    final rows = await db.query(
      'favorites',
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [_uid],
      orderBy: 'created_at DESC',
    );
    return [
      for (final row in rows)
        SavedProduct(
          _productFromRow(row),
          row['score'] as int,
          DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
        ),
    ];
  }

  Future<bool> isFavorite(String barcode) async {
    final db = await _database;
    final rows = await db.query(
      'favorites',
      where: 'user_id = ? AND barcode = ? AND deleted = 0',
      whereArgs: [_uid, barcode],
    );
    return rows.isNotEmpty;
  }

  /// Adds or removes a favorite. Returns the new state (true = favorite).
  Future<bool> toggleFavorite(Product product, int score) async {
    if (await isFavorite(product.barcode)) {
      await removeFavorite(product.barcode);
      return false;
    }
    final db = await _database;
    await db.insert(
      'favorites',
      {
        'user_id': _uid,
        'barcode': product.barcode,
        'product_name': product.name,
        'image_url': product.imageUrl,
        'score': score,
        'product_json': jsonEncode(product.toJson()),
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'synced': 0,
        'deleted': 0,
      },
      // A favorite removed earlier (deleted = 1) is simply replaced.
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    unawaited(sync());
    return true;
  }

  Future<void> removeFavorite(String barcode) async {
    final db = await _database;
    await db.update(
      'favorites',
      {'deleted': 1, 'synced': 0},
      where: 'user_id = ? AND barcode = ?',
      whereArgs: [_uid, barcode],
    );
    unawaited(sync());
  }

  // ------------------------------------------------------------ helpers

  /// Full product if we have its JSON, else a small one from the columns
  /// (rows downloaded from Supabase only have name, brand and image).
  Product _productFromRow(Map<String, Object?> row) {
    final json = row['product_json'] as String?;
    if (json != null) return Product.fromJson(jsonDecode(json));
    return Product(
      barcode: (row['barcode'] as String?) ?? '',
      name: (row['product_name'] as String?) ?? '',
      brand: (row['brand'] as String?) ?? '',
      imageUrl: row['image_url'] as String?,
    );
  }
}
