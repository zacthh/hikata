import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ppkd_b6/model/user_model_firebase.dart';
import 'package:ppkd_b6/layanan/firebase_auth_service.dart';
import 'package:ppkd_b6/gen/strings.g.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuthService _authService = FirebaseAuthService();
  
  UserModelFirebase? _userModel;
  bool _isLoading = false;
  String _errorMessage = '';

  UserModelFirebase? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  
  // Konstruktor: mendengarkan perubahan state login
  AuthProvider() {
    _authService.authStateChanges.listen((User? user) {
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        _userModel = null;
        notifyListeners();
      }
    });
  }

  Future<void> _loadUserData(String uid) async {
    _isLoading = true;
    notifyListeners();
    
    _userModel = await _authService.getUserData(uid);
    
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _userModel = await _authService.loginWithEmail(email, password);
      _isLoading = false;
      notifyListeners();
      return _userModel != null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _userModel = await _authService.registerWithEmail(name, email, password);
      _isLoading = false;
      notifyListeners();
      return _userModel != null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _userModel = await _authService.signInWithGoogle();
      _isLoading = false;
      notifyListeners();
      return _userModel != null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithApple() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _userModel = await _authService.signInWithApple();
      _isLoading = false;
      notifyListeners();
      return _userModel != null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final exists = await _authService.checkEmailExists(email);
      if (!exists) {
        _isLoading = false;
        _errorMessage = t.auth.errors.userNotFound;
        notifyListeners();
        return false;
      }
      
      await _authService.sendPasswordResetEmail(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
  }
  
  void clearError() {
    if (_errorMessage.isNotEmpty) {
      _errorMessage = '';
      notifyListeners();
    }
  }
}
