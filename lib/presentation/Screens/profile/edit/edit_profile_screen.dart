import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';

/// شاشة تعديل البروفايل
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  Gender? _gender;
  DateTime? _birthday;
  FitnessGoal? _goal;
  int? _weeklyTarget;

  bool _isSaving = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUserData());
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _loadUserData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user == null) return;

    _usernameController.text = user.username;
    _heightController.text = user.height?.toStringAsFixed(0) ?? '';
    _weightController.text = user.initialWeight?.toStringAsFixed(1) ?? '';

    setState(() {
      _gender = user.gender;
      _birthday = user.birthday;
      _goal = user.goal;
      _weeklyTarget = user.weeklyTarget;
    });

    _usernameController.addListener(_onChanged);
    _heightController.addListener(_onChanged);
    _weightController.addListener(_onChanged);
  }

  void _onChanged() {
    if (!_hasChanges && mounted) {
      setState(() => _hasChanges = true);
    }
  }

  Future<void> _pickBirthday() async {
    HapticHelper.light();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 18),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 10),
      locale: const Locale('ar'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              surface: AppTheme.surfaceColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      HapticHelper.selection();
      setState(() {
        _birthday = picked;
        _hasChanges = true;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      HapticHelper.error();
      return;
    }

    if (_gender == null) {
      _showError('اختار الجنس');
      return;
    }

    if (_birthday == null) {
      _showError('اختار تاريخ الميلاد');
      return;
    }

    if (_goal == null) {
      _showError('اختار الهدف');
      return;
    }

    if (_weeklyTarget == null) {
      _showError('اختار عدد أيام التمرين');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      final success = await auth.updateProfile(
        username: _usernameController.text.trim(),
        gender: _gender,
        birthday: _birthday,
        height: double.tryParse(_heightController.text),
        initialWeight: double.tryParse(_weightController.text),
        goal: _goal,
        weeklyTarget: _weeklyTarget,
      );

      if (success && mounted) {
        HapticHelper.success();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم حفظ التعديلات'),
            backgroundColor: AppTheme.secondaryColor,
          ),
        );
        Navigator.pop(context);
      } else if (mounted) {
        _showError('فشل حفظ التعديلات');
      }
    } catch (e) {
      _showError('خطأ: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    HapticHelper.error();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  Future<bool> _confirmExit() async {
    if (!_hasChanges) return true;
    HapticHelper.medium();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppTheme.accentOrange),
            SizedBox(width: 8),
            Text('تغييرات غير محفوظة'),
          ],
        ),
        content: const Text('في تعديلات لسه ما اتحفظتش. عايز تخرج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text(
              'خروج بدون حفظ',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('احفظ واخرج'),
          ),
        ],
      ),
    );

    if (result == 'save') {
      await _save();
      return false;
    }
    return result == 'discard';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _confirmExit();
        if (shouldPop && mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تعديل البروفايل'),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.secondaryColor,
                  ),
                )
                    : const Icon(
                  Icons.save,
                  color: AppTheme.secondaryColor,
                  size: 20,
                ),
                label: const Text(
                  'حفظ',
                  style: TextStyle(
                    color: AppTheme.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Username
              const _SectionTitle(
                icon: Icons.person,
                title: 'الاسم',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  hintText: 'اسمك',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'اكتب اسمك';
                  }
                  if (value.trim().length < 2) {
                    return 'الاسم قصير جداً';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Gender
              const _SectionTitle(
                icon: Icons.wc,
                title: 'الجنس',
              ),
              const SizedBox(height: 8),
              Row(
                children: Gender.values.map((gender) {
                  final isSelected = _gender == gender;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: gender == Gender.values.first ? 8 : 0,
                      ),
                      child: GestureDetector(
                        onTap: () {
                          HapticHelper.selection();
                          setState(() {
                            _gender = gender;
                            _hasChanges = true;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                gender.icon,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                gender.displayName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Birthday
              const _SectionTitle(
                icon: Icons.cake,
                title: 'تاريخ الميلاد',
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickBirthday,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _birthday != null
                            ? DateFormat('dd MMMM yyyy', 'ar')
                            .format(_birthday!)
                            : 'اضغط لاختيار التاريخ',
                        style: TextStyle(
                          fontSize: 14,
                          color: _birthday != null
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Height & Weight
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionTitle(
                          icon: Icons.height,
                          title: 'الطول (سم)',
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: '170',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'الطول مطلوب';
                            }
                            final h = double.tryParse(value);
                            if (h == null || h < 100 || h > 250) {
                              return 'بين 100-250';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionTitle(
                          icon: Icons.monitor_weight,
                          title: 'الوزن (كجم)',
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _weightController,
                          keyboardType:
                          const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            hintText: '70',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'الوزن مطلوب';
                            }
                            final w = double.tryParse(value);
                            if (w == null || w < 30 || w > 250) {
                              return 'بين 30-250';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Goal
              const _SectionTitle(
                icon: Icons.flag,
                title: 'الهدف',
              ),
              const SizedBox(height: 8),
              ...FitnessGoal.values.map((goal) {
                final isSelected = _goal == goal;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      HapticHelper.selection();
                      setState(() {
                        _goal = goal;
                        _hasChanges = true;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor.withAlpha(51)
                            : AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            goal.icon,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              goal.displayName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? AppTheme.primaryColor
                                    : AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),

              // Weekly Target
              const _SectionTitle(
                icon: Icons.calendar_today,
                title: 'أيام التمرين/أسبوع',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: List.generate(7, (index) {
                  final days = index + 1;
                  final isSelected = _weeklyTarget == days;
                  return GestureDetector(
                    onTap: () {
                      HapticHelper.selection();
                      setState(() {
                        _weeklyTarget = days;
                        _hasChanges = true;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : Colors.transparent,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '$days',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

/// عنوان قسم
class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}