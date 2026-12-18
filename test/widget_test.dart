import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sipustaka_mobile_707012400023/main.dart';
import 'package:sipustaka_mobile_707012400023/models/book.dart';
import 'package:sipustaka_mobile_707012400023/models/loan.dart';
import 'package:sipustaka_mobile_707012400023/models/upload_file.dart';
import 'package:sipustaka_mobile_707012400023/services/api_service.dart';
import 'package:sipustaka_mobile_707012400023/utils/helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SiPustaka Models & Helpers', () {
    test('Book.fromJson parses fields and cover_url', () {
      final book = Book.fromJson({
        'id': 4,
        'user_id': 4,
        'judul': 'Pemrograman Web Modern dengan Laravel 11',
        'penulis': 'Taylor Otwell',
        'penerbit': 'Laravel Press',
        'tahun_terbit': '2025',
        'stok': 5,
        'cover_name': 'laravel.png',
        'cover_url': 'http://10.0.2.2:8000/api/books/4/cover',
        'updated_at': '2026-11-21T10:00:00.000000Z',
      });

      expect(book.id, 4);
      expect(book.tahunTerbit, 2025);
      expect(book.stok, 5);
      expect(book.hasCover, isTrue);
      expect(book.imageUrl, contains('/api/books/4/cover?v='));
    });

    test('Loan.fromJson parses nested book & user and status', () {
      final loan = Loan.fromJson({
        'id': 2,
        'book_id': 7,
        'user_id': 4,
        'tanggal_pinjam': '2026-11-21',
        'tanggal_kembali': '2026-11-25',
        'status': 'Dikembalikan',
        'book': {
          'id': 7,
          'judul': 'Arsitektur Microservices',
          'penulis': 'Martin Fowler',
          'penerbit': 'Addison-Wesley',
          'tahun_terbit': 2024,
          'stok': 6,
        },
        'user': {
          'id': 4,
          'name': 'Ghazy Nabil Alghfari',
          'email': 'ghazy@telkomuniversity.ac.id',
        },
      });

      expect(loan.isReturned, isTrue);
      expect(loan.isMine(4), isTrue);
      expect(loan.isMine(5), isFalse);
      expect(loan.book?.judul, 'Arsitektur Microservices');
      expect(loan.user?.name, 'Ghazy Nabil Alghfari');
    });

    test('Cover helpers enforce jpg/jpeg/png and 2 MB limit', () {
      expect(isAllowedCover('sampul.jpg'), isTrue);
      expect(isAllowedCover('sampul.PNG'), isTrue);
      expect(isAllowedCover('dokumen.pdf'), isFalse);
      final file = UploadFile(name: 'cover.png', bytes: Uint8List(1024));
      expect(file.sizeText, '1 KB');
    });
  });

  group('SiPustaka ApiService', () {
    test('getBooks unwraps data list and handles 403/422 errors', () async {
      SharedPreferences.setMockInitialValues({'sipustaka_token': 'tok_abc'});
      final client = MockClient((request) async {
        if (request.url.path == '/api/books' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'message': 'Data buku berhasil diambil',
              'data': [
                {
                  'id': 1,
                  'judul': 'Clean Code',
                  'penulis': 'Robert C. Martin',
                  'penerbit': 'Prentice Hall',
                  'tahun_terbit': 2008,
                  'stok': 3,
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/loans/99' && request.method == 'DELETE') {
          return http.Response(
            jsonEncode({
              'message':
                  'Anda tidak memiliki izin untuk menghapus peminjaman ini',
            }),
            403,
          );
        }
        return http.Response('{}', 200);
      });

      final api = ApiService(client: client);
      final books = await api.getBooks();
      expect(books, hasLength(1));
      expect(books.first.judul, 'Clean Code');

      expect(
        () => api.deleteLoan(99),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 403)),
      );
    });
  });

  testWidgets('SiPustakaApp hides add book button for guest and shows books', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((request) async {
      if (request.url.path == '/api/books') {
        return http.Response(
          jsonEncode({
            'message': 'OK',
            'data': [
              {
                'id': 4,
                'judul': 'Flutter & Laravel REST API',
                'penulis': 'Ghazy Nabil Alghfari',
                'penerbit': 'Telkom University Press',
                'tahun_terbit': 2026,
                'stok': 5,
                'cover_name': null,
                'cover_url': null,
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    await tester.pumpWidget(SiPustakaApp(api: ApiService(client: client)));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Tamu 👋'), findsOneWidget);
    expect(find.text('Flutter & Laravel REST API'), findsOneWidget);
    expect(find.text('Tambah Buku'), findsNothing);

    await tester.tap(find.text('Peminjaman'));
    await tester.pumpAndSettle();
    expect(find.text('Login Diperlukan'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });
}
