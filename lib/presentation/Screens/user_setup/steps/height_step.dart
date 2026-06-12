import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 5: اختيار الطول
class HeightStep extends StatefulWidget {
  final double? initialValue;
  final Function(double) onNext;

  const HeightStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<HeightStep> createState() => _HeightStepState();
}

class _HeightStepState extends State<HeightStep> {
  late double _height;
  String _error = '';

  static const double _minHeight = 100.0;
  static const double _maxHeight = 250.0;
  static const double _defaultHeight = 170.0;

  @override
  void initState() {
    super.initState();
    _height = widget.initialValue ?? _defaultHeight;
  }

  void _changeHeight(double delta) {
    final newHeight = _height + delta;
    if (newHeight < _minHeight || newHeight > _maxHeight) return;

    HapticHelper.selection();
    setState(() {
      _height = newHeight;
      _error = '';
    });
  }

  void _handleNext() {
    if (_height < _minHeight || _height > _maxHeight) {
      setState(() => _error = 'الطول لازم يكون بين $_minHeight و $_maxHeight سم');
      HapticHelper.error();
      return;
    }

    HapticHelper.success();
    widget.onNext(_height);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.height,
      title: 'طولك كام؟',
      description: 'محتاجين الطول لحساب BMI 📏',
      iconColor: Colors.purpleAccent,
      content: Column(
        children: [
          // عرض الطول مع أزرار +/-
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.purpleAccent.withAlpha(51),
                  Colors.purpleAccent.withAlpha(13),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.purpleAccent.withAlpha(77),
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // زرار -
                _ControlButton(
                  icon: Icons.remove,
                  color: Colors.purpleAccent,
                  onPressed: () => _changeHeight(-1),
                  onLongPress: () => _changeHeight(-5),
                ),

                // العرض
                Column(
                  children: [
                    Text(
                      _height.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: Colors.purpleAccent,
                      ),
                    ),
                    const Text(
                      'سنتيمتر',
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
                  color: Colors.purpleAccent,
                  onPressed: () => _changeHeight(1),
                  onLongPress: () => _changeHeight(5),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Slider
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.purpleAccent,
                inactiveTrackColor: Colors.purpleAccent.withAlpha(51),
                thumbColor: Colors.purpleAccent,
                overlayColor: Colors.purpleAccent.withAlpha(51),
                valueIndicatorColor: Colors.purpleAccent,
              ),
              child: Slider(
                value: _height,
                min: _minHeight,
                max: _maxHeight,
                divisions: (_maxHeight - _minHeight).toInt(),
                label: '${_height.toStringAsFixed(0)} سم',
                onChanged: (value) {
                  setState(() => _height = value);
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
                '$_minHeight سم',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                '$_maxHeight سم',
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

          // عرض الطول بالقدم/الإنش (إضافي)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Colors.purpleAccent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يساوي تقريباً ${(_height / 30.48).toStringAsFixed(1)} قدم',
                    style: const TextStyle(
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

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  const _ControlButton({
    required this.icon,
    required this.color,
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
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(77),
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