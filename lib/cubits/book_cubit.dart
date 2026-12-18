import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'book_state.dart';

class BookCubit extends Cubit<BookState> {
  final ApiService api;
  final LocalDb db;

  BookCubit(this.api, this.db) : super(const BookState());

  Future<void> loadBooks() async {
    if (state.books.isEmpty) {
      final cached = await db.getBooks();
      final lastSync = await db.getLastSync();
      emit(state.copyWith(
        books: cached,
        lastSync: lastSync,
        isLoading: cached.isEmpty,
      ));
    }

    await syncBooks();
  }

  Future<void> syncBooks({bool notify = false}) async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true, isLoading: state.isLoading));

    try {
      final books = await api.getBooks();
      final now = DateTime.now();

      await db.replaceBooks(books);
      await db.saveLastSync(now);

      emit(state.copyWith(
        books: books,
        isOffline: false,
        lastSync: now,
        message: notify ? 'Katalog SiPustaka berhasil disinkronkan' : null,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        isOffline: e.statusCode == 0,
        errorText: state.books.isEmpty ? e.message : null,
      ));
    }
  }

  Future<void> loadBookDetail(int id) async {
    try {
      final book = await api.getBook(id);
      await db.saveBook(book);
      emit(state.copyWith(books: _replaceBook(book), isOffline: false));
    } on ApiException catch (e) {
      if (e.statusCode == 0) {
        final cached = await db.getBook(id);
        emit(state.copyWith(
          books: cached == null ? state.books : _replaceBook(cached),
          isOffline: true,
        ));
        return;
      }
      if (e.statusCode == 404) {
        await db.deleteBook(id);
      }
      emit(state.copyWith(message: e.message, isError: true));
    }
  }

  Future<bool> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    emit(state.copyWith(isSaving: true));
    try {
      final newBook = await api.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );
      await db.saveBook(newBook);
      emit(state.copyWith(
        books: [newBook, ...state.books],
        message: 'Buku berhasil ditambahkan',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  Future<bool> updateBook({
    required int id,
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
    bool removeCover = false,
  }) async {
    emit(state.copyWith(isSaving: true));
    try {
      final updated = await api.updateBook(
        id: id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
        removeCover: removeCover,
      );
      await db.saveBook(updated);
      emit(state.copyWith(
        books: _replaceBook(updated),
        message: 'Data buku berhasil diperbarui',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  Future<bool> deleteBook(int id) async {
    emit(state.copyWith(isSaving: true));
    try {
      await api.deleteBook(id);
      await db.deleteBook(id);
      emit(state.copyWith(
        books: state.books.where((b) => b.id != id).toList(),
        message: 'Buku berhasil dihapus',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  void _emitError(ApiException e) {
    final offline = e.statusCode == 0;
    emit(state.copyWith(
      isOffline: offline ? true : null,
      message: offline
          ? 'Tidak ada koneksi. Perubahan data buku hanya bisa dilakukan saat online.'
          : e.message,
      isError: true,
    ));
  }

  List<Book> _replaceBook(Book updated) {
    return state.books.map((b) => b.id == updated.id ? updated : b).toList();
  }
}
