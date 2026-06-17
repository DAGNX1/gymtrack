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
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (result.user == null) return null;

      final userModel = UserModel(
        uid: result.user!.uid,
        email: email,
        createdAt: DateTime.now(),
        username: '',
      );

      await _dbService.saveUserLocally(userModel);

      // ⭐ رفع في الخلفية - مش blocking
      _tryUploadInBackground(() => _dbService.uploadUser(userModel));

      debugPrint('✅ User registered: ${result.user!.uid}');
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }

  // ═══════════════════════ Login ═══════════════════════

  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (result.user == null) return null;

      final user = await _fetchAndCacheUser(result.user!);

      // ⭐ تحميل البيانات لو أول مرة بس
      if (user != null) {
        await _downloadDataIfNeeded(user.uid);
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }

  // ═══════════════════════ Google Sign-In ═══════════════════════

  Future<UserModel?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      if (result.user == null) return null;

      final existingUser = await _fetchAndCacheUser(result.user!);

      if (existingUser == null) {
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

      await _downloadDataIfNeeded(existingUser.uid);
      return existingUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'فشل تسجيل الدخول بجوجل: $e';
    }
  }

  // ═══════════════════════ Smart Download ═══════════════════════

  /// ⭐ تحميل البيانات من Firebase فقط لو مفيش data محلية
  Future<void> _downloadDataIfNeeded(String userId) async {
    try {
      final localWorkouts = await _dbService.getLocalWorkouts(userId);
      final localTemplates = await _dbService.getTemplates(userId);
      final localExercises = await _dbService.getCustomExercises(userId);

      // ⭐ لو في أي data محلية → مش محتاج يحمل
      if (localWorkouts.isNotEmpty ||
          localTemplates.isNotEmpty ||
          localExercises.isNotEmpty) {
        debugPrint('📂 Local data found → skip download');
        return;
      }

      // ⭐ أول مرة → حمل كل حاجة
      debugPrint('☁️ No local data → downloading from Firebase...');
      await _downloadAllUserData(userId);

      // ⭐ حفظ علامة إن التحميل تم
      await _dbService.setSetting('data_downloaded_$userId', 'true');
    } catch (e) {
      debugPrint('⚠️ Download check failed: $e');
    }
  }

  Future<void> _downloadAllUserData(String userId) async {
    try {
      await _downloadWorkouts(userId);
      await _downloadBodyWeights(userId);
      await _downloadDayPlans(userId);
      await _dbService.downloadTemplates(userId);
      await _downloadCustomExercises(userId);
      debugPrint('✅ All user data downloaded');
    } catch (e) {
      debugPrint('❌ Error downloading: $e');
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
          debugPrint('⚠️ Error parsing workout: $e');
        }
      }
      debugPrint('✅ Downloaded ${snapshot.docs.length} workouts');
    } catch (e) {
      debugPrint('❌ Error downloading workouts: $e');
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
          debugPrint('⚠️ Error parsing weight: $e');
        }
      }
      debugPrint('✅ Downloaded ${snapshot.docs.length} weights');
    } catch (e) {
      debugPrint('❌ Error downloading weights: $e');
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
          debugPrint('⚠️ Error parsing plan: $e');
        }
      }
      debugPrint('✅ Downloaded ${snapshot.docs.length} plans');
    } catch (e) {
      debugPrint('❌ Error downloading plans: $e');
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
          debugPrint('⚠️ Error parsing exercise: $e');
        }
      }
      debugPrint('✅ Downloaded ${snapshot.docs.length} exercises');
    } catch (e) {
      debugPrint('❌ Error downloading exercises: $e');
    }
  }

  // ═══════════════════════ Fetch User ═══════════════════════

  Future<UserModel?> _fetchAndCacheUser(User firebaseUser) async {
    // ⭐ محلي أولاً - أسرع
    final localUser = await _dbService.getLocalUser(firebaseUser.uid);
    if (localUser != null) {
      debugPrint('📂 User loaded from local');
      return localUser;
    }

    // ⭐ Firebase لو مفيش محلي
    try {
      final firestoreUser =
      await _dbService.fetchUserFromFirestore(firebaseUser.uid);
      if (firestoreUser != null) {
        await _dbService.saveUserLocally(firestoreUser);
        debugPrint('☁️ User loaded from Firestore');
        return firestoreUser;
      }
    } catch (e) {
      debugPrint('⚠️ Failed to fetch from Firestore: $e');
    }

    return null;
  }

  /// ⭐ رفع في الخلفية بدون blocking
  void _tryUploadInBackground(Future<void> Function() operation) {
    operation().then((_) {
      debugPrint('✅ Background upload success');
    }).catchError((e) {
      debugPrint('⚠️ Background upload failed: $e');
    });
  }

  Future<void> updateUser(UserModel user) async {
    // ⭐ حفظ محلي فوري - ده الأساس
    await _dbService.saveUserLocally(user);

    // ⭐ رفع في الخلفية
    _tryUploadInBackground(() => _dbService.uploadUser(user));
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
      await _auth.sendPasswordResetEmail(email: email);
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
      debugPrint('✅ Account fully deleted: $userId');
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
      debugPrint('❌ Error deleting Firestore data: $e');
      rethrow;
    }
  }

  // ═══════════════════════ Error Handling ═══════════════════════

  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'كلمة المرور ضعيفة جداً';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم بالفعل';
      case 'user-not-found':
        return 'لا يوجد حساب بهذا البريد';
      case 'wrong-password':
        return 'كلمة المرور غير صحيحة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صالح';
      case 'too-many-requests':
        return 'محاولات كثيرة، حاول لاحقاً';
      case 'account-exists-with-different-credential':
        return 'الحساب موجود بطريقة دخول مختلفة';
      case 'invalid-credential':
        return 'بيانات الدخول غير صحيحة';
      case 'network-request-failed':
        return 'تحقق من اتصالك بالإنترنت';
      case 'requires-recent-login':
        return 'يجب تسجيل الدخول من جديد قبل حذف الحساب';
      default:
        return 'حدث خطأ: ${e.message}';
    }
  }
}