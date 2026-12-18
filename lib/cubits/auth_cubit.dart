import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  AuthCubit(this.api) : super(const AuthState(isChecking: true));

  /// Token dibaca dari tabel session SQLite lalu dicek ke GET /auth/me.
  /// Jika sedang offline, pengguna tetap login memakai data user SQLite.
  Future<void> checkLogin() async {
    final token = await api.getToken();
    if (token == null) {
      emit(const AuthState());
      return;
    }

    final savedUser = await api.db.getSessionUser();

    try {
      final user = await api.getMe();
      await api.db.updateSessionUser(user);
      emit(AuthState(user: user));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await api.removeToken();
        emit(AuthState(message: e.message, isError: true));
      } else {
        emit(AuthState(user: savedUser));
      }
    }
  }

  Future<bool> login(String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      final user = await api.login(email, password);
      emit(AuthState(user: user, message: 'Login berhasil. Halo, ${user.name}!'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      await api.register(name, email, password);
      emit(const AuthState(message: 'Registrasi berhasil, silakan login'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<void> logout() async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      await api.logout();
    } on ApiException {
      // Sesi lokal tetap sudah dihapus oleh ApiService
    }
    emit(const AuthState(message: 'Logout berhasil. Sampai jumpa'));
  }
}
