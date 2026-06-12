import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';

/// عرض الـ Avatar مع الاسم والإيميل + زرار التعديل
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({super.key});

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  // ⭐ مفتاح فريد للصورة - يتغير لما تتحدث الصورة
  Key _imageKey = UniqueKey();

  /// التعامل مع الضغط على الصورة
  Future<void> _handleImageTap(BuildContext context, UserModel user) async {
    HapticHelper.light();

    // لو فيه صورة (محلية أو من Google)
    if (user.localImagePath != null ||
        (user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty)) {
      _showImageOptions(context);
    } else {
      await _pickImage(context);
    }
  }

  /// عرض خيارات الصورة (تغيير/حذف)
  void _showImageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(
                Icons.photo_library,
                color: AppTheme.primaryColor,
              ),
              title: const Text('تغيير الصورة'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickImage(context);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppTheme.errorColor,
              ),
              title: const Text(
                'حذف الصورة',
                style: TextStyle(color: AppTheme.errorColor),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await _removeImage(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// اختيار صورة جديدة
  Future<void> _pickImage(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final success = await auth.updateProfileImage();

    if (success && mounted) {
      HapticHelper.success();

      // ⭐ غير الـ key عشان الصورة تتحدث
      setState(() {
        _imageKey = UniqueKey();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم تحديث الصورة'),
          backgroundColor: AppTheme.secondaryColor,
          duration: Duration(seconds: 2),
        ),
      );
    } else if (mounted) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ فشل تحديث الصورة'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  /// حذف الصورة
  Future<void> _removeImage(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('حذف الصورة'),
        content: const Text('هل تريد حذف صورتك الشخصية؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.removeProfileImage();

    if (success && mounted) {
      HapticHelper.success();

      // ⭐ غير الـ key
      setState(() {
        _imageKey = UniqueKey();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🗑️ تم حذف الصورة'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        if (user == null) return const SizedBox.shrink();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // الصورة + زرار الكاميرا
                Stack(
                  children: [
                    // الـ Avatar
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [
                            AppTheme.primaryColor,
                            AppTheme.secondaryColor,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withAlpha(77),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _buildImage(user),
                      ),
                    ),

                    // Loading indicator
                    if (auth.isUploadingImage)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withAlpha(128),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          ),
                        ),
                      ),

                    // زرار الكاميرا
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () => _handleImageTap(context, user),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.surfaceColor,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(77),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // الاسم
                Text(
                  user.username.isEmpty ? 'مستخدم' : user.username,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),

                // الإيميل
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),

                // الهدف (badge)
                if (user.goal != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withAlpha(38),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          user.goal!.icon,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          user.goal!.displayName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// ⭐ بناء الصورة بأولوية:
  /// 1. صورة محلية (لو موجودة)
  /// 2. صورة من URL (Google أو غيره)
  /// 3. أول حرف من الاسم
  Widget _buildImage(UserModel user) {
    debugPrint('🖼️ Building image for user: ${user.email}');
    debugPrint('📁 Local path: ${user.localImagePath}');
    debugPrint('🌐 Profile URL: ${user.profileImageUrl}');

    // 1. صورة محلية أولاً (الأولوية القصوى)
    if (user.localImagePath != null && user.localImagePath!.isNotEmpty) {
      final file = File(user.localImagePath!);
      if (file.existsSync()) {
        debugPrint('✅ Showing local image');
        return Image.file(
          file,
          key: _imageKey, // ⭐ مفتاح فريد
          fit: BoxFit.cover,
          width: 100,
          height: 100,
          cacheWidth: 200, // ⭐ مهم للأداء
          cacheHeight: 200,
          errorBuilder: (_, error, ___) {
            debugPrint('❌ Error loading local image: $error');
            return _buildNetworkOrInitial(user);
          },
        );
      } else {
        debugPrint('⚠️ Local file not found at: ${user.localImagePath}');
      }
    }

    // 2. لو مفيش محلية، استخدم URL
    return _buildNetworkOrInitial(user);
  }

  /// بناء صورة من URL أو الـ initial
  Widget _buildNetworkOrInitial(UserModel user) {
    if (user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty) {
      debugPrint('🌐 Showing network image: ${user.profileImageUrl}');
      return Image.network(
        user.profileImageUrl!,
        key: ValueKey(user.profileImageUrl),
        fit: BoxFit.cover,
        width: 100,
        height: 100,
        cacheWidth: 200,
        cacheHeight: 200,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: Colors.black.withAlpha(51),
            child: Center(
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                    progress.expectedTotalBytes!
                    : null,
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (_, error, ___) {
          debugPrint('❌ Error loading network image: $error');
          return _buildInitial(user);
        },
      );
    }

    // 3. الـ initial
    debugPrint('📝 Showing initial');
    return _buildInitial(user);
  }

  /// عرض أول حرف من اسم المستخدم
  Widget _buildInitial(UserModel user) {
    return Center(
      child: Text(
        user.username.isNotEmpty
            ? user.username[0].toUpperCase()
            : user.email.isNotEmpty
            ? user.email[0].toUpperCase()
            : '?',
        style: const TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}