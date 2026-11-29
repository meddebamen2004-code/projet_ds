import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Ouvre la base SQLite locale (fichier servicebooking.db).
/// - Au tout premier lancement, on copie le fichier modèle créé avec DB Browser
///   (dossier assets) vers le dossier des bases du téléphone.
/// - Ensuite, on crée les tables manquantes (services, réservations...).
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const _dbName = 'servicebooking.db';
  static const _assetPath = 'assets/database/servicebooking.db';

  /// On passe de la version 1 à 2 : cela déclenche la création des nouvelles tables.
  static const _dbVersion = 2;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);

    // Premier lancement : copie du modèle depuis les assets.
    if (!await databaseExists(path)) {
      await Directory(dirname(path)).create(recursive: true);
      final data = await rootBundle.load(_assetPath);
      await File(path).writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) => _createTables(db),
      onUpgrade: (db, oldVersion, newVersion) => _createTables(db),
    );
  }

  /// "IF NOT EXISTS" : on peut appeler cette méthode plusieurs fois sans erreur.
  Future<void> _createTables(Database db) async {
    // Utilisateurs (déjà présente dans le modèle DB Browser)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('client', 'pro')),
        created_at TEXT NOT NULL
      )
    ''');

    // Services proposés par les professionnels
    await db.execute('''
      CREATE TABLE IF NOT EXISTS services (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pro_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        price REAL NOT NULL,
        duration INTEGER NOT NULL,
        image_path TEXT,
        is_featured INTEGER NOT NULL DEFAULT 0,
        rating REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (pro_id) REFERENCES users(id)
      )
    ''');

    // Réservations des clients (date = 2026-11-05, time = 11:00)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        service_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        total REAL NOT NULL,
        coupon_code TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (service_id) REFERENCES services(id)
      )
    ''');

    // Codes promo créés par les professionnels
    await db.execute('''
      CREATE TABLE IF NOT EXISTS coupons (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pro_id INTEGER NOT NULL,
        code TEXT NOT NULL UNIQUE,
        percent INTEGER NOT NULL,
        expires_at TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (pro_id) REFERENCES users(id)
      )
    ''');

    // Disponibilités : une plage horaire par jour (weekday : 1 = lundi ... 7 = dimanche)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS availabilities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pro_id INTEGER NOT NULL,
        weekday INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        UNIQUE (pro_id, weekday),
        FOREIGN KEY (pro_id) REFERENCES users(id)
      )
    ''');

    // Services favoris d'un client
    await db.execute('''
      CREATE TABLE IF NOT EXISTS favorites (
        user_id INTEGER NOT NULL,
        service_id INTEGER NOT NULL,
        PRIMARY KEY (user_id, service_id)
      )
    ''');
  }
}