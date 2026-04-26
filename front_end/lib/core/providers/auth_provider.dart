import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  UserProfile? _profile;
  bool _isLoading = false;
  String? _error;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _profile != null;

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> checkAuth() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (loggedIn) await loadProfile();
    return loggedIn;
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final tokens = await ApiService.login(username, password);
      await AuthService.saveTokens(
        access: tokens['access'],
        refresh: tokens['refresh'],
      );
      await loadProfile();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Connection error. Is the server running?';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register(
    String username,
    String email,
    String password, {
    required DateTime dateOfBirth,
    required double weight,
    required String gender,
    double? height, // ✅ جديد
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiService.register(username, email, password);
      final success = await login(username, password);

      if (success) {
        final now = DateTime.now();
        int age = now.year - dateOfBirth.year;
        if (now.month < dateOfBirth.month ||
            (now.month == dateOfBirth.month &&
                now.day < dateOfBirth.day)) {
          age--;
        }

        await updateProfile({
          'age':    age,
          'weight': weight,
          'gender': gender,
          if (height != null) 'height': height, // ✅ جديد
        });
      }
      return success;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Connection error. Is the server running?';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadProfile() async {
    try {
      final data = await ApiService.getProfile();
      _profile = UserProfile.fromJson(data);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiService.updateProfile(data);
      await loadProfile();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await AuthService.clearTokens();
    _profile = null;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}