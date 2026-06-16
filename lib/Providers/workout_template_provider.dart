// 📍 المسار: lib/Providers/workout_template_provider.dart

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/models/workout_template_model.dart';
import '../data/services/database_service.dart';
import '../data/services/sync_service.dart';

/// Provider لإدارة قوالب التمارين
class WorkoutTemplateProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final SyncService _syncService = SyncService();
  static const _uuid = Uuid();

  // ═══════════════════════ State ═══════════════════════
  List<WorkoutTemplate> _templates = [];
  bool _isLoading = false;

  // ═══════════════════════ Getters ═══════════════════════
  List<WorkoutTemplate> get templates => _templates;
  bool get isLoading => _isLoading;

  /// عدد القوالب
  int get templatesCount => _templates.length;

  /// هل عنده قوالب؟
  bool get hasTemplates => _templates.isNotEmpty;

  /// القوالب مرتبة بآخر استخدام (الأقدم في الأعلى = الأولوية للتمرين)
  List<WorkoutTemplate> get sortedByPriority {
    final sorted = List<WorkoutTemplate>.from(_templates);
    sorted.sort((a, b) {
      // القوالب اللي ما اتعملش (lastUsedAt = null) في الأخير
      if (a.lastUsedAt == null && b.lastUsedAt == null) return 0;
      if (a.lastUsedAt == null) return 1;
      if (b.lastUsedAt == null) return -1;

      // الأقدم في الأعلى (الأولوية للتمرين)
      return a.lastUsedAt!.compareTo(b.lastUsedAt!);
    });
    return sorted;
  }

  /// القوالب المتأخرة (أكتر من 7 أيام)
  List<WorkoutTemplate> get overdueTemplates {
    return _templates.where((t) => t.isOverdue).toList();
  }

  // ═══════════════════════ Load ═══════════════════════

  /// تحميل القوالب من المحلي + Firebase
  Future<void> loadTemplates(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. حمل من المحلي
      _templates = await _dbService.getTemplates(userId);

      // 2. مزامنة من Firebase
      await _syncFromFirestore(userId);

      debugPrint('📂 Loaded ${_templates.length} templates');
    } catch (e) {
      debugPrint('❌ Error loading templates: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// مزامنة من Firebase
  Future<void> _syncFromFirestore(String userId) async {
    try {
      await _dbService.downloadTemplates(userId);

      // إعادة التحميل من المحلي بعد المزامنة
      _templates = await _dbService.getTemplates(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error syncing templates: $e');
    }
  }

  // ═══════════════════════ Create ═══════════════════════

  /// إنشاء قالب جديد
  Future<bool> createTemplate({
    required String userId,
    required String name,
    String? description,
    String colorHex = '#1E88E5',
    String icon = '💪',
    required List<TemplateExercise> exercises,
  }) async {
    try {
      // تحقق من التكرار
      final exists = _templates.any(
            (t) => t.name.trim().toLowerCase() == name.trim().toLowerCase(),
      );

      if (exists) {
        debugPrint('❌ Template with this name already exists');
        return false;
      }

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
      );

      // حفظ محلي
      await _dbService.saveTemplate(template);

      _templates.insert(0, template);
      notifyListeners();

      // رفع لـ Firebase
      await _dbService.uploadTemplate(template);
      await _syncService.notifyDataChanged();

      debugPrint('✅ Template created: $name');
      return true;
    } catch (e) {
      debugPrint('❌ Error creating template: $e');
      return false;
    }
  }

  // ═══════════════════════ Update ═══════════════════════

  /// تحديث قالب موجود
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

      // تحقق من التكرار لو الاسم تغير
      if (name != null && name != _templates[index].name) {
        final exists = _templates.any(
              (t) =>
          t.id != templateId &&
              t.name.trim().toLowerCase() == name.trim().toLowerCase(),
        );

        if (exists) {
          debugPrint('❌ Template name already exists');
          return false;
        }
      }

      final updated = _templates[index].copyWith(
        name: name?.trim(),
        description: description?.trim(),
        colorHex: colorHex,
        icon: icon,
        exercises: exercises,
      );

      // حفظ محلي
      await _dbService.saveTemplate(updated);

      _templates[index] = updated;
      notifyListeners();

      // رفع لـ Firebase
      await _dbService.uploadTemplate(updated);
      await _syncService.notifyDataChanged();

      debugPrint('✅ Template updated: ${updated.name}');
      return true;
    } catch (e) {
      debugPrint('❌ Error updating template: $e');
      return false;
    }
  }

  // ═══════════════════════ Delete ═══════════════════════

  /// حذف قالب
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

  /// تحديث آخر استخدام للقالب (بعد إكمال تمرين)
  Future<void> markTemplateUsed(String templateId) async {
    try {
      await _dbService.updateTemplateLastUsed(templateId);

      // تحديث المحلي
      final index = _templates.indexWhere((t) => t.id == templateId);
      if (index != -1) {
        final template = _templates[index];
        _templates[index] = template.copyWith(
          lastUsedAt: DateTime.now(),
          timesUsed: template.timesUsed + 1,
        );

        // رفع لـ Firebase
        await _dbService.uploadTemplate(_templates[index]);

        notifyListeners();
        debugPrint('✅ Template marked as used: ${template.name}');
      }
    } catch (e) {
      debugPrint('❌ Error marking template used: $e');
    }
  }

  // ═══════════════════════ Get ═══════════════════════

  /// جلب قالب معين بالـ ID
  WorkoutTemplate? getTemplateById(String id) {
    try {
      return _templates.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  /// تحديث آخر أوزان للتمرين في القالب (بعد إكمال تمرين)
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

      final updated = template.copyWith(exercises: updatedExercises);

      await _dbService.saveTemplate(updated);
      await _dbService.uploadTemplate(updated);

      _templates[index] = updated;
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error updating last weights: $e');
    }
  }

  // ═══════════════════════ Clear ═══════════════════════

  /// تنظيف عند تسجيل الخروج
  void clear() {
    _templates = [];
    _isLoading = false;
    notifyListeners();
  }
}