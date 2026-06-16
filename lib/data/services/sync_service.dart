import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'database_service.dart';

/// حالة المزامنة
enum SyncStatus {
  idle,
  syncing,
  success,
  error,
  offline,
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
  bool _isSyncing = false;

  // ⭐ متغير لتتبع الحالة السابقة (لمنع الـ logs المكررة)
  bool? _previousOnlineStatus;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  // ═══════════════════════ Getters ═══════════════════════
  SyncStatus get status => _status;
  String get lastMessage => _lastMessage;
  DateTime? get lastSyncDate => _lastSyncDate;
  bool get isOnline => _isOnline;
  int get pendingCount => _pendingCount;
  bool get hasPending => _pendingCount > 0;
  bool get canSync => _isOnline && hasPending && !_isSyncing;

  // ═══════════════════════ Initialization ═══════════════════════

  Future<void> initialize(String userId) async {
    _currentUserId = userId;

    await _checkConnectivity();
    await _updatePendingCount();

    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );

    if (canSync) {
      debugPrint('🚀 Initial sync on startup');
      _performSync(silent: true);
    }

    debugPrint(
        '✅ SyncService initialized for user: $userId | Online: $_isOnline | Pending: $_pendingCount');
  }

  /// التعامل مع تغيير الاتصال (مع منع الـ logs المكررة)
  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final wasOffline = !_isOnline;
    _isOnline = !results.contains(ConnectivityResult.none);

    // ⭐ طباعة الحالة فقط لو تغيرت
    if (_previousOnlineStatus != _isOnline) {
      debugPrint(
          '🌐 Connectivity: ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');
      _previousOnlineStatus = _isOnline;
    }

    notifyListeners();

    if (wasOffline && _isOnline && hasPending) {
      debugPrint('🔄 Internet restored with pending data → auto sync');
      _performSync(silent: true);
    }
  }

  Future<void> _checkConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    _isOnline = !results.contains(ConnectivityResult.none);
    _previousOnlineStatus = _isOnline; // ⭐ تعيين الحالة الأولية
    notifyListeners();
  }

  // ═══════════════════════ Public API ═══════════════════════

  Future<void> notifyDataChanged() async {
    await _updatePendingCount();

    debugPrint(
        '📝 Data changed | Online: $_isOnline | Pending: $_pendingCount');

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

  Future<SyncResult> _performSync({required bool silent}) async {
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

      _lastSyncDate = DateTime.now();
      await _updatePendingCount();

      final totalSynced =
          syncedWorkouts + syncedWeights + syncedPlans;
      final message = totalSynced > 0
          ? '✅ تم رفع $totalSynced عنصر'
          : '✅ كل حاجة متزامنة';

      _setStatus(SyncStatus.success, message);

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

  void _setStatus(SyncStatus status, String message) {
    _status = status;
    _lastMessage = message;
    notifyListeners();
  }

  // ═══════════════════════ Cleanup ═══════════════════════

  void cleanup() {
    _connectivitySub?.cancel();
    _currentUserId = null;
    _pendingCount = 0;
    _lastSyncDate = null;
    _status = SyncStatus.idle;
    _lastMessage = '';
    _previousOnlineStatus = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}