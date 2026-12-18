import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipustaka_mobile_707012400023/config/app_theme.dart';
import 'package:sipustaka_mobile_707012400023/cubits/auth_cubit.dart';
import 'package:sipustaka_mobile_707012400023/cubits/book_cubit.dart';
import 'package:sipustaka_mobile_707012400023/cubits/connectivity_cubit.dart';
import 'package:sipustaka_mobile_707012400023/cubits/loan_cubit.dart';
import 'package:sipustaka_mobile_707012400023/cubits/theme_cubit.dart';
import 'package:sipustaka_mobile_707012400023/models/book.dart';
import 'package:sipustaka_mobile_707012400023/models/loan.dart';
import 'package:sipustaka_mobile_707012400023/models/user.dart';
import 'package:sipustaka_mobile_707012400023/pages/home_page.dart';
import 'package:sipustaka_mobile_707012400023/services/api_service.dart';
import 'package:sipustaka_mobile_707012400023/services/local_db.dart';

class _FakeLocalDb implements LocalDb {
  String? _token;
  User? _user;
  final Map<String, String> _settings = {};
  List<Book> _books = [];
  List<Loan> _loans = [];

  @override
  Future<void> saveSession(String token, User user) async {
    _token = token;
    _user = user;
  }

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<User?> getSessionUser() async => _user;

  @override
  Future<void> updateSessionUser(User user) async => _user = user;

  @override
  Future<void> clearSession() async {
    _token = null;
    _user = null;
  }

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> saveSetting(String key, String value) async =>
      _settings[key] = value;

  @override
  Future<DateTime?> getLastSync() async {
    final v = _settings['last_sync'];
    return v == null ? null : DateTime.tryParse(v);
  }

  @override
  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());

  @override
  Future<void> replaceBooks(List<Book> books) async => _books = List.of(books);

  @override
  Future<void> saveBook(Book book) async {
    _books.removeWhere((b) => b.id == book.id);
    _books.insert(0, book);
  }

  @override
  Future<List<Book>> getBooks() async => _books;

  @override
  Future<Book?> getBook(int id) async =>
      _books.where((b) => b.id == id).firstOrNull;

  @override
  Future<void> deleteBook(int id) async =>
      _books.removeWhere((b) => b.id == id);

  @override
  Future<void> replaceLoans(List<Loan> loans) async => _loans = List.of(loans);

  @override
  Future<void> saveLoan(Loan loan) async {
    _loans.removeWhere((l) => l.id == loan.id);
    _loans.insert(0, loan);
  }

  @override
  Future<List<Loan>> getLoans() async => _loans;

  @override
  Future<void> deleteLoan(int id) async =>
      _loans.removeWhere((l) => l.id == id);

  @override
  Future<void> clearLoans() async => _loans.clear();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApiService extends ApiService {
  _FakeApiService({required LocalDb db}) : super(db: db);

  @override
  Future<List<Book>> getBooks() async => [
        Book(
          id: 1,
          userId: 1,
          judul: 'Pemrograman Flutter Offline',
          penulis: 'Ghazy Nabil Alghfari',
          penerbit: 'Telkom University Press',
          tahunTerbit: 2026,
          stok: 5,
        ),
      ];
}

void main() {
  test('Model User, Book, dan Loan mendukung fromJson, toMap, dan fromMap', () {
    final user = User.fromJson({
      'id': 1,
      'name': 'Ghazy Nabil Alghfari',
      'email': 'alghifarighazy508@gmail.com',
    });
    expect(User.fromMap(user.toMap()).name, 'Ghazy Nabil Alghfari');

    final book = Book.fromJson({
      'id': 7,
      'user_id': 1,
      'judul': 'Kota Cerdas Berkelanjutan',
      'penulis': 'Ghazy',
      'penerbit': 'FIT Telkom',
      'tahun_terbit': 2025,
      'stok': 4,
      'cover_name': 'cover.png',
      'cover_url': 'http://10.0.2.2:8000/api/books/7/cover',
    });
    final mappedBook = Book.fromMap(book.toMap());
    expect(mappedBook.judul, 'Kota Cerdas Berkelanjutan');
    expect(mappedBook.stok, 4);

    final loan = Loan.fromJson({
      'id': 3,
      'book_id': 7,
      'user_id': 1,
      'tanggal_pinjam': '2026-12-18',
      'status': 'Dipinjam',
      'book': {'id': 7, 'judul': 'Kota Cerdas Berkelanjutan', 'penulis': 'Ghazy', 'penerbit': 'FIT', 'tahun_terbit': 2025, 'stok': 4},
      'user': {'id': 1, 'name': 'Ghazy Nabil Alghfari', 'email': 'alghifarighazy508@gmail.com'},
    });
    final mappedLoan = Loan.fromMap(loan.toMap());
    expect(mappedLoan.book?.judul, 'Kota Cerdas Berkelanjutan');
    expect(mappedLoan.user?.name, 'Ghazy Nabil Alghfari');
  });

  testWidgets('SiPustaka HomePage menampilkan cache buku & toggle mode gelap',
      (WidgetTester tester) async {
    final fakeDb = _FakeLocalDb();
    final fakeApi = _FakeApiService(db: fakeDb);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit(fakeDb, ThemeMode.light)),
          BlocProvider(create: (_) => ConnectivityCubit()),
          BlocProvider(create: (_) => AuthCubit(fakeApi)..checkLogin()),
          BlocProvider(create: (_) => BookCubit(fakeApi, fakeDb)..loadBooks()),
          BlocProvider(create: (_) => LoanCubit(fakeApi, fakeDb)),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, mode) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: const HomePage(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pemrograman Flutter Offline'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
    expect(await fakeDb.getSetting('theme_mode'), 'dark');
  });
}
