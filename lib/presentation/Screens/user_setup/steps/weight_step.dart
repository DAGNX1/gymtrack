import 'package:flutter/material.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

class WeightStep extends StatefulWidget {
  final double? initialValue;
  final Function(double) onNext;

  const WeightStep({super.key, this.initialValue, required this.onNext});

  @override
  State<WeightStep> createState() => _WeightStepState();
}

class _WeightStepState extends State<WeightStep> {
  late double _weight;
  static const double _min = 30.0;
  static const double _max = 250.0;

  @override
  void initState() {
    super.initState();
    _weight = widget.initialValue ?? 70.0;
  }

  void _change(double delta) {
    final newWeight = _weight + delta;
    if (newWeight < _min || newWeight > _max) return;
    HapticHelper.selection();
    setState(() => _weight = newWeight);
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
                  color: AppTheme.secondaryColor.withAlpha(77), width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ControlButton(
                  icon: Icons.remove,
                  color: AppTheme.secondaryColor,
                  onPressed: () => _change(-1),
                  onLongPress: () => _change(-5),
                ),
                Column(
                  children: [
                    Text(
                      _weight.toStringAsFixed(
                          _weight == _weight.roundToDouble() ? 0 : 1),
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                    const Text('كيلوجرام',
                        style: TextStyle(
                            fontSize: 14, color: AppTheme.textSecondary)),
                  ],
                ),
                _ControlButton(
                  icon: Icons.add,
                  color: AppTheme.secondaryColor,
                  onPressed: () => _change(1),
                  onLongPress: () => _change(5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.secondaryColor,
              inactiveTrackColor: AppTheme.secondaryColor.withAlpha(51),
              thumbColor: AppTheme.secondaryColor,
              overlayColor: AppTheme.secondaryColor.withAlpha(51),
            ),
            child: Slider(
              value: _weight,
              min: _min,
              max: _max,
              divisions: ((_max - _min) * 2).toInt(),
              label: '${_weight.toStringAsFixed(1)} كجم',
              onChanged: (value) => setState(() => _weight = value),
              onChangeEnd: (_) => HapticHelper.selection(),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$_min كجم',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
              Text('$_max كجم',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline,
                    color: AppTheme.secondaryColor.withAlpha(204), size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'اضغط مطول على +/- للتغيير السريع',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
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
        onPressed: () {
          HapticHelper.success();
          widget.onNext(_weight);
        },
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
        width: 50, height: 50,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withAlpha(77), blurRadius: 8)
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }
}