import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../app/di/injection_container.dart';
import '../data/models/workout_template_model.dart';
import '../data/services/database_service.dart';
import '../data/services/sync_service.dart';

class WorkoutTemplateProvider extends ChangeNotifier {
  final DatabaseService _dbService = sl<DatabaseService>();
  final SyncService _syncService = sl<SyncService>();
  static const _uuid = Uuid();

  List<WorkoutTemplate> _templates = [];
  bool _isLoading = false;

  List<WorkoutTemplate> get templates => _templates;
  bool get isLoading => _isLoading;
  int get templatesCount => _templates.length;
  bool get hasTemplates => _templates.isNotEmpty;

  List<WorkoutTemplate> get sortedByPriority {
    final sorted = List<WorkoutTemplate>.from(_templates);
    sorted.sort((a, b) {
      if (a.lastUsedAt == null && b.lastUsedAt == null) return 0;
      if (a.lastUsedAt == null) return 1;
      if (b.lastUsedAt == null) return -1;
      return a.lastUsedAt!.compareTo(b.lastUsedAt!);
    });
    return sorted;
  }

  List<WorkoutTemplate> get overdueTemplates =>
      _templates.where((t) => t.isOverdue).toList();

  // ═══════════════════════ Load ═══════════════════════

  /// ⭐ يحمل من المحلي بس - مش بيروح Firebase
  Future<void> loadTemplates(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // ⭐ حمل من SQLite بس (سريع ومش محتاج نت)
      _templates = await _dbService.getTemplates(userId);
      debugPrint('📂 Loaded ${_templates.length} templates from local');
    } catch (e) {
      debugPrint('❌ Error loading templates: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // ═══════════════════════ Create ═══════════════════════

  Future<bool> createTemplate({
    required String userId,
    required String name,
    String? description,
    String colorHex = '#1E88E5',
    String icon = '💪',
    required List<TemplateExercise> exercises,
  }) async {
    try {
      final exists = _templates.any(
            (t) => t.name.trim().toLowerCase() == name.trim().toLowerCase(),
      );
      if (exists) return false;

      final template = WorkoutTemplate(
        id: _uuid.v4(),
        userId: userId,
        name: name.trim(),
        description: description?.trim(),
        colorHex: colorHex,
        icon: icon,
        exercises: exercises,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isSynced: false,
      );

      // ⭐ 1. حفظ محلي فوري
      await _dbService.saveTemplate(template);
      _templates.insert(0, template);
      notifyListeners();

      // ⭐ 2. إخطار الـ SyncService → هيرفع لو في نت
      await _syncService.notifyDataChanged();

      debugPrint('✅ Template created locally: $name');
      return true;
    } catch (e) {
      debugPrint('❌ Error creating template: $e');
      return false;
    }
  }

  // ═══════════════════════ Update ═══════════════════════

  Future<bool> updateTemplate({
    required String templateId,
    String? name,
    String? description,
    String? colorHex,
    String? icon,
    List<TemplateExercise>? exercises,
  }) async {
    try {
      final index = _templates.indexWhere((t) => t.id == templateId);
      if (index == -1) return false;

      if (name != null && name != _templates[index].name) {
        final exists = _templates.any(
              (t) =>
          t.id != templateId &&
              t.name.trim().toLowerCase() == name.trim().toLowerCase(),
        );
        if (exists) return false;
      }

      final updated = _templates[index].copyWith(
        name: name?.trim(),
        description: description?.trim(),
        colorHex: colorHex,
        icon: icon,
        exercises: exercises,
        isSynced: false, // ⭐ مش متزامن لسه
      );

      // ⭐ 1. حفظ محلي فوري
      await _dbService.saveTemplate(updated);
      _templates[index] = updated;
      notifyListeners();

      // ⭐ 2. إخطار الـ SyncService
      await _syncService.notifyDataChanged();

      debugPrint('✅ Template updated locally: ${updated.name}');
      return true;
    } catch (e) {
      debugPrint('❌ Error updating template: $e');
      return false;
    }
  }

  // ═══════════════════════ Delete ═══════════════════════

  Future<bool> deleteTemplate(String templateId, String userId) async {
    try {
      await _dbService.deleteTemplate(templateId, userId);
      _templates.removeWhere((t) => t.id == templateId);
      notifyListeners();
      debugPrint('🗑️ Template deleted: $templateId');
      return true;
    } catch (e) {
      debugPrint('❌ Error deleting template: $e');
      return false;
    }
  }

  // ═══════════════════════ Mark Used ═══════════════════════

  Future<void> markTemplateUsed(String templateId) async {
    try {
      final index = _templates.indexWhere((t) => t.id == templateId);
      if (index == -1) return;

      final template = _templates[index];
      final updated = template.copyWith(
        lastUsedAt: DateTime.now(),
        timesUsed: template.timesUsed + 1,
        isSynced: false,
      );

      // ⭐ حفظ محلي فوري
      await _dbService.saveTemplate(updated);
      _templates[index] = updated;
      notifyListeners();

      // ⭐ إخطار الـ SyncService
      await _syncService.notifyDataChanged();

      debugPrint('✅ Template marked as used: ${template.name}');
    } catch (e) {
      debugPrint('❌ Error marking template used: $e');
    }
  }

  // ═══════════════════════ Get ═══════════════════════

  WorkoutTemplate? getTemplateById(String id) {
    try {
      return _templates.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateLastWeights({
    required String templateId,
    required String exerciseName,
    required double lastWeight,
    required int lastReps,
    required List<LastSetPerformance> lastSetsPerformance,
  }) async {
    try {
      final index = _templates.indexWhere((t) => t.id == templateId);
      if (index == -1) return;

      final template = _templates[index];
      final updatedExercises = template.exercises.map((ex) {
        if (ex.exerciseName == exerciseName) {
          return ex.copyWith(
            lastWeight: lastWeight,
            lastReps: lastReps,
            lastSetsPerformance: lastSetsPerformance,
          );
        }
        return ex;
      }).toList();

      final updated = template.copyWith(
        exercises: updatedExercises,
        isSynced: false,
      );

      // ⭐ حفظ محلي فوري
      await _dbService.saveTemplate(updated);
      _templates[index] = updated;
      notifyListeners();

      // ⭐ إخطار الـ SyncService
      await _syncService.notifyDataChanged();
    } catch (e) {
      debugPrint('❌ Error updating last weights: $e');
    }
  }

  // ═══════════════════════ Clear ═══════════════════════

  void clear() {
    _templates = [];
    _isLoading = false;
    notifyListeners();
  }
}