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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book_id': bookId,
      'user_id': userId,
      'tanggal_pinjam': tanggalPinjam,
      'tanggal_kembali': tanggalKembali,
      'status': status,
      'book_judul': book?.judul,
      'book_penulis': book?.penulis,
      'user_name': user?.name,
      'user_email': user?.email,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  factory Loan.fromMap(Map<String, dynamic> map) {
    final bookJudul = map['book_judul'] as String?;
    final userName = map['user_name'] as String?;
    return Loan(
      id: map['id'] as int,
      bookId: map['book_id'] as int,
      userId: map['user_id'] as int,
      tanggalPinjam: map['tanggal_pinjam'] as String,
      tanggalKembali: map['tanggal_kembali'] as String?,
      status: map['status'] as String,
      book: bookJudul == null
          ? null
          : Book(
              id: map['book_id'] as int,
              judul: bookJudul,
              penulis: (map['book_penulis'] as String?) ?? '',
              penerbit: '',
              tahunTerbit: 0,
              stok: 0,
            ),
      user: userName == null
          ? null
          : User(
              id: map['user_id'] as int,
              name: userName,
              email: (map['user_email'] as String?) ?? '',
            ),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? ''),
    );
  }
}
