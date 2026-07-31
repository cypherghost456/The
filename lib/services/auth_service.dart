import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  final String name;
  final String email;
  final String? avatarUrl;

  UserProfile({required this.name, required this.email, this.avatarUrl});

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'avatarUrl': avatarUrl,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'],
    email: json['email'],
    avatarUrl: json['avatarUrl'],
  );
}

class AuthService extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_profile';

  String? _token;
  UserProfile? _user;

  bool get isAuthenticated => _token != null;
  UserProfile? get user => _user;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      _user = UserProfile.fromJson(jsonDecode(userJson));
    }
  }

  Future<bool> login(String email, String password) async {
    // Simulated login for now
    await Future.delayed(const Duration(seconds: 1));
    if (email.isNotEmpty && password.length >= 6) {
      _token = 'simulated_jwt_token';
      _user = UserProfile(
        name: email.split('@')[0],
        email: email,
        avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=${email}',
      );
      await _save();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> loginWithGoogle() async {
    // Simulated Google login
    await Future.delayed(const Duration(seconds: 1));
    _token = 'simulated_google_token';
    _user = UserProfile(
      name: 'Sumair (Cypher Ghost)',
      email: 'sumair@cypher.ghost',
      avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=sumair',
    );
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString(_tokenKey, _token!);
    if (_user != null) await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
  }
}
