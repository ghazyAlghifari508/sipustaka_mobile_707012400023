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
      uploaderName: userObj is Map ? userObj['name']?.toString() : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')
          ?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '')
          ?.toLocal(),
    );
  }

  bool get hasCover => coverUrl != null && coverUrl!.isNotEmpty;

  /// Cache-busting URL agar sampul baru langsung tampil setelah diubah.
  String get imageUrl => '$coverUrl?v=${updatedAt?.millisecondsSinceEpoch}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'judul': judul,
      'penulis': penulis,
      'penerbit': penerbit,
      'tahun_terbit': tahunTerbit,
      'stok': stok,
      'cover_name': coverName,
      'cover_url': coverUrl,
      'uploader_name': uploaderName,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as int,
      userId: map['user_id'] as int?,
      judul: map['judul'] as String,
      penulis: map['penulis'] as String,
      penerbit: map['penerbit'] as String,
      tahunTerbit: map['tahun_terbit'] as int,
      stok: map['stok'] as int,
      coverName: map['cover_name'] as String?,
      coverUrl: map['cover_url'] as String?,
      uploaderName: map['uploader_name'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? ''),
    );
  }
}
