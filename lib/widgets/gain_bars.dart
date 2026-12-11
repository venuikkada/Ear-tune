import 'package:material_ui/material_ui.dart';

import '../models/eq_settings.dart';

/// A tiny 5-bar picture of a setting, used in lists.
/// Bars above the middle line = boosted, below = reduced.
class GainBars extends StatelessWidget {
  const GainBars({super.key, required this.gains, this.height = 40});

  final List<double> gains;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final half = height / 2;
    return SizedBox(
      height: height,
      width: 5 * 10.0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final g in gains)
            SizedBox(
              width: 6,
              child: Column(
                children: [
                  // Top half: shows boosts, growing up from the middle.
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: g > 0 ? _bar(color, g, half) : null,
                    ),
                  ),
                  // Bottom half: shows cuts, growing down from the middle.
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: g < 0
                          ? _bar(color, g, half)
                          : (g == 0 ? _bar(color, 0, half) : null),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bar(Color color, double g, double half) => Container(
    width: 6,
    // A flat setting still shows a small dot so the row is not empty.
    height: (g.abs() / kMaxGainDb * half).clamp(2.0, half),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// The same setting as words, e.g. "60 Hz +6 · 230 Hz +4 · ...".
String describeGains(List<double> gains) {
  final parts = <String>[];
  for (var i = 0; i < gains.length; i++) {
    final g = gains[i].round();
    parts.add(
      '${formatFrequency(kBandFrequencies[i])} ${g > 0 ? '+$g' : '$g'}',
    );
  }
  return parts.join(' · ');
}
