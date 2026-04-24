import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../core/constants.dart';

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final ApiService _api;
  final StorageService _storage;

  AuthNotifier(this._api, this._storage) : super(const AsyncValue.loading()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final token = _storage.getString(AppConstants.tokenKey);
    if (token == null) {
      state = const AsyncValue.data(null);
      return;
    }
    try {
      final data = await _api.getMe();
      state = AsyncValue.data(UserModel.fromJson(data));
    } catch (e) {
      await _storage.remove(AppConstants.tokenKey);
      state = const AsyncValue.data(null);
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      state = const AsyncValue.loading();
      final data = await _api.login(email, password);
      final token = data['access_token'] as String;
      await _storage.setString(AppConstants.tokenKey, token);
      final userData = await _api.getMe();
      state = AsyncValue.data(UserModel.fromJson(userData));
      return null;
    } catch (e) {
      state = const AsyncValue.data(null);
      return e.toString();
    }
  }

  Future<String?> register(String email, String password,
      {String? displayName}) async {
    try {
      state = const AsyncValue.loading();
      final data =
          await _api.register(email, password, displayName: displayName);
      final token = data['access_token'] as String;
      await _storage.setString(AppConstants.tokenKey, token);
      final userData = await _api.getMe();
      state = AsyncValue.data(UserModel.fromJson(userData));
      return null;
    } catch (e) {
      state = const AsyncValue.data(null);
      return e.toString();
    }
  }

  Future<void> logout() async {
    await _storage.remove(AppConstants.tokenKey);
    state = const AsyncValue.data(null);
  }

  Future<String?> refresh() async {
    try {
      final data = await _api.getMe();
      state = AsyncValue.data(UserModel.fromJson(data));
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  return AuthNotifier(
      ref.watch(apiServiceProvider), ref.watch(storageServiceProvider));
});
