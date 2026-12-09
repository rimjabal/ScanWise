import 'package:flutter/material.dart';

import '../theme.dart';

/// One nutrient line: name, value per 100 g, and a simple solid bar.
class NutrientBar extends StatelessWidget {
  final String label;
  final String value; // already formatted, e.g. "12.5 g"
  final double fraction; // 0..1, how full the bar is
  final Color color;

  const NutrientBar({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Text(value, style: AppTheme.mono(size: 14)),
            ],
          ),
          const SizedBox(height: 8),
          // Track + fill. FractionallySizedBox = "take X% of the width".
          Container(
            height: 4,
            color: theme.dividerColor,
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: fraction.clamp(0.02, 1.0),
              child: Container(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
