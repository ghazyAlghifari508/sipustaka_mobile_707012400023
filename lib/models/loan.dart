import 'book.dart';
import 'user.dart';

// ============================================================
// MODEL LOAN (PEMINJAMAN BUKU)
// ============================================================

class Loan {
  final int id;
  final int bookId;
  final int userId;
  final String tanggalPinjam;
  final String? tanggalKembali;
  final String status;
  final Book? book;
  final User? user;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.tanggalPinjam,
    this.tanggalKembali,
    required this.status,
    this.book,
    this.user,
    this.createdAt,
    this.updatedAt,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    final bookObj = json['book'];
    final userObj = json['user'];

    return Loan(
      id: int.parse(json['id'].toString()),
      bookId: int.parse(json['book_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      tanggalPinjam: json['tanggal_pinjam']?.toString() ?? '',
      tanggalKembali: json['tanggal_kembali']?.toString(),
      status: json['status']?.toString() ?? 'Dipinjam',
      book: bookObj is Map<String, dynamic> ? Book.fromJson(bookObj) : null,
      user: userObj is Map<String, dynamic> ? User.fromJson(userObj) : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')
          ?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '')
          ?.toLocal(),
    );
  }

  bool get isReturned => status == 'Dikembalikan';

  bool isMine(int? currentUserId) =>
      currentUserId != null && userId == currentUserId;
}
