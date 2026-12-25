import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/game_clock.dart';

// A record with named fields: one preset button.
const _presets = <({String name, int min, int inc})>[
  (name: 'Bullet', min: 1, inc: 0),
  (name: 'Bullet', min: 2, inc: 1),
  (name: 'Blitz', min: 3, inc: 2),
  (name: 'Blitz', min: 5, inc: 0),
  (name: 'Rapid', min: 10, inc: 5),
  (name: 'Classical', min: 30, inc: 0),
];

class ClockSetupView extends StatefulWidget {
  const ClockSetupView({super.key, required this.onStart});
  final ValueChanged<ClockConfig> onStart;

  @override
  State<ClockSetupView> createState() => _ClockSetupViewState();
}

class _ClockSetupViewState extends State<ClockSetupView> {
  int _min = 5;
  int _inc = 0;
  final _minCtl = TextEditingController(text: '5');
  final _incCtl = TextEditingController(text: '0');

  @override
  void dispose() {
    _minCtl.dispose();
    _incCtl.dispose();
    super.dispose();
  }

  /// A preset was tapped: copy its numbers into the fields.
  void _pick(int min, int inc) {
    setState(() {
      _min = min;
      _inc = inc;
      _minCtl.text = '$min';
      _incCtl.text = '$inc';
    });
  }

  /// The user typed in a field: read both fields again (with limits).
  void _typed() {
    setState(() {
      _min = (int.tryParse(_minCtl.text) ?? 0).clamp(0, 180).toInt();
      _inc = (int.tryParse(_incCtl.text) ?? 0).clamp(0, 60).toInt();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Which preset matches the current numbers? -1 = custom.
    final selected =
    _presets.indexWhere((p) => p.min == _min && p.inc == _inc);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: ContentWidth(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('OVER-THE-BOARD', style: text.labelSmall),
                      const SizedBox(height: 6),
                      Text('Chess clock', style: text.headlineMedium),
                    ],
                  ),
                ),
                const IconBox(Icons.schedule, size: 40),
              ],
            ),
            const SizedBox(height: 16),

            // Preview of the time
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.gamePanel,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  FittedBox(
                    child: Text(
                      formatClock(_min * 60000),
                      style: text.displayLarge?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Place your phone beside the board. Each player taps their side after making a move.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: Colors.white60),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Text('TOURNAMENT PRESETS', style: text.labelSmall),
            const SizedBox(height: 10),
            // 2 rows of 3 cards
            for (var row = 0; row < 2; row++)
              Padding(
                padding: EdgeInsets.only(bottom: row == 0 ? 10 : 0),
                child: Row(
                  children: [
                    for (var col = 0; col < 3; col++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: col < 2 ? 10 : 0),
                          child: _presetCard(row * 3 + col, selected, text),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Custom timing
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CUSTOM TIMING', style: text.labelSmall),
                  const SizedBox(height: 6),
                  Text('Set your own game clock', style: text.titleLarge),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _numberBox('Minutes', _minCtl, text)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
                        child: Text('+', style: text.titleLarge),
                      ),
                      Expanded(child: _numberBox('Increment', _incCtl, text)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Increment seconds are added after every completed move.',
                      style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 20),

            PrimaryButton(
              label: 'Start chess clock',
              icon: Icons.arrow_forward,
              onPressed: _min > 0
                  ? () => widget.onStart(ClockConfig(minutes: _min, increment: _inc))
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _presetCard(int i, int selected, TextTheme text) {
    final scheme = Theme.of(context).colorScheme;
    final p = _presets[i];
    final isSelected = i == selected;
    // Selected card = green background, so its text must be the "on" color.
    final fg = isSelected ? scheme.onSecondary : null;

    return AppCard(
      onTap: () => _pick(p.min, p.inc),
      color: isSelected ? scheme.secondary : null,
      borderColor: isSelected ? scheme.secondary : null,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Text(p.name, style: text.bodySmall?.copyWith(color: fg)),
            const SizedBox(height: 4),
            Text('${p.min} + ${p.inc}',
                style: text.headlineSmall?.copyWith(color: fg)),
            const SizedBox(height: 2),
            Text('min + sec', style: text.bodySmall?.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }

  Widget _numberBox(String label, TextEditingController ctl, TextTheme text) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 6),
        TextField(
          controller: ctl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: text.titleLarge,
          onChanged: (_) => _typed(),
          decoration: InputDecoration(
            filled: true,
            fillColor:
            isLight ? const Color(0xFFF2F1EB) : AppColors.darkBackground,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}