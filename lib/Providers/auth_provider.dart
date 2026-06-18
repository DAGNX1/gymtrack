import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app/di/injection_container.dart';
import '../data/services/auth_service.dart';
import '../data/services/image_storage_service.dart';
import '../data/models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = sl<AuthService>();
  final ImageStorageService _imageService = sl<ImageStorageService>();

  UserModel? _user;
  bool _isLoading = false;
  bool _isUploadingImage = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isUploadingImage => _isUploadingImage;
  String? get error => _error;
  bool get isLoggedIn => _authService.currentUser != null;
  String? get userId => _authService.currentUser?.uid;
  Stream<User?> get authStateChanges => _authService.authStateChanges;
  bool get isProfileComplete => _user?.isProfileComplete ?? false;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      _user = await _authService.register(email: email, password: password);
      _setLoading(false);
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      _user = await _authService.login(email: email, password: password);
      _setLoading(false);
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _error = null;
    try {
      _user = await _authService.signInWithGoogle();
      _setLoading(false);
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<void> loadCurrentUser() async {
    try {
      _user = await _authService.getCurrentUser();
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error loading current user: $e');
    }
  }

  Future<bool> updateProfile({
    String? username,
    Gender? gender,
    DateTime? birthday,
    double? initialWeight,
    double? targetWeight, // ⭐ جديد
    double? height,
    FitnessGoal? goal,
    int? weeklyTarget,
    AppLanguage? language,
    String? localImagePath,
    bool clearLocalImage = false,
    bool clearTargetWeight = false, // ⭐ جديد
  }) async {
    if (_user == null) return false;
    try {
      final updatedUser = _user!.copyWith(
        username: username,
        gender: gender,
        birthday: birthday,
        initialWeight: initialWeight,
        targetWeight: targetWeight, // ⭐
        height: height,
        goal: goal,
        weeklyTarget: weeklyTarget,
        language: language,
        localImagePath: localImagePath,
        clearLocalImage: clearLocalImage,
        clearTargetWeight: clearTargetWeight, // ⭐
      );
      await _authService.updateUser(updatedUser);
      _user = updatedUser;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeOnboarding({
    required String username,
    required Gender gender,
    required DateTime birthday,
    required double initialWeight,
    required double height,
    required FitnessGoal goal,
    required int weeklyTarget,
    required AppLanguage language,
  }) async {
    return await updateProfile(
      username: username,
      gender: gender,
      birthday: birthday,
      initialWeight: initialWeight,
      height: height,
      goal: goal,
      weeklyTarget: weeklyTarget,
      language: language,
    );
  }

  Future<bool> updateProfileImage() async {
    if (_user == null) return false;
    _isUploadingImage = true;
    notifyListeners();
    try {
      final result = await _imageService.pickAndSave(
        userId: _user!.uid,
        oldLocalPath: _user!.localImagePath,
      );
      if (!result.success) {
        _isUploadingImage = false;
        notifyListeners();
        return false;
      }
      _user = _user!.copyWith(
        localImagePath: result.localPath,
        profileImageUrl: null,
      );
      await _authService.updateUser(_user!);
      _isUploadingImage = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isUploadingImage = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> syncGoogleProfileImage() async {
    if (_user == null) return false;
    final googleUser = _authService.currentUser;
    if (googleUser == null || googleUser.photoURL == null) return false;
    _isUploadingImage = true;
    notifyListeners();
    try {
      if (_user!.localImagePath != null) {
        await _imageService.deleteLocal(_user!.localImagePath);
      }
      _user = _user!.copyWith(
        profileImageUrl: googleUser.photoURL,
        clearLocalImage: true,
      );
      await _authService.updateUser(_user!);
      _isUploadingImage = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isUploadingImage = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeProfileImage() async {
    if (_user == null) return false;
    _isUploadingImage = true;
    notifyListeners();
    try {
      await _imageService.deleteLocal(_user!.localImagePath);
      _user = _user!.copyWith(clearLocalImage: true);
      await _authService.updateUser(_user!);
      _isUploadingImage = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isUploadingImage = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    _error = null;
    try {
      await _authService.resetPassword(email);
      _setLoading(false);
      return true;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> deleteAccount({String? password}) async {
    _setLoading(true);
    _error = null;
    try {
      await _authService.deleteAccount(password: password);
      _user = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }
}