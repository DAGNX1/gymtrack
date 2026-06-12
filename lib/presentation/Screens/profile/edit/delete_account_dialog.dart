import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../../../Providers/auth_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../../../../core/Utils/page_transitions.dart';
import '../../auth/login_screen.dart';

class DeleteAccountDialog {
  static Future<void> show(BuildContext context) async {
    HapticHelper.medium();

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;

    final isEmailUser = firebaseUser.providerData
        .any((info) => info.providerId == 'password');

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _DeleteAccountDialogWidget(
        isEmailUser: isEmailUser,
      ),
    );
  }
}

class _DeleteAccountDialogWidget extends StatefulWidget {
  final bool isEmailUser;

  const _DeleteAccountDialogWidget({required this.isEmailUser});

  @override
  State<_DeleteAccountDialogWidget> createState() =>
      _DeleteAccountDialogWidgetState();
}

class _DeleteAccountDialogWidgetState
    extends State<_DeleteAccountDialogWidget> {
  final _confirmController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isDeleting = false;
  bool _obscurePassword = true;
  String? _error;

  static const String _confirmWord = 'حذف';

  bool get _isValid {
    if (_confirmController.text.trim() != _confirmWord) return false;
    if (widget.isEmailUser && _passwordController.text.isEmpty) {
      return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _confirmController.addListener(_onChanged);
    _passwordController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _confirmController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() => _error = null);
  }

  Future<void> _handleDelete() async {
    if (!_isValid) return;

    HapticHelper.heavy();
    setState(() {
      _isDeleting = true;
      _error = null;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);

    try {
      final success = await auth.deleteAccount(
        password: widget.isEmailUser ? _passwordController.text : null,
      );

      if (success && mounted) {
        HapticHelper.success();

        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('✅ تم حذف الحساب بنجاح'),
              ],
            ),
            backgroundColor: AppTheme.secondaryColor,
            duration: Duration(seconds: 3),
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          PageTransitions.fade(const LoginScreen()),
              (route) => false,
        );
      } else if (mounted) {
        HapticHelper.error();
        setState(() {
          _isDeleting = false;
          _error = auth.error ?? 'فشل حذف الحساب';
        });
      }
    } catch (e) {
      if (mounted) {
        HapticHelper.error();
        setState(() {
          _isDeleting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withAlpha(38),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.errorColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'حذف الحساب',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.errorColor,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // تحذير
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppTheme.errorColor.withAlpha(77),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '⚠️ تحذير: هذا الإجراء نهائي!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.errorColor,
                      fontSize: 13,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'سيتم حذف:',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '• حسابك بالكامل\n'
                        '• كل تمارينك المسجلة\n'
                        '• سجل أوزانك\n'
                        '• خطتك الأسبوعية\n'
                        '• إنجازاتك\n'
                        '• صورتك الشخصية',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (widget.isEmailUser) ...[
              const Text(
                'كلمة المرور:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                enabled: !_isDeleting,
                decoration: InputDecoration(
                  hintText: 'أدخل كلمة المرور',
                  prefixIcon: const Icon(Icons.lock_outline, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      size: 18,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            const Text(
              'للتأكيد، اكتب كلمة "حذف":',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmController,
              enabled: !_isDeleting,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.errorColor,
              ),
              decoration: InputDecoration(
                hintText: _confirmWord,
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary.withAlpha(128),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppTheme.errorColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppTheme.errorColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting
              ? null
              : () {
            HapticHelper.light();
            Navigator.pop(context);
          },
          child: const Text('إلغاء'),
        ),
        ElevatedButton.icon(
          onPressed: (_isValid && !_isDeleting) ? _handleDelete : null,
          icon: _isDeleting
              ? const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(Icons.delete_forever, size: 18),
          label: Text(_isDeleting ? 'جاري الحذف...' : 'حذف نهائي'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.errorColor,
            disabledBackgroundColor: AppTheme.errorColor.withAlpha(77),
          ),
        ),
      ],
    );
  }
}