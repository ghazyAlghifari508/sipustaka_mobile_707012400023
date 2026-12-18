import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/loan.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import '../utils/helpers.dart';
import 'loan_state.dart';

class LoanCubit extends Cubit<LoanState> {
  final ApiService api;
  final LocalDb db;

  LoanCubit(this.api, this.db) : super(const LoanState());

  Future<void> loadLoans() async {
    if (state.loans.isEmpty) {
      final cached = await db.getLoans();
      emit(state.copyWith(
        loans: cached,
        isLoading: cached.isEmpty,
      ));
    }

    await syncLoans();
  }

  Future<void> syncLoans() async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true, isLoading: state.isLoading));

    try {
      final loans = await api.getLoans();
      await db.replaceLoans(loans);
      emit(state.copyWith(
        loans: loans,
        isOffline: false,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        isOffline: e.statusCode == 0,
        errorText: state.loans.isEmpty ? e.message : null,
      ));
    }
  }

  Future<bool> createLoan({
    required int bookId,
    required String tanggalPinjam,
    String? tanggalKembali,
  }) async {
    emit(state.copyWith(isSaving: true));
    try {
      final newLoan = await api.createLoan(
        bookId: bookId,
        tanggalPinjam: tanggalPinjam,
        tanggalKembali: tanggalKembali,
      );
      await db.saveLoan(newLoan);
      emit(state.copyWith(
        loans: [newLoan, ...state.loans],
        message: 'Buku berhasil dipinjam',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  Future<bool> returnLoan(int id) async {
    emit(state.copyWith(isSaving: true));
    try {
      final updated = await api.updateLoan(
        id: id,
        status: 'Dikembalikan',
        tanggalKembali: formatDateIso(DateTime.now()),
      );
      await db.saveLoan(updated);
      emit(state.copyWith(
        loans: _replaceLoan(updated),
        message: 'Buku berhasil dikembalikan',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  Future<bool> deleteLoan(int id) async {
    emit(state.copyWith(isSaving: true));
    try {
      await api.deleteLoan(id);
      await db.deleteLoan(id);
      emit(state.copyWith(
        loans: state.loans.where((l) => l.id != id).toList(),
        message: 'Data peminjaman berhasil dihapus',
      ));
      return true;
    } on ApiException catch (e) {
      _emitError(e);
      return false;
    }
  }

  Future<void> clearLoans() async {
    await db.clearLoans();
    emit(const LoanState());
  }

  void _emitError(ApiException e) {
    final offline = e.statusCode == 0;
    emit(state.copyWith(
      isOffline: offline ? true : null,
      message: offline
          ? 'Tidak ada koneksi. Transaksi peminjaman hanya bisa dilakukan saat online.'
          : e.message,
      isError: true,
    ));
  }

  List<Loan> _replaceLoan(Loan updated) {
    return state.loans.map((l) => l.id == updated.id ? updated : l).toList();
  }
}
