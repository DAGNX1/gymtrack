import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/workout_plan_model.dart';
import '../models/custom_exercise_model.dart';
import 'database_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final DatabaseService _dbService = DatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ═══════════════════════ Register ═══════════════════════

  Future<UserModel?> register({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('📝 Registering: $email');

      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (result.user == null) {
        throw 'فشل إنشاء الحساب';
      }

      final userModel = UserModel(
        uid: result.user!.uid,
        email: email.trim(),
        createdAt: DateTime.now(),
        username: '',
      );

      // ⭐ حفظ محلي أولاً (الأهم)
      await _dbService.saveUserLocally(userModel);
      debugPrint('✅ User saved locally');

      // ⭐ رفع في الخلفية
      _tryUploadInBackground(() => _dbService.uploadUser(userModel));

      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ FirebaseAuth Error: ${e.code} - ${e.message}');
      throw _handleAuthError(e);
    } catch (e) {
      debugPrint('❌ Register Error: $e');
      throw 'حدث خطأ غير متوقع: $e';
    }
  }

  // ═══════════════════════ Login ═══════════════════════

  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('🔐 Logging in: $email');

      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (result.user == null) {
        throw 'فشل تسجيل الدخول';
      }

      // ⭐ جلب المستخدم
      final user = await _fetchAndCacheUser(result.user!);

      if (user == null) {
        throw 'فشل تحميل بيانات المستخدم';
      }

      // ⭐ تحميل البيانات في الخلفية لو محتاج
      _downloadDataIfNeededInBackground(user.uid);

      debugPrint('✅ Login successful: ${user.uid}');
      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ FirebaseAuth Error: ${e.code} - ${e.message}');
      throw _handleAuthError(e);
    } catch (e) {
      debugPrint('❌ Login Error: $e');
      rethrow;
    }
  }

  // ═══════════════════════ Google Sign-In ═══════════════════════

  Future<UserModel?> signInWithGoogle() async {
    try {
      debugPrint('🔐 Google Sign-In started');

      // ⭐ سجل خروج أولاً عشان يظهر اختيار الحساب
      await _googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        debugPrint('⚠️ User cancelled Google Sign-In');
        return null;
      }

      debugPrint('📧 Google account: ${googleUser.email}');

      final googleAuth = await googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw 'فشل المصادقة مع Google';
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);

      if (result.user == null) {
        throw 'فشل تسجيل الدخول';
      }

      // ⭐ تحقق لو مستخدم موجود
      final existingUser = await _fetchAndCacheUser(result.user!);

      if (existingUser == null) {
        // مستخدم جديد
        debugPrint('🆕 Creating new user from Google');

        final newUser = UserModel(
          uid: result.user!.uid,
          email: googleUser.email,
          createdAt: DateTime.now(),
          username: googleUser.displayName ?? '',
          profileImageUrl: googleUser.photoUrl,
        );

        await _dbService.saveUserLocally(newUser);
        _tryUploadInBackground(() => _dbService.uploadUser(newUser));

        return newUser;
      }

      debugPrint('✅ Google login successful: ${existingUser.uid}');

      // ⭐ تحميل البيانات في الخلفية لو محتاج
      _downloadDataIfNeededInBackground(existingUser.uid);

      return existingUser;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ FirebaseAuth Error: ${e.code} - ${e.message}');
      throw _handleAuthError(e);
    } catch (e) {
      debugPrint('❌ Google Sign-In Error: $e');
      throw 'فشل تسجيل الدخول بجوجل: $e';
    }
  }

  // ═══════════════════════ Smart Download ═══════════════════════

  /// ⭐ تحميل في الخلفية بدون blocking
  void _downloadDataIfNeededInBackground(String userId) {
    _downloadDataIfNeeded(userId).catchError((e) {
      debugPrint('⚠️ Background download failed: $e');
    });
  }

  Future<void> _downloadDataIfNeeded(String userId) async {
    try {
      final localWorkouts = await _dbService.getLocalWorkouts(userId);
      final localTemplates = await _dbService.getTemplates(userId);
      final localExercises = await _dbService.getCustomExercises(userId);

      if (localWorkouts.isNotEmpty ||
          localTemplates.isNotEmpty ||
          localExercises.isNotEmpty) {
        debugPrint('📂 Local data found → skip download');
        return;
      }

      debugPrint('☁️ No local data → downloading from Firebase...');
      await _downloadAllUserData(userId);

      // ⭐ بعد التحميل، اعلم إن التمارين موجودة (حتى لو فاضية في Firestore)
      await _dbService.setSetting('exercises_initialized_$userId', 'true');

    } catch (e) {
      debugPrint('⚠️ Download check failed: $e');
    }
  }

  Future<void> _downloadAllUserData(String userId) async {
    try {
      debugPrint('☁️ Starting downloads for user: $userId');

      await _downloadWorkouts(userId);
      await _downloadBodyWeights(userId);
      await _downloadDayPlans(userId);

      // ⭐ سجل أخطاء التحميل بوضوح
      try {
        await _dbService.downloadTemplates(userId);
        debugPrint('✅ Templates download completed');
      } catch (e, stack) {
        debugPrint('❌ Templates download FAILED: $e');
        debugPrint('Stack: $stack');
      }

      await _downloadCustomExercises(userId);
      debugPrint('✅ All user data downloaded');
    } catch (e, stack) {
      debugPrint('❌ Download error: $e');
      debugPrint('Stack: $stack');
    }
  }

  Future<void> _downloadWorkouts(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .get();

      for (final doc in snapshot.docs) {
        try {
          final workout = WorkoutSession.fromMap({
            ...doc.data(),
            'id': doc.id,
            'isSynced': 1,
          });
          await _dbService.saveWorkoutLocally(workout);
        } catch (e) {
          debugPrint('⚠️ Workout parse error: $e');
        }
      }
      debugPrint('✅ ${snapshot.docs.length} workouts downloaded');
    } catch (e) {
      debugPrint('❌ Workouts download error: $e');
    }
  }

  Future<void> _downloadBodyWeights(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('bodyWeights')
          .get();

      for (final doc in snapshot.docs) {
        try {
          final weight = BodyWeight.fromMap({
            ...doc.data(),
            'id': doc.id,
            'isSynced': 1,
          });
          await _dbService.saveBodyWeightLocally(weight);
        } catch (e) {
          debugPrint('⚠️ Weight parse error: $e');
        }
      }
      debugPrint('✅ ${snapshot.docs.length} weights downloaded');
    } catch (e) {
      debugPrint('❌ Weights download error: $e');
    }
  }

  Future<void> _downloadDayPlans(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dayPlans')
          .get();

      for (final doc in snapshot.docs) {
        try {
          final plan = DayPlan.fromMap({
            ...doc.data(),
            'id': doc.id,
            'isSynced': 1,
          });
          await _dbService.saveDayPlan(userId, plan);
        } catch (e) {
          debugPrint('⚠️ Plan parse error: $e');
        }
      }
      debugPrint('✅ ${snapshot.docs.length} plans downloaded');
    } catch (e) {
      debugPrint('❌ Plans download error: $e');
    }
  }

  Future<void> _downloadCustomExercises(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('customExercises')
          .get();

      for (final doc in snapshot.docs) {
        try {
          final exercise = CustomExercise.fromMap({
            ...doc.data(),
            'id': doc.id,
            'isSynced': 1,
          });
          await _dbService.saveCustomExercise(exercise);
        } catch (e) {
          debugPrint('⚠️ Exercise parse error: $e');
        }
      }
      debugPrint('✅ ${snapshot.docs.length} exercises downloaded');
    } catch (e) {
      debugPrint('❌ Exercises download error: $e');
    }
  }

  // ═══════════════════════ Fetch User ═══════════════════════

  Future<UserModel?> _fetchAndCacheUser(User firebaseUser) async {
    // ⭐ 1. جرب من المحلي أولاً
    try {
      final localUser = await _dbService.getLocalUser(firebaseUser.uid);
      if (localUser != null) {
        debugPrint('📂 User from local');
        return localUser;
      }
    } catch (e) {
      debugPrint('⚠️ Local fetch error: $e');
    }

    // ⭐ 2. جرب من Firebase
    try {
      final firestoreUser =
      await _dbService.fetchUserFromFirestore(firebaseUser.uid);
      if (firestoreUser != null) {
        await _dbService.saveUserLocally(firestoreUser);
        debugPrint('☁️ User from Firestore');
        return firestoreUser;
      }
    } catch (e) {
      debugPrint('⚠️ Firestore fetch error: $e');
    }

    return null;
  }

  void _tryUploadInBackground(Future<void> Function() operation) {
    operation().then((_) {
      debugPrint('✅ Background upload success');
    }).catchError((e) {
      debugPrint('⚠️ Background upload failed: $e');
    });
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _dbService.saveUserLocally(user);
      _tryUploadInBackground(() => _dbService.uploadUser(user));
    } catch (e) {
      debugPrint('❌ Update user error: $e');
      rethrow;
    }
  }

  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await _fetchAndCacheUser(user);
  }

  // ═══════════════════════ Logout ═══════════════════════

  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  // ═══════════════════════ Reset Password ═══════════════════════

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }

  // ═══════════════════════ Delete Account ═══════════════════════

  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) throw 'لم يتم تسجيل الدخول';

    final userId = user.uid;
    final email = user.email ?? '';

    try {
      if (password != null && password.isNotEmpty) {
        final credential = EmailAuthProvider.credential(
          email: email,
          password: password,
        );
        await user.reauthenticateWithCredential(credential);
      } else {
        try {
          final googleUser = await _googleSignIn.signIn();
          if (googleUser == null) throw 'تم إلغاء العملية';
          final googleAuth = await googleUser.authentication;
          final credential = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );
          await user.reauthenticateWithCredential(credential);
        } catch (e) {
          throw 'فشلت إعادة المصادقة: $e';
        }
      }

      await _deleteUserFirestoreData(userId);
      await _dbService.clearUserData(userId);
      await user.delete();

      try {
        await _googleSignIn.signOut();
      } catch (_) {}
      debugPrint('✅ Account deleted: $userId');
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'فشل حذف الحساب: $e';
    }
  }

  Future<void> _deleteUserFirestoreData(String userId) async {
    try {
      final collections = [
        'workouts',
        'bodyWeights',
        'dayPlans',
        'customExercises',
        'workoutTemplates',
        'profile',
      ];

      for (final collectionName in collections) {
        try {
          final snapshot = await _firestore
              .collection('users')
              .doc(userId)
              .collection(collectionName)
              .get();
          for (final doc in snapshot.docs) {
            await doc.reference.delete();
          }
        } catch (e) {
          debugPrint('⚠️ Error deleting $collectionName: $e');
        }
      }

      await _firestore.collection('users').doc(userId).delete();
    } catch (e) {
      debugPrint('❌ Firestore delete error: $e');
      rethrow;
    }
  }

  // ═══════════════════════ Error Handling ═══════════════════════

  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'كلمة المرور ضعيفة (6 حروف على الأقل)';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم بالفعل';
      case 'user-not-found':
        return 'لا يوجد حساب بهذا البريد';
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد أو كلمة المرور غير صحيحة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صالح';
      case 'too-many-requests':
        return 'محاولات كثيرة، حاول بعد دقيقة';
      case 'account-exists-with-different-credential':
        return 'الحساب موجود بطريقة دخول مختلفة';
      case 'network-request-failed':
        return 'تحقق من اتصالك بالإنترنت';
      case 'requires-recent-login':
        return 'يجب تسجيل الدخول من جديد';
      case 'user-disabled':
        return 'هذا الحساب معطل';
      case 'operation-not-allowed':
        return 'طريقة الدخول دي غير مفعلة';
      default:
        return e.message ?? 'حدث خطأ في تسجيل الدخول';
    }
  }
}