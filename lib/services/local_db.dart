import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/loan.dart';
import '../models/user.dart';

// ============================================================
// DATABASE LOKAL SQLITE - SIPUSTAKA
// ============================================================
// Tabel: session, settings, books, loans.

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'sipustaka.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            login_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE books (
            id INTEGER PRIMARY KEY,
            user_id INTEGER,
            judul TEXT NOT NULL,
            penulis TEXT NOT NULL,
            penerbit TEXT NOT NULL,
            tahun_terbit INTEGER NOT NULL,
            stok INTEGER NOT NULL,
            cover_name TEXT,
            cover_url TEXT,
            uploader_name TEXT,
            created_at TEXT,
            updated_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE loans (
            id INTEGER PRIMARY KEY,
            book_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            tanggal_pinjam TEXT NOT NULL,
            tanggal_kembali TEXT,
            status TEXT NOT NULL,
            book_judul TEXT,
            book_penulis TEXT,
            user_name TEXT,
            user_email TEXT,
            created_at TEXT,
            updated_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ----------------------------------------------------------
  // 1. SESI LOGIN (tabel session)
  // ----------------------------------------------------------
  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert(
      'session',
      {
        'id': 1,
        'token': token,
        ...user.toMap(),
        'login_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : rows.first['token'] as String;
  }

  Future<User?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  Future<void> updateSessionUser(User user) async {
    final db = await database;
    await db.update('session', user.toMap(), where: 'id = 1');
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ----------------------------------------------------------
  // 2. PENGATURAN (tabel settings)
  // ----------------------------------------------------------
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSync() async {
    final value = await getSetting('last_sync');
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());

  // ----------------------------------------------------------
  // 3. CACHE BUKU (tabel books)
  // ----------------------------------------------------------
  Future<void> replaceBooks(List<Book> books) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('books');
      final batch = txn.batch();
      for (final book in books) {
        batch.insert('books', book.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveBook(Book book) async {
    final db = await database;
    await db.insert(
      'books',
      book.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Book>> getBooks() async {
    final db = await database;
    final rows = await db.query('books', orderBy: 'id DESC');
    return rows.map(Book.fromMap).toList();
  }

  Future<Book?> getBook(int id) async {
    final db = await database;
    final rows = await db.query('books', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Book.fromMap(rows.first);
  }

  Future<void> deleteBook(int id) async {
    final db = await database;
    await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }

  // ----------------------------------------------------------
  // 4. CACHE PEMINJAMAN (tabel loans)
  // ----------------------------------------------------------
  Future<void> replaceLoans(List<Loan> loans) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('loans');
      final batch = txn.batch();
      for (final loan in loans) {
        batch.insert('loans', loan.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveLoan(Loan loan) async {
    final db = await database;
    await db.insert(
      'loans',
      loan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Loan>> getLoans() async {
    final db = await database;
    final rows = await db.query('loans', orderBy: 'id DESC');
    return rows.map(Loan.fromMap).toList();
  }

  Future<void> deleteLoan(int id) async {
    final db = await database;
    await db.delete('loans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLoans() async {
    final db = await database;
    await db.delete('loans');
  }
}
