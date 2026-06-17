import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';

class ProfileAvatar extends StatefulWidget {
  final double radius;
  final bool showEditButton;

  const ProfileAvatar({
    super.key,
    this.radius = 60,
    this.showEditButton = true,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  Key _imageKey = UniqueKey();

  Future<void> _showOptions(BuildContext context) async {
    HapticHelper.light();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withAlpha(51),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.photo_library,
                  color: AppTheme.primaryColor),
              title: const Text('اختيار من المعرض'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined,
                  color: AppTheme.secondaryColor),
              title: const Text('استخدام صورة Google'),
              onTap: () async {
                Navigator.pop(ctx);
                await _syncGoogleImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline,
                  color: AppTheme.errorColor),
              title: const Text('حذف الصورة',
                  style: TextStyle(color: AppTheme.errorColor)),
              onTap: () async {
                Navigator.pop(ctx);
                await _removeImage();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.updateProfileImage();
    if (!mounted) return;
    if (success) {
      HapticHelper.success();
      setState(() => _imageKey = UniqueKey());
      _showSnackBar('✅ تم تحديث الصورة', AppTheme.secondaryColor);
    } else {
      HapticHelper.error();
    }
  }

  Future<void> _syncGoogleImage() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.syncGoogleProfileImage();
    if (!mounted) return;
    if (success) {
      HapticHelper.success();
      setState(() => _imageKey = UniqueKey());
      _showSnackBar('✅ تم مزامنة صورة Google', AppTheme.secondaryColor);
    } else {
      HapticHelper.error();
      _showSnackBar(
          '❌ لا توجد صورة في حساب Google', AppTheme.errorColor);
    }
  }

  Future<void> _removeImage() async {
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
                backgroundColor: AppTheme.errorColor),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.removeProfileImage();
    if (!mounted) return;
    if (success) {
      HapticHelper.success();
      setState(() => _imageKey = UniqueKey());
      _showSnackBar('🗑️ تم حذف الصورة', AppTheme.errorColor);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  ImageProvider? _getAvatarImage(UserModel? user) {
    if (user == null) return null;
    if (user.localImagePath != null) {
      final file = File(user.localImagePath!);
      if (file.existsSync()) return FileImage(file);
    }
    if (user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty) {
      return NetworkImage(user.profileImageUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        final avatarImage = _getAvatarImage(user);

        return Center(
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppTheme.primaryColor.withAlpha(51),
                      width: 4),
                ),
                child: CircleAvatar(
                  key: _imageKey,
                  radius: widget.radius,
                  backgroundColor: AppTheme.cardColor,
                  backgroundImage: avatarImage,
                  child: avatarImage == null
                      ? Text(
                    user?.username.isNotEmpty == true
                        ? user!.username[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      fontSize: widget.radius * 0.8,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  )
                      : null,
                ),
              ),
              if (widget.showEditButton)
                Positioned(
                  bottom: 0, right: 0,
                  child: GestureDetector(
                    onTap: () => _showOptions(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: auth.isUploadingImage
                          ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                          : const Icon(Icons.camera_alt,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}