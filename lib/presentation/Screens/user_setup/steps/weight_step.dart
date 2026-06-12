import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 4: اختيار الوزن الحالي
class WeightStep extends StatefulWidget {
  final double? initialValue;
  final Function(double) onNext;

  const WeightStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<WeightStep> createState() => _WeightStepState();
}

class _WeightStepState extends State<WeightStep> {
  late double _weight;
  String _error = '';

  // الحدود
  static const double _minWeight = 30.0;
  static const double _maxWeight = 250.0;
  static const double _defaultWeight = 70.0;

  @override
  void initState() {
    super.initState();
    _weight = widget.initialValue ?? _defaultWeight;
  }

  void _changeWeight(double delta) {
    final newWeight = _weight + delta;
    if (newWeight < _minWeight || newWeight > _maxWeight) return;

    HapticHelper.selection();
    setState(() {
      _weight = newWeight;
      _error = '';
    });
  }

  void _handleNext() {
    if (_weight < _minWeight || _weight > _maxWeight) {
      setState(() => _error = 'الوزن لازم يكون بين $_minWeight و $_maxWeight كجم');
      HapticHelper.error();
      return;
    }

    HapticHelper.success();
    widget.onNext(_weight);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.monitor_weight_outlined,
      title: 'وزنك الحالي؟',
      description: 'هنتابع تطور وزنك مع الوقت ⚖️',
      iconColor: AppTheme.secondaryColor,
      content: Column(
        children: [
          // عرض الوزن مع أزرار +/-
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.secondaryColor.withAlpha(51),
                  AppTheme.secondaryColor.withAlpha(13),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.secondaryColor.withAlpha(77),
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // زرار -
                _ControlButton(
                  icon: Icons.remove,
                  onPressed: () => _changeWeight(-1),
                  onLongPress: () => _changeWeight(-5),
                ),

                // العرض
                Column(
                  children: [
                    Text(
                      _weight.toStringAsFixed(_weight == _weight.roundToDouble() ? 0 : 1),
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                    const Text(
                      'كيلوجرام',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),

                // زرار +
                _ControlButton(
                  icon: Icons.add,
                  onPressed: () => _changeWeight(1),
                  onLongPress: () => _changeWeight(5),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Slider للتحكم السريع
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppTheme.secondaryColor,
                inactiveTrackColor: AppTheme.secondaryColor.withAlpha(51),
                thumbColor: AppTheme.secondaryColor,
                overlayColor: AppTheme.secondaryColor.withAlpha(51),
                valueIndicatorColor: AppTheme.secondaryColor,
              ),
              child: Slider(
                value: _weight,
                min: _minWeight,
                max: _maxWeight,
                divisions: ((_maxWeight - _minWeight) * 2).toInt(),
                label: '${_weight.toStringAsFixed(1)} كجم',
                onChanged: (value) {
                  setState(() => _weight = value);
                },
                onChangeEnd: (_) => HapticHelper.selection(),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // الحدود
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_minWeight كجم',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                '$_maxWeight كجم',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),

          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: const TextStyle(
                color: AppTheme.errorColor,
                fontSize: 13,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // معلومة
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.secondaryColor.withAlpha(204),
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'اضغط مطول على +/- للتغيير السريع',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomButton: SetupButton(
        label: 'التالي',
        icon: Icons.arrow_forward,
        onPressed: _handleNext,
      ),
    );
  }
}

/// زرار + و -
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  const _ControlButton({
    required this.icon,
    required this.onPressed,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      onLongPress: onLongPress,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: AppTheme.secondaryColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.secondaryColor.withAlpha(77),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }
}