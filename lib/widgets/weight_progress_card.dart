import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/gym_logs.dart';
import '../services/gym_service.dart';
import '../theme.dart';
import 'effects/motion.dart';

/// Weight over time (Supabase weight_logs) as a simple line chart
/// (fl_chart), with the target weight as a dashed line, and a
/// "Log my weight" button.
class WeightProgressCard extends StatefulWidget {
  final double targetKg;

  /// Called after a new weight is saved (the Gym screen recomputes the
  /// calories with the new weight).
  final VoidCallback onWeightLogged;

  const WeightProgressCard({
    super.key,
    required this.targetKg,
    required this.onWeightLogged,
  });

  @override
  State<WeightProgressCard> createState() => _WeightProgressCardState();
}

class _WeightProgressCardState extends State<WeightProgressCard> {
  List<WeightLog>? _logs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final logs = await GymService.weights();
      if (mounted) setState(() => _logs = logs);
    } catch (_) {
      if (mounted) setState(() => _logs = []);
    }
  }

  Future<void> _logWeight() async {
    final t = AppLocalizations.of(context);
    final controller = TextEditingController();
    final kg = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.logWeight),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: t.weight, suffixText: 'kg'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () {
              final v = double.tryParse(controller.text.replaceAll(',', '.'));
              if (v != null && v >= 25 && v <= 300) Navigator.pop(context, v);
            },
            child: Text(t.save),
          ),
        ],
      ),
    );
    if (kg == null || !mounted) return;
    try {
      await GymService.logWeight(kg);
      await _load();
      widget.onWeightLogged();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.errorNetwork)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final logs = _logs;
    final locale = Localizations.localeOf(context).toString();

    if (logs == null) return const LinearProgressIndicator(minHeight: 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (logs.length < 2)
          Text(t.weightChartEmpty, style: theme.textTheme.bodyMedium)
        else
          SizedBox(height: 200, child: _chart(logs, theme, locale)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _logWeight,
          icon: const Icon(Icons.monitor_weight_outlined),
          label: Text(t.logWeight),
        ),
      ],
    );
  }

  Widget _chart(List<WeightLog> logs, ThemeData theme, String locale) {
    // x = days since the first measure, y = kg.
    final first = logs.first.day;
    final spots = [
      for (final log in logs)
        FlSpot(log.day.difference(first).inDays.toDouble(), log.kg),
    ];
    final values = [...logs.map((l) => l.kg), widget.targetKg];
    final minY = values.reduce((a, b) => a < b ? a : b) - 2;
    final maxY = values.reduce((a, b) => a > b ? a : b) + 2;
    final ink = theme.colorScheme.onSurface;

    return LineChart(
      // No animation when "reduce motion" is on.
      duration: Motion.isReduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      LineChartData(
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: theme.dividerColor, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) => Text(
                value.round().toString(),
                style: AppTheme.mono(size: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: (spots.last.x / 3).clamp(1, 1000).toDouble(),
              getTitlesWidget: (value, meta) => Text(
                DateFormat.MMMd(locale)
                    .format(first.add(Duration(days: value.round()))),
                style: AppTheme.mono(size: 10),
              ),
            ),
          ),
        ),
        // Dashed line = target weight.
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: widget.targetKg,
              color: AppColors.excellent,
              strokeWidth: 1.5,
              dashArray: [6, 4],
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: ink, // solid ink line, no gradient
            barWidth: 2,
            dotData: const FlDotData(show: true),
          ),
        ],
      ),
    );
  }
}
