import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/alert_settings.dart';
import '../../providers/providers.dart';

class AlertSettingsScreen extends ConsumerWidget {
  const AlertSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(alertSettingsProvider);
    final notifier = ref.read(alertSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Alert Settings')),
      body: ListView(
        children: [
          // ── Master toggle ────────────────────────────────────────────────
          _SectionHeader('Tracker'),
          SwitchListTile(
            title: const Text('Enable weather tracker'),
            subtitle: const Text('Background checks every ~3 hours'),
            value: settings.trackerEnabled,
            onChanged: (v) => notifier.setTrackerEnabled(v),
          ),

          // ── Forecast window ──────────────────────────────────────────────
          _SectionHeader('Forecast Window'),
          RadioListTile<int>(
            title: const Text('12 hours ahead'),
            value: 12,
            groupValue: settings.lookaheadHours,
            onChanged: (v) =>
                notifier.update(settings.copyWith(lookaheadHours: v)),
          ),
          RadioListTile<int>(
            title: const Text('24 hours ahead'),
            value: 24,
            groupValue: settings.lookaheadHours,
            onChanged: (v) =>
                notifier.update(settings.copyWith(lookaheadHours: v)),
          ),

          // ── Rain ──────────────────────────────────────────────────────────
          _SectionHeader('Rain'),
          SwitchListTile(
            title: const Text('Rain alerts'),
            value: settings.rainAlertEnabled,
            onChanged: (v) =>
                notifier.update(settings.copyWith(rainAlertEnabled: v)),
          ),
          if (settings.rainAlertEnabled) ...[
            _SliderTile(
              label: 'Probability threshold',
              value: settings.rainProbabilityThreshold.toDouble(),
              min: 10,
              max: 90,
              divisions: 8,
              unit: '%',
              onChanged: (v) => notifier.update(
                  settings.copyWith(rainProbabilityThreshold: v.round())),
            ),
            _SliderTile(
              label: 'Minimum rainfall',
              value: settings.rainAmountThresholdMm,
              min: 0.5,
              max: 20,
              divisions: 39,
              unit: ' mm',
              onChanged: (v) =>
                  notifier.update(settings.copyWith(rainAmountThresholdMm: v)),
            ),
          ],

          // ── Hail ──────────────────────────────────────────────────────────
          _SectionHeader('Hail'),
          SwitchListTile(
            title: const Text('Hail alerts'),
            subtitle: const Text('Based on WMO codes and convective energy'),
            value: settings.hailAlertEnabled,
            onChanged: (v) =>
                notifier.update(settings.copyWith(hailAlertEnabled: v)),
          ),

          // ── Extreme heat ──────────────────────────────────────────────────
          _SectionHeader('Extreme Heat'),
          SwitchListTile(
            title: const Text('Extreme heat alerts'),
            value: settings.extremeHeatAlertEnabled,
            onChanged: (v) => notifier
                .update(settings.copyWith(extremeHeatAlertEnabled: v)),
          ),
          if (settings.extremeHeatAlertEnabled)
            _SliderTile(
              label: 'Heat threshold',
              value: settings.extremeHeatThresholdC,
              min: 35,
              max: 50,
              divisions: 15,
              unit: '°C',
              onChanged: (v) => notifier
                  .update(settings.copyWith(extremeHeatThresholdC: v)),
            ),

          // ── Wind ──────────────────────────────────────────────────────────
          _SectionHeader('Strong Wind'),
          SwitchListTile(
            title: const Text('Strong wind alerts'),
            value: settings.strongWindAlertEnabled,
            onChanged: (v) => notifier
                .update(settings.copyWith(strongWindAlertEnabled: v)),
          ),
          if (settings.strongWindAlertEnabled)
            _SliderTile(
              label: 'Wind threshold',
              value: settings.strongWindThresholdKmh,
              min: 30,
              max: 120,
              divisions: 9,
              unit: ' km/h',
              onChanged: (v) => notifier
                  .update(settings.copyWith(strongWindThresholdKmh: v)),
            ),

          // ── Frost ─────────────────────────────────────────────────────────
          _SectionHeader('Frost'),
          SwitchListTile(
            title: const Text('Frost alerts'),
            value: settings.frostAlertEnabled,
            onChanged: (v) =>
                notifier.update(settings.copyWith(frostAlertEnabled: v)),
          ),
          if (settings.frostAlertEnabled)
            _SliderTile(
              label: 'Frost threshold',
              value: settings.frostThresholdC,
              min: -5,
              max: 5,
              divisions: 10,
              unit: '°C',
              onChanged: (v) =>
                  notifier.update(settings.copyWith(frostThresholdC: v)),
            ),

          // ── Cooldown ──────────────────────────────────────────────────────
          _SectionHeader('Notification Cooldown'),
          _SliderTile(
            label: 'Suppress repeat alerts for',
            value: settings.alertCooldownHours.toDouble(),
            min: 1,
            max: 24,
            divisions: 23,
            unit: 'h',
            onChanged: (v) => notifier
                .update(settings.copyWith(alertCooldownHours: v.round())),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}

class _SliderTile extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String unit;
  final ValueChanged<double> onChanged;

  const _SliderTile({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.unit,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = unit == ' mm' || unit == '°C' || unit == ' km/h'
        ? value.toStringAsFixed(1)
        : value.toStringAsFixed(0);

    return ListTile(
      title: Text(label),
      subtitle: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        label: '$displayValue$unit',
        onChanged: onChanged,
      ),
      trailing: SizedBox(
        width: 56,
        child: Text(
          '$displayValue$unit',
          textAlign: TextAlign.right,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}
