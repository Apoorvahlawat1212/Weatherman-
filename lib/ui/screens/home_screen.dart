import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/local/app_database.dart';
import '../../providers/providers.dart';
import '../widgets/location_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(alertSettingsProvider);
    final locationsAsync = ref.watch(monitoredLocationsProvider);
    final checkTimes = ref.watch(checkTimesProvider);
    final manualCheck = ref.watch(manualCheckProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weatherman'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Alert settings',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Tracker toggle card ────────────────────────────────────────
          Card(
            color: settings.trackerEnabled
                ? colorScheme.primaryContainer
                : colorScheme.surfaceVariant,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    settings.trackerEnabled
                        ? Icons.notifications_active
                        : Icons.notifications_off_outlined,
                    color: settings.trackerEnabled
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Weather Tracker',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          settings.trackerEnabled
                              ? 'ON — checks every ~3 hours'
                              : 'OFF — no background checks',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: settings.trackerEnabled
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: settings.trackerEnabled,
                    onChanged: (v) {
                      ref
                          .read(alertSettingsProvider.notifier)
                          .setTrackerEnabled(v);
                      ref.read(checkTimesProvider.notifier).refresh();
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ── Check time info ────────────────────────────────────────────
          _CheckTimesRow(last: checkTimes.last, next: checkTimes.next),

          const SizedBox(height: 8),

          // ── Manual check button ────────────────────────────────────────
          OutlinedButton.icon(
            icon: manualCheck is AsyncLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            label: const Text('Check now'),
            onPressed: manualCheck is AsyncLoading
                ? null
                : () async {
                    await ref.read(manualCheckProvider.notifier).runNow();
                    ref.read(checkTimesProvider.notifier).refresh();
                    if (context.mounted) {
                      final count = ref.read(manualCheckProvider).valueOrNull ?? 0;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(count > 0
                            ? '$count alert(s) sent'
                            : 'Check complete — no alerts'),
                        duration: const Duration(seconds: 3),
                      ));
                    }
                  },
          ),

          const SizedBox(height: 20),

          // ── Locations heading ──────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monitored Locations',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
                onPressed: () => Navigator.pushNamed(context, '/add-location'),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ── Locations list ─────────────────────────────────────────────
          locationsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (locations) {
              if (locations.isEmpty) {
                return _EmptyLocations(
                    onAdd: () => Navigator.pushNamed(context, '/add-location'));
              }
              return Column(
                children: locations
                    .map((loc) => LocationCard(
                          location: loc,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/debug',
                            arguments: loc.id,
                          ),
                          onToggle: (active) async {
                            final db = ref.read(databaseProvider);
                            final rows = await db.getAllLocations();
                            final row =
                                rows.firstWhere((r) => r.id == loc.id);
                            await db.updateLocation(
                                row.copyWith(isActive: active));
                          },
                          onDelete: () async {
                            final confirmed =
                                await _confirmDelete(context, loc.name);
                            if (confirmed == true) {
                              await ref
                                  .read(databaseProvider)
                                  .deleteLocation(loc.id!);
                            }
                          },
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove location?'),
        content: Text('Remove "$name" from monitoring?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
  }
}

class _CheckTimesRow extends StatelessWidget {
  final DateTime? last;
  final DateTime? next;

  const _CheckTimesRow({this.last, this.next});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, h:mm a');
    return Row(
      children: [
        Expanded(
          child: _InfoChip(
            label: 'Last check',
            value: last != null ? fmt.format(last!) : 'Never',
            icon: Icons.history,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _InfoChip(
            label: 'Next check',
            value: next != null ? fmt.format(next!) : '—',
            icon: Icons.schedule,
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoChip(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant)),
                Text(value,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLocations extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyLocations({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.location_off_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text('No locations yet',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text('Add a place to start monitoring weather',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add location'),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}
