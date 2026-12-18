import '../models/loan.dart';

class LoanState {
  final List<Loan> loans;
  final bool isLoading;
  final bool isSaving;
  final bool isSyncing;
  final bool isOffline;
  final String? errorText;
  final String? message;
  final bool isError;

  const LoanState({
    this.loans = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isSyncing = false,
    this.isOffline = false,
    this.errorText,
    this.message,
    this.isError = false,
  });

  LoanState copyWith({
    List<Loan>? loans,
    bool isLoading = false,
    bool isSaving = false,
    bool isSyncing = false,
    bool? isOffline,
    String? errorText,
    String? message,
    bool isError = false,
  }) {
    return LoanState(
      loans: loans ?? this.loans,
      isLoading: isLoading,
      isSaving: isSaving,
      isSyncing: isSyncing,
      isOffline: isOffline ?? this.isOffline,
      errorText: errorText,
      message: message,
      isError: isError,
    );
  }
}
