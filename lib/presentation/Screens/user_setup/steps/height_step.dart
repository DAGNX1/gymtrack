import 'package:flutter/material.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

class HeightStep extends StatefulWidget {
  final double? initialValue;
  final Function(double) onNext;

  const HeightStep({super.key, this.initialValue, required this.onNext});

  @override
  State<HeightStep> createState() => _HeightStepState();
}

class _HeightStepState extends State<HeightStep> {
  late double _height;
  static const double _min = 100.0;
  static const double _max = 250.0;

  @override
  void initState() {
    super.initState();
    _height = widget.initialValue ?? 170.0;
  }

  void _change(double delta) {
    final newHeight = _height + delta;
    if (newHeight < _min || newHeight > _max) return;
    HapticHelper.selection();
    setState(() => _height = newHeight);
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
                  color: Colors.purpleAccent.withAlpha(77), width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ControlButton(
                  icon: Icons.remove,
                  color: Colors.purpleAccent,
                  onPressed: () => _change(-1),
                  onLongPress: () => _change(-5),
                ),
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
                    const Text('سنتيمتر',
                        style: TextStyle(
                            fontSize: 14, color: AppTheme.textSecondary)),
                  ],
                ),
                _ControlButton(
                  icon: Icons.add,
                  color: Colors.purpleAccent,
                  onPressed: () => _change(1),
                  onLongPress: () => _change(5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.purpleAccent,
              inactiveTrackColor: Colors.purpleAccent.withAlpha(51),
              thumbColor: Colors.purpleAccent,
              overlayColor: Colors.purpleAccent.withAlpha(51),
            ),
            child: Slider(
              value: _height,
              min: _min,
              max: _max,
              divisions: (_max - _min).toInt(),
              label: '${_height.toStringAsFixed(0)} سم',
              onChanged: (value) => setState(() => _height = value),
              onChangeEnd: (_) => HapticHelper.selection(),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$_min سم',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
              Text('$_max سم',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Colors.purpleAccent, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يساوي تقريباً ${(_height / 30.48).toStringAsFixed(1)} قدم',
                    style: const TextStyle(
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
          widget.onNext(_height);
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
          boxShadow: [BoxShadow(color: color.withAlpha(77), blurRadius: 8)],
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }
}