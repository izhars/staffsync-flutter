import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  User? _user;
  bool _isLoading = false;
  String? _error;
  String? _fcmToken;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get fcmToken => _fcmToken;

  /// Set FCM token
  void setFcmToken(String token) {
    _fcmToken = token;
    notifyListeners();
  }

  /// 🔹 Login with Employee ID + password + FCM token
  Future<LoginOutcome> login(
      String employeeId,
      String password, {
        String? fcmToken,
        String? organizationCode,
      }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.login(
        employeeId,
        password,
        fcmToken: fcmToken ?? _fcmToken,
        organizationCode: organizationCode,
      );
      _isLoading = false;
      notifyListeners();
      return _user != null ? LoginOutcome.success : LoginOutcome.failed;
    } catch (e) {
      _error = _extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return LoginOutcome.failed;
    }
  }

  Future<Map<String, dynamic>?> resolveOrganization(String codeOrSlug) {
    return _authService.resolveOrganization(codeOrSlug);
  }

  /// Update FCM token on server
  Future<bool> updateFcmTokenOnServer(String token) async {
    try {
      final success = await _authService.updateFcmToken(token);
      if (success) {
        _fcmToken = token;
      }
      return success;
    } catch (e) {
      return false;
    }
  }

  /// Get stored FCM token
  Future<String?> getStoredFcmToken() async {
    return await _authService.getStoredFcmToken();
  }

  /// Send forgot password request (still uses email, since it's account-recovery)
  Future<bool> forgotPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final success = await _authService.forgotPassword(email.trim());
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _error = _extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// 🔹 Extract clean error message from various error formats
  String _extractErrorMessage(dynamic error) {
    if (error is String) {
      return error.replaceFirst('Exception:', '').trim();
    }

    if (error is Exception) {
      String msg = error.toString().replaceFirst('Exception:', '').trim();

      try {
        final decoded = jsonDecode(msg);
        if (decoded is Map && decoded.containsKey('message')) {
          return decoded['message'].toString();
        }
      } catch (_) {
        // Not JSON, return as is
      }

      return msg;
    }

    if (error is Map) {
      if (error.containsKey('message')) {
        return error['message'].toString();
      }
      return error.toString();
    }

    return error.toString();
  }

  /// 🔹 Logout and delete stored token
  Future<void> logout() async {
    _user = null;
    notifyListeners();
    await _authService.logout();
  }

  /// 🔹 Check if auth token exists
  Future<bool> hasToken() async {
    final token = await _secureStorage.read(key: 'auth_token');
    return token != null && token.isNotEmpty;
  }

  /// 🔹 Clear error message
  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}

enum LoginOutcome { success, failed }