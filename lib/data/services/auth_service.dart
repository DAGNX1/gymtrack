import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/workout_plan_model.dart';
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

      // ⭐ تحميل كل البيانات من Firestore
      if (user != null) {
        await _downloadAllUserData(user.uid);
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

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      if (result.user == null) return null;

      final existingUser = await _fetchAndCacheUser(result.user!);

      if (existingUser == null) {
        // ⭐ مستخدم جديد - استخدم بيانات Google
        final newUser = UserModel(
          uid: result.user!.uid,
          email: googleUser.email,
          createdAt: DateTime.now(),
          username: googleUser.displayName ?? '', // ⭐ اسم Google
          profileImageUrl: googleUser.photoUrl, // ⭐ صورة Google
        );

        await _dbService.saveUserLocally(newUser);
        await _dbService.uploadUser(newUser);

        debugPrint('✅ New Google user created: ${newUser.uid}');
        debugPrint('📸 Google photo URL: ${googleUser.photoUrl}');

        return newUser;
      }

      // ⭐ مستخدم موجود - حمل بياناته
      await _downloadAllUserData(existingUser.uid);

      return existingUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'فشل تسجيل الدخول بجوجل: $e';
    }
  }

  // ═══════════════════════ Download All User Data ═══════════════════════

  /// ⭐ تحميل كل بيانات المستخدم من Firestore لـ Local
  /// يتم استدعاؤها عند تسجيل الدخول
  Future<void> _downloadAllUserData(String userId) async {
    try {
      debugPrint('☁️ Downloading all user data from Firestore...');

      // 1. تحميل التمارين
      await _downloadWorkouts(userId);

      // 2. تحميل الأوزان
      await _downloadBodyWeights(userId);

      // 3. تحميل الخطط
      await _downloadDayPlans(userId);

      debugPrint('✅ All user data downloaded successfully');
    } catch (e) {
      debugPrint('❌ Error downloading user data: $e');
    }
  }

  /// تحميل التمارين من Firestore
  Future<void> _downloadWorkouts(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final workout = WorkoutSession.fromMap({
            ...data,
            'id': doc.id,
            'isSynced': 1, // ⭐ متزامنة بالفعل
          });
          await _dbService.saveWorkoutLocally(workout);
          count++;
        } catch (e) {
          debugPrint('⚠️ Error parsing workout ${doc.id}: $e');
        }
      }

      debugPrint('✅ Downloaded $count workouts');
    } catch (e) {
      debugPrint('❌ Error downloading workouts: $e');
    }
  }

  /// تحميل الأوزان من Firestore
  Future<void> _downloadBodyWeights(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('bodyWeights')
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final weight = BodyWeight.fromMap({
            ...data,
            'id': doc.id,
            'isSynced': 1,
          });
          await _dbService.saveBodyWeightLocally(weight);
          count++;
        } catch (e) {
          debugPrint('⚠️ Error parsing weight ${doc.id}: $e');
        }
      }

      debugPrint('✅ Downloaded $count body weights');
    } catch (e) {
      debugPrint('❌ Error downloading body weights: $e');
    }
  }

  /// تحميل الخطط من Firestore
  Future<void> _downloadDayPlans(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dayPlans')
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final plan = DayPlan.fromMap({
            ...data,
            'id': doc.id,
          });
          await _dbService.saveDayPlan(userId, plan);
          count++;
        } catch (e) {
          debugPrint('⚠️ Error parsing plan ${doc.id}: $e');
        }
      }

      debugPrint('✅ Downloaded $count day plans');
    } catch (e) {
      debugPrint('❌ Error downloading day plans: $e');
    }
  }

  // ═══════════════════════ Fetch User ═══════════════════════

  Future<UserModel?> _fetchAndCacheUser(User firebaseUser) async {
    // 1. حاول من Local
    final localUser = await _dbService.getLocalUser(firebaseUser.uid);
    if (localUser != null) {
      debugPrint('📂 User loaded from local: ${firebaseUser.uid}');
      return localUser;
    }

    // 2. حاول من Firestore
    try {
      final firestoreUser =
      await _dbService.fetchUserFromFirestore(firebaseUser.uid);

      if (firestoreUser != null) {
        await _dbService.saveUserLocally(firestoreUser);
        debugPrint(
            '☁️ User loaded from Firestore: ${firebaseUser.uid}');
        return firestoreUser;
      }
    } catch (e) {
      debugPrint('⚠️ Failed to fetch from Firestore: $e');
    }

    return null;
  }

  Future<void> updateUser(UserModel user) async {
    await _dbService.saveUserLocally(user);

    try {
      await _dbService.uploadUser(user);
      debugPrint('✅ User updated in Firestore');
    } catch (e) {
      debugPrint('⚠️ Failed to upload user to Firestore: $e');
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
          if (googleUser == null) {
            throw 'تم إلغاء العملية';
          }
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
      final subCollections = [
        'workouts',
        'bodyWeights',
        'dayPlans',
        'customExercises',
        'profile',
      ];

      for (final collectionName in subCollections) {
        try {
          await _deleteCollection('users/$userId/$collectionName');
        } catch (e) {
          debugPrint('⚠️ Error deleting $collectionName: $e');
        }
      }

      await _deleteDocument('users/$userId');

      debugPrint('✅ Firestore data deleted for: $userId');
    } catch (e) {
      debugPrint('❌ Error deleting Firestore data: $e');
      rethrow;
    }
  }

  Future<void> _deleteCollection(String collectionPath) async {
    final firestore = FirebaseFirestore.instance;
    final snapshot = await firestore.collection(collectionPath).get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> _deleteDocument(String documentPath) async {
    final firestore = FirebaseFirestore.instance;
    await firestore.doc(documentPath).delete();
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