import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// نتيجة عملية الصورة
class ImageResult {
  final bool success;
  final String? localPath;
  final String? error;

  const ImageResult({
    required this.success,
    this.localPath,
    this.error,
  });
}

/// خدمة إدارة صور الـ Profile (محلية فقط)
///
/// 📋 المنطق:
/// - الصور بتتحفظ على الجهاز فقط
/// - مفيش رفع لـ Firebase Storage (محتاج Blaze plan)
/// - لو المستخدم غيّر الموبايل، الصورة هتختفي
///   (بس باقي البيانات في Firestore هتفضل)
class ImageStorageService {
  static final ImageStorageService _instance =
  ImageStorageService._internal();
  factory ImageStorageService() => _instance;
  ImageStorageService._internal();

  final ImagePicker _picker = ImagePicker();

  // ═══════════════════════ Pick Image ═══════════════════════

  Future<XFile?> pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      return picked;
    } catch (e) {
      debugPrint('❌ Error picking image: $e');
      return null;
    }
  }

  // ═══════════════════════ Save Locally ═══════════════════════

  Future<String?> saveLocally({
    required String userId,
    required File sourceFile,
  }) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName =
          'profile_${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final localPath = path.join(appDir.path, fileName);

      final savedFile = await sourceFile.copy(localPath);

      debugPrint('💾 Image saved locally: ${savedFile.path}');
      return savedFile.path;
    } catch (e) {
      debugPrint('❌ Error saving image locally: $e');
      return null;
    }
  }

  // ═══════════════════════ Delete ═══════════════════════

  Future<void> deleteLocal(String? localPath) async {
    if (localPath == null) return;

    try {
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
        debugPrint('🗑️ Local image deleted');
      }
    } catch (e) {
      debugPrint('❌ Error deleting local image: $e');
    }
  }

  // ═══════════════════════ Combined Method ═══════════════════════

  /// اختيار وحفظ الصورة محلياً
  Future<ImageResult> pickAndSave({
    required String userId,
    String? oldLocalPath,
  }) async {
    try {
      // 1. اختار صورة
      final picked = await pickImage();
      if (picked == null) {
        return const ImageResult(
          success: false,
          error: 'لم يتم اختيار صورة',
        );
      }

      final sourceFile = File(picked.path);

      // 2. احفظ محلياً
      final localPath = await saveLocally(
        userId: userId,
        sourceFile: sourceFile,
      );

      if (localPath == null) {
        return const ImageResult(
          success: false,
          error: 'فشل حفظ الصورة',
        );
      }

      // 3. احذف القديمة
      if (oldLocalPath != null && oldLocalPath != localPath) {
        await deleteLocal(oldLocalPath);
      }

      return ImageResult(
        success: true,
        localPath: localPath,
      );
    } catch (e) {
      return ImageResult(
        success: false,
        error: 'خطأ: $e',
      );
    }
  }
}