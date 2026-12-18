import '../models/book.dart';

class BookState {
  final List<Book> books;
  final bool isLoading;
  final bool isSaving;
  final bool isSyncing;
  final bool isOffline;
  final DateTime? lastSync;
  final String? errorText;
  final String? message;
  final bool isError;

  const BookState({
    this.books = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isSyncing = false,
    this.isOffline = false,
    this.lastSync,
    this.errorText,
    this.message,
    this.isError = false,
  });

  BookState copyWith({
    List<Book>? books,
    bool isLoading = false,
    bool isSaving = false,
    bool isSyncing = false,
    bool? isOffline,
    DateTime? lastSync,
    String? errorText,
    String? message,
    bool isError = false,
  }) {
    return BookState(
      books: books ?? this.books,
      isLoading: isLoading,
      isSaving: isSaving,
      isSyncing: isSyncing,
      isOffline: isOffline ?? this.isOffline,
      lastSync: lastSync ?? this.lastSync,
      errorText: errorText,
      message: message,
      isError: isError,
    );
  }
}
