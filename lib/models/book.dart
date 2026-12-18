// ============================================================
// MODEL BOOK (BUKU PERPUSTAKAAN)
// ============================================================

class Book {
  final int id;
  final int? userId;
  final String judul;
  final String penulis;
  final String penerbit;
  final int tahunTerbit;
  final int stok;
  final String? coverName;
  final String? coverUrl;
  final String? uploaderName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Book({
    required this.id,
    this.userId,
    required this.judul,
    required this.penulis,
    required this.penerbit,
    required this.tahunTerbit,
    required this.stok,
    this.coverName,
    this.coverUrl,
    this.uploaderName,
    this.createdAt,
    this.updatedAt,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'];
    return Book(
      id: int.parse(json['id'].toString()),
      userId: json['user_id'] != null
          ? int.tryParse(json['user_id'].toString())
          : null,
      judul: json['judul']?.toString() ?? '',
      penulis: json['penulis']?.toString() ?? '',
      penerbit: json['penerbit']?.toString() ?? '',
      tahunTerbit: int.tryParse(json['tahun_terbit'].toString()) ?? 0,
      stok: int.tryParse(json['stok'].toString()) ?? 0,
      coverName: json['cover_name']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      uploaderName:
          userObj is Map ? userObj['name']?.toString() : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')
          ?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '')
          ?.toLocal(),
    );
  }

  bool get hasCover => coverUrl != null && coverUrl!.isNotEmpty;

  /// Cache-busting URL agar sampul baru langsung tampil setelah diubah.
  String get imageUrl => '$coverUrl?v=${updatedAt?.millisecondsSinceEpoch}';
}
