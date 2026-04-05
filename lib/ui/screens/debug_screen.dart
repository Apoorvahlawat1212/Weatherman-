import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/local/app_database.dart';
import '../../providers/providers.dart';

class DebugScreen extends ConsumerStatefulWidget {
  final int locationId;

  const DebugScreen({super.key, required this.locationId});

  @override
  ConsumerState<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends ConsumerState<DebugScreen> {
  CheckLogsTableData? _latestLog;
  List<AlertStatesTableData> _alertStates = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final db = ref.read(databaseProvider);
    final log = await db.getLatestLog(widget.locationId);
    final states = await db.getAlertStatesForLocation(widget.locationId);
    if (mounted) {
      setState(() {
        _latestLog = log;
        _alertStates = states;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationsAsync = ref.watch(monitoredLocationsProvider);
    final location = locationsAsync.valueOrNull?.firstWhere(
      (l) => l.id == widget.locationId,
      orElse: () => throw StateError('not found'),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(location?.name ?? 'Debug'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Location info ──────────────────────────────────────────
                if (location != null) ...[
                  _SectionTitle('Location'),
                  _InfoRow('Name', location.name),
                  _InfoRow('Resolved', location.resolvedName),
                  _InfoRow('Latitude', location.latitude.toString()),
                  _InfoRow('Longitude', location.longitude.toString()),
                  _InfoRow('Active', location.isActive.toString()),
                  const SizedBox(height: 16),
                ],

                // ── Last check ─────────────────────────────────────────────
                _SectionTitle('Last Check'),
                if (_latestLog == null)
                  const Text('No checks recorded yet')
                else ...[
                  _InfoRow('Checked at',
                      DateFormat('MMM d, h:mm a').format(_latestLog!.checkedAt)),
                  _InfoRow('Alert fired', _latestLog!.alertFired.toString()),
                  const SizedBox(height: 8),
                  _RawJsonCard(json: _latestLog!.rawSummary),
                ],

                const SizedBox(height: 16),

                // ── Alert states ───────────────────────────────────────────
                _SectionTitle('Alert Cooldown State'),
                if (_alertStates.isEmpty)
                  const Text('No alerts sent yet')
                else
                  ..._alertStates.map((s) => _AlertStateRow(state: s)),

                const SizedBox(height: 16),

                // ── Manual check ───────────────────────────────────────────
                _SectionTitle('Data Source'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.cloud_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text('Open-Meteo API',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                          'api.open-meteo.com — free, no API key required.\n'
                          'Uses GFS + ECMWF NWP models (same data sources as AccuWeather).',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _AlertStateRow extends StatelessWidget {
  final AlertStatesTableData state;
  const _AlertStateRow({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Chip(
            label: Text(state.eventType),
            labelStyle: Theme.of(context).textTheme.labelSmall,
            padding: EdgeInsets.zero,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Last: ${DateFormat('MMM d, h:mm a').format(state.lastAlertedAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _RawJsonCard extends StatelessWidget {
  final String json;
  const _RawJsonCard({required this.json});

  @override
  Widget build(BuildContext context) {
    String pretty;
    try {
      final decoded = jsonDecode(json);
      pretty = const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      pretty = json;
    }

    return Card(
      color: Theme.of(context).colorScheme.surfaceVariant,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                pretty,
                style: const TextStyle(
                    fontFamily: 'monospace', fontSize: 11, height: 1.4),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(Icons.copy, size: 16),
              tooltip: 'Copy JSON',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: pretty));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Copied to clipboard'),
                      duration: Duration(seconds: 2)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
