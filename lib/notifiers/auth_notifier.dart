import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/auth/admin_auth_service.dart';

class AuthState {
  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  final User? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null && user!.isActive;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static const String sessionStorageKey = 'admin_session';

  final AdminAuthService _authService = AdminAuthService();

  @override
  AuthState build() {
    final initialUser = ref.read(initialAuthUserProvider);
    return AuthState(user: initialUser);
  }

  static Future<User?> loadSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(sessionStorageKey);
      if (raw == null || raw.isEmpty) {
        return null;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        await prefs.remove(sessionStorageKey);
        return null;
      }

      final user = User.fromJson(Map<String, dynamic>.from(decoded));
      if (!user.isActive || user.adminId.isEmpty) {
        await prefs.remove(sessionStorageKey);
        return null;
      }

      return user;
    } catch (_) {
      return null;
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authService.login(
        email: email.trim(),
        password: password,
      );

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(sessionStorageKey, jsonEncode(user.toJson()));
      } catch (_) {}

      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } on AdminAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Login failed: $e',
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = const AuthState();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(sessionStorageKey);
    } catch (_) {}
  }
}
