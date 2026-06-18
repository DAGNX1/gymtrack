import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'database_service.dart';

enum SyncStatus { idle, syncing, success, error, offline }

class SyncResult {
  final bool success;
  final String message;
  final int syncedWorkouts;
  final int syncedWeights;
  final int syncedPlans;
  final int syncedTemplates;
  final int syncedExercises;

  const SyncResult({
    required this.success,
    required this.message,
    this.syncedWorkouts = 0,
    this.syncedWeights = 0,
    this.syncedPlans = 0,
    this.syncedTemplates = 0,
    this.syncedExercises = 0,
  });

  int get totalSynced =>
      syncedWorkouts + syncedWeights + syncedPlans +
          syncedTemplates + syncedExercises;
}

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
  bool? _previousOnlineStatus;

  // ⭐ Retry
  static const int _maxRetries = 3;
  int _retryCount = 0;
  Timer? _retryTimer;

  // ⭐ Auto-sync
  Timer? _autoSyncTimer;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  // Getters
  SyncStatus get status => _status;
  String get lastMessage => _lastMessage;
  DateTime? get lastSyncDate => _lastSyncDate;
  bool get isOnline => _isOnline;
  int get pendingCount => _pendingCount;
  bool get hasPending => _pendingCount > 0;
  bool get canSync => _isOnline && hasPending && !_isSyncing;

  // ═══════════════════════ Initialize ═══════════════════════

  Future<void> initialize(String userId) async {
    _currentUserId = userId;
    await _checkConnectivity();
    await _updatePendingCount();

    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );

    // ⭐ Auto-sync كل 5 دقايق
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer.periodic(
      const Duration(minutes: 5),
          (_) {
        if (canSync) {
          debugPrint('⏰ Auto-sync triggered');
          _performSync(silent: true);
        }
      },
    );

    // ⭐ Sync فوري لو في نت وفي pending
    if (canSync) {
      debugPrint('🚀 Initial sync: $_pendingCount pending items');
      _performSync(silent: true);
    }

    debugPrint(
        '✅ SyncService initialized | Online: $_isOnline | Pending: $_pendingCount');
  }

  // ═══════════════════════ Connectivity ═══════════════════════

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final wasOffline = !_isOnline;
    _isOnline = !results.contains(ConnectivityResult.none);

    if (_previousOnlineStatus != _isOnline) {
      debugPrint('🌐 ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');
      _previousOnlineStatus = _isOnline;
    }

    if (!_isOnline) {
      _setStatus(SyncStatus.offline, '📵 أوفلاين');
    }

    notifyListeners();

    // ⭐ لما النت يرجع → sync فوري
    if (wasOffline && _isOnline && hasPending) {
      debugPrint('🔄 Internet back → syncing $_pendingCount items');
      _retryCount = 0;
      _performSync(silent: true);
    }
  }

  Future<void> _checkConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    _isOnline = !results.contains(ConnectivityResult.none);
    _previousOnlineStatus = _isOnline;
    notifyListeners();
  }

  // ═══════════════════════ Public API ═══════════════════════

  /// ⭐ بعد أي حفظ محلي → حاول ارفع لو في نت
  Future<void> notifyDataChanged() async {
    await _updatePendingCount();

    if (canSync) {
      debugPrint('📤 Data changed → syncing immediately');
      await _performSync(silent: true);
    } else if (!_isOnline) {
      debugPrint('📱 Saved locally | Pending: $_pendingCount');
    }
  }

  /// ⭐ Sync يدوي
  Future<SyncResult> syncManually() async {
    if (_currentUserId == null) {
      return const SyncResult(success: false, message: 'لم يتم تسجيل الدخول');
    }
    if (!_isOnline) {
      _setStatus(SyncStatus.offline, '📵 لا يوجد اتصال');
      return const SyncResult(success: false, message: 'لا يوجد اتصال');
    }
    if (!hasPending) {
      _setStatus(SyncStatus.success, '✅ كل حاجة متزامنة');
      return const SyncResult(success: true, message: 'كل حاجة متزامنة');
    }

    _retryCount = 0;
    return await _performSync(silent: false);
  }

  // ═══════════════════════ Core Sync ═══════════════════════

  Future<SyncResult> _performSync({required bool silent}) async {
    if (_isSyncing || _currentUserId == null) {
      return const SyncResult(success: false, message: 'غير متاح');
    }

    _isSyncing = true;
    if (!silent) _setStatus(SyncStatus.syncing, '🔄 جاري الرفع...');

    int syncedWorkouts = 0, syncedWeights = 0, syncedPlans = 0,
        syncedTemplates = 0, syncedExercises = 0, failed = 0;

    try {
      // 1. Exercises
      for (final ex
      in await _dbService.getUnsyncedCustomExercises(_currentUserId!)) {
        if (await _trySync(() async {
          await _dbService.uploadCustomExercise(ex);
          await _dbService.markCustomExerciseSynced(ex.id);
        })) {
          syncedExercises++;
        } else {
          failed++;
        }
      }

      // 2. Templates
      for (final t
      in await _dbService.getUnsyncedTemplates(_currentUserId!)) {
        if (await _trySync(() async {
          await _dbService.uploadTemplate(t);
          await _dbService.markTemplateSynced(t.id);
        })) {
          syncedTemplates++;
        } else {
          failed++;
        }
      }

      // 3. Workouts
      for (final w
      in await _dbService.getUnsyncedWorkouts(_currentUserId!)) {
        if (await _trySync(() async {
          await _dbService.uploadWorkout(w);
          await _dbService.markWorkoutSynced(w.id);
        })) {
          syncedWorkouts++;
        } else {
          failed++;
        }
      }

      // 4. Body Weights
      for (final bw
      in await _dbService.getUnsyncedBodyWeights(_currentUserId!)) {
        if (await _trySync(() async {
          await _dbService.uploadBodyWeight(bw);
          await _dbService.markBodyWeightSynced(bw.id);
        })) {
          syncedWeights++;
        } else {
          failed++;
        }
      }

      // 5. Day Plans
      for (final p
      in await _dbService.getUnsyncedDayPlans(_currentUserId!)) {
        if (await _trySync(() async {
          await _dbService.uploadDayPlan(_currentUserId!, p);
          await _dbService.markDayPlanSynced(p.id);
        })) {
          syncedPlans++;
        } else {
          failed++;
        }
      }

      _lastSyncDate = DateTime.now();
      await _updatePendingCount();

      final total = syncedWorkouts + syncedWeights + syncedPlans +
          syncedTemplates + syncedExercises;

      // ⭐ Retry لو فيه فشل
      if (failed > 0 && _retryCount < _maxRetries) {
        _scheduleRetry();
      }

      final msg = total > 0
          ? '✅ تم رفع $total عنصر${failed > 0 ? ' ($failed فشل)' : ''}'
          : failed > 0
          ? '⚠️ فشل رفع $failed عنصر'
          : '✅ متزامن';

      _setStatus(failed > 0 && total == 0 ? SyncStatus.error : SyncStatus.success, msg);

      // Reset بعد 3 ثواني
      Future.delayed(const Duration(seconds: 3), () {
        if (_status == SyncStatus.success) _setStatus(SyncStatus.idle, '');
      });

      debugPrint('✅ Sync: $total synced, $failed failed');

      return SyncResult(
        success: failed == 0,
        message: msg,
        syncedWorkouts: syncedWorkouts,
        syncedWeights: syncedWeights,
        syncedPlans: syncedPlans,
        syncedTemplates: syncedTemplates,
        syncedExercises: syncedExercises,
      );
    } catch (e) {
      debugPrint('❌ Sync error: $e');
      _setStatus(SyncStatus.error, '❌ فشل');
      if (_retryCount < _maxRetries) _scheduleRetry();
      return SyncResult(success: false, message: 'خطأ: $e');
    } finally {
      _isSyncing = false;
    }
  }

  // ═══════════════════════ Retry ═══════════════════════

  /// محاولتين لكل عنصر
  /// محاولتين لكل عنصر مع طباعة الأخطاء التفصيلية
  Future<bool> _trySync(Future<void> Function() op) async {
    for (int i = 1; i <= 2; i++) {
      try {
        await op();
        debugPrint('✅ Upload success (attempt $i)');
        return true;
      } catch (e, stack) {
        debugPrint('❌ Upload FAILED (attempt $i): $e');
        debugPrint('Stack: $stack');
        if (i < 2) {
          await Future.delayed(const Duration(seconds: 1));
        }
      }
    }
    return false;
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryCount++;
    final delay = Duration(seconds: 5 * _retryCount);
    debugPrint('🔄 Retry #$_retryCount in ${delay.inSeconds}s');
    _retryTimer = Timer(delay, () {
      if (canSync) _performSync(silent: true);
    });
  }

  // ═══════════════════════ Helpers ═══════════════════════

  Future<void> _updatePendingCount() async {
    if (_currentUserId == null) return;
    try {
      final w = await _dbService.getUnsyncedWorkouts(_currentUserId!);
      final bw = await _dbService.getUnsyncedBodyWeights(_currentUserId!);
      final t = await _dbService.getUnsyncedTemplates(_currentUserId!);
      final e = await _dbService.getUnsyncedCustomExercises(_currentUserId!);
      final p = await _dbService.getUnsyncedDayPlans(_currentUserId!);
      _pendingCount = w.length + bw.length + t.length + e.length + p.length;
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Pending count error: $e');
    }
  }

  void _setStatus(SyncStatus status, String message) {
    _status = status;
    _lastMessage = message;
    notifyListeners();
  }

  void cleanup() {
    _connectivitySub?.cancel();
    _retryTimer?.cancel();
    _autoSyncTimer?.cancel();
    _currentUserId = null;
    _pendingCount = 0;
    _lastSyncDate = null;
    _status = SyncStatus.idle;
    _lastMessage = '';
    _previousOnlineStatus = null;
    _retryCount = 0;
    _isSyncing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _retryTimer?.cancel();
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}