import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'database_service.dart';

/// حالة المزامنة
enum SyncStatus {
  idle,      // مفيش حاجة بتحصل
  syncing,   // بيرفع دلوقتي
  success,   // نجح آخر sync
  error,     // فشل
  offline,   // مفيش انترنت
}

/// نتيجة عملية المزامنة
class SyncResult {
  final bool success;
  final String message;
  final int syncedWorkouts;
  final int syncedWeights;
  final int syncedPlans;

  const SyncResult({
    required this.success,
    required this.message,
    this.syncedWorkouts = 0,
    this.syncedWeights = 0,
    this.syncedPlans = 0,
  });

  int get totalSynced =>
      syncedWorkouts + syncedWeights + syncedPlans;
}

/// خدمة المزامنة - Offline-First
///
/// 📋 المنطق:
/// ════════════════════════════════════════════
/// 1. كل البيانات بتتحفظ محلياً (SQLite) فوراً
///    → isSynced = 0 (مترفعتش لسه)
///
/// 2. المزامنة بتحصل بشرطين فقط:
///    ✅ فيه نت
///    ✅ فيه بيانات معلقة (pendingCount > 0)
///
/// 3. المزامنة بتحصل في الحالات دي بس:
///    📌 لما المستخدم يضيف/يعدل بيانات (incrementPending)
///    📌 لما النت يرجع بعد انقطاع (auto-recovery)
///    📌 لما المستخدم يطلب sync يدوي
///
/// 4. البيانات في SQLite بتفضل موجودة دايماً
///    → الـ isSynced flag بس بيتغير من 0 لـ 1
///    → مفيش حذف للكاش
/// ════════════════════════════════════════════
class SyncService extends ChangeNotifier {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final DatabaseService _dbService = DatabaseService();
  final Connectivity _connectivity = Connectivity();

  SyncStatus _status = SyncStatus.idle;
  String _lastMessage = '';
  DateTime? _lastSyncDate;
  bool _isOnline = true;
  int _pendingCount = 0;
  String? _currentUserId;
  bool _isSyncing = false; // قفل لمنع sync متوازي

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  // ═══════════════════════ Getters ═══════════════════════
  SyncStatus get status => _status;
  String get lastMessage => _lastMessage;
  DateTime? get lastSyncDate => _lastSyncDate;
  bool get isOnline => _isOnline;
  int get pendingCount => _pendingCount;
  bool get hasPending => _pendingCount > 0;

  /// هل ممكن نعمل sync دلوقتي؟
  bool get canSync => _isOnline && hasPending && !_isSyncing;

  // ═══════════════════════ Initialization ═══════════════════════

  /// تهيئة الخدمة - استدعيها مرة واحدة لما المستخدم يسجل دخول
  Future<void> initialize(String userId) async {
    _currentUserId = userId;

    // 1. تحقق من الاتصال الحالي
    await _checkConnectivity();

    // 2. احسب البيانات المعلقة
    await _updatePendingCount();

    // 3. راقب تغييرات الاتصال
    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );

    // 4. لو فيه نت ومعلقات → sync فوري
    if (canSync) {
      debugPrint('🚀 Initial sync on startup');
      _performSync(silent: true);
    }

    debugPrint(
        '✅ SyncService initialized for user: $userId | Online: $_isOnline | Pending: $_pendingCount');
  }

  /// التعامل مع تغيير الاتصال
  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final wasOffline = !_isOnline;
    _isOnline = !results.contains(ConnectivityResult.none);

    debugPrint(
        '🌐 Connectivity: ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');

    notifyListeners();

    // 🎯 الشرط: لو رجع النت + فيه بيانات معلقة → sync تلقائي
    if (wasOffline && _isOnline && hasPending) {
      debugPrint('🔄 Internet restored with pending data → auto sync');
      _performSync(silent: true);
    }
  }

  /// تحقق من حالة الاتصال
  Future<void> _checkConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    _isOnline = !results.contains(ConnectivityResult.none);
    notifyListeners();
  }

  // ═══════════════════════ Public API ═══════════════════════

  /// 📌 استدعيها لما تتسجل/تتعدل بيانات جديدة
  ///
  /// المنطق:
  /// - بتزود الـ pending counter
  /// - لو فيه نت → بتعمل sync فوري في الخلفية
  /// - لو مفيش نت → بتستنى لحد ما النت يرجع
  Future<void> notifyDataChanged() async {
    await _updatePendingCount();

    debugPrint(
        '📝 Data changed | Online: $_isOnline | Pending: $_pendingCount');

    // الشرطين: فيه نت + فيه pending
    if (canSync) {
      debugPrint('✅ Conditions met → syncing in background');
      _performSync(silent: true);
    } else {
      if (!_isOnline) {
        debugPrint('⏸️ Skip sync: No internet (data saved locally)');
      } else if (!hasPending) {
        debugPrint('⏸️ Skip sync: No pending data');
      }
    }
  }

  /// 📌 Sync يدوي بناءً على طلب المستخدم (من زرار مثلاً)
  Future<SyncResult> syncManually() async {
    if (_currentUserId == null) {
      return const SyncResult(
        success: false,
        message: 'لم يتم تسجيل الدخول',
      );
    }

    if (!_isOnline) {
      _setStatus(SyncStatus.offline, '📵 لا يوجد اتصال بالإنترنت');
      return const SyncResult(
        success: false,
        message: 'لا يوجد اتصال بالإنترنت',
      );
    }

    if (!hasPending) {
      _setStatus(SyncStatus.success, '✅ كل حاجة متزامنة');
      return const SyncResult(
        success: true,
        message: 'كل حاجة متزامنة',
      );
    }

    return await _performSync(silent: false);
  }

  // ═══════════════════════ Core Sync Logic ═══════════════════════

  /// المزامنة الفعلية
  Future<SyncResult> _performSync({required bool silent}) async {
    // منع sync متوازي
    if (_isSyncing) {
      debugPrint('⏳ Sync already in progress, skipping');
      return const SyncResult(
        success: false,
        message: 'مزامنة جارية بالفعل',
      );
    }

    if (_currentUserId == null) {
      return const SyncResult(
        success: false,
        message: 'لم يتم تسجيل الدخول',
      );
    }

    _isSyncing = true;
    if (!silent) {
      _setStatus(SyncStatus.syncing, '🔄 جاري المزامنة...');
    }

    int syncedWorkouts = 0;
    int syncedWeights = 0;
    int syncedPlans = 0;
    int failedItems = 0;

    try {
      // 1️⃣ رفع التمارين المعلقة
      final unsyncedWorkouts =
      await _dbService.getUnsyncedWorkouts(_currentUserId!);

      for (final workout in unsyncedWorkouts) {
        try {
          await _dbService.uploadWorkout(workout);
          await _dbService.markWorkoutSynced(workout.id);
          syncedWorkouts++;
        } catch (e) {
          failedItems++;
          debugPrint('❌ Failed workout ${workout.id}: $e');
        }
      }

      // 2️⃣ رفع الأوزان المعلقة
      final unsyncedWeights =
      await _dbService.getUnsyncedBodyWeights(_currentUserId!);

      for (final weight in unsyncedWeights) {
        try {
          await _dbService.uploadBodyWeight(weight);
          await _dbService.markBodyWeightSynced(weight.id);
          syncedWeights++;
        } catch (e) {
          failedItems++;
          debugPrint('❌ Failed weight ${weight.id}: $e');
        }
      }

      // 3️⃣ رفع الخطط (الخطط دايماً بترفع كلها)
      final plans = await _dbService.getWeeklyPlan(_currentUserId!);
      for (final plan in plans) {
        try {
          await _dbService.uploadDayPlan(_currentUserId!, plan);
          syncedPlans++;
        } catch (e) {
          failedItems++;
          debugPrint('❌ Failed plan ${plan.id}: $e');
        }
      }

      // ✅ نجح
      _lastSyncDate = DateTime.now();
      await _updatePendingCount();

      final totalSynced =
          syncedWorkouts + syncedWeights + syncedPlans;
      final message = totalSynced > 0
          ? '✅ تم رفع $totalSynced عنصر'
          : '✅ كل حاجة متزامنة';

      _setStatus(SyncStatus.success, message);

      // رجّع الحالة للـ idle بعد 3 ثواني
      Future.delayed(const Duration(seconds: 3), () {
        if (_status == SyncStatus.success) {
          _setStatus(SyncStatus.idle, '');
        }
      });

      debugPrint(
          '✅ Sync done: $syncedWorkouts workouts, $syncedWeights weights, $syncedPlans plans ($failedItems failed)');

      return SyncResult(
        success: true,
        message: message,
        syncedWorkouts: syncedWorkouts,
        syncedWeights: syncedWeights,
        syncedPlans: syncedPlans,
      );
    } catch (e) {
      debugPrint('❌ Sync error: $e');
      _setStatus(SyncStatus.error, '❌ فشل المزامنة');

      return SyncResult(
        success: false,
        message: 'خطأ: $e',
      );
    } finally {
      _isSyncing = false;
    }
  }

  // ═══════════════════════ Helpers ═══════════════════════

  /// حساب البيانات المعلقة
  Future<void> _updatePendingCount() async {
    if (_currentUserId == null) return;

    try {
      final workouts =
      await _dbService.getUnsyncedWorkouts(_currentUserId!);
      final weights =
      await _dbService.getUnsyncedBodyWeights(_currentUserId!);

      _pendingCount = workouts.length + weights.length;
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error counting pending: $e');
    }
  }

  /// تغيير الحالة
  void _setStatus(SyncStatus status, String message) {
    _status = status;
    _lastMessage = message;
    notifyListeners();
  }

  // ═══════════════════════ Cleanup ═══════════════════════

  /// تنظيف عند تسجيل الخروج
  void cleanup() {
    _connectivitySub?.cancel();
    _currentUserId = null;
    _pendingCount = 0;
    _lastSyncDate = null;
    _status = SyncStatus.idle;
    _lastMessage = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}