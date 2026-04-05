import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../domain/models/geocoding_result.dart';
import '../../providers/providers.dart';

class AddLocationScreen extends ConsumerStatefulWidget {
  const AddLocationScreen({super.key});

  @override
  ConsumerState<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends ConsumerState<AddLocationScreen> {
  final _nameController = TextEditingController();
  GeocodingResult? _selected;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final geocodingState = ref.watch(geocodingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Location')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Search field ─────────────────────────────────────────────
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Place name',
                hintText: 'e.g. Nari Bari near Prayagraj',
                suffixIcon: geocodingState is AsyncLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: _doSearch,
                      ),
              ),
              onSubmitted: (_) => _doSearch(),
              textInputAction: TextInputAction.search,
            ),

            const SizedBox(height: 12),

            // ── Results list ─────────────────────────────────────────────
            Expanded(
              child: geocodingState.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off, size: 40),
                      const SizedBox(height: 8),
                      Text('Search failed: $e',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                data: (results) {
                  if (results.isEmpty && _nameController.text.isEmpty) {
                    return const _SearchHint();
                  }
                  if (results.isEmpty) {
                    return const Center(child: Text('No results found'));
                  }
                  return ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (ctx, i) {
                      final r = results[i];
                      final isSelected = _selected == r;
                      return ListTile(
                        leading: Icon(
                          isSelected
                              ? Icons.check_circle
                              : Icons.location_on_outlined,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(r.name),
                        subtitle: Text(
                          [r.admin2, r.admin1, r.country]
                              .where((s) => s != null && s.isNotEmpty)
                              .join(', '),
                        ),
                        trailing: Text(
                          '${r.latitude.toStringAsFixed(3)}, '
                          '${r.longitude.toStringAsFixed(3)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        selected: isSelected,
                        onTap: () => setState(() => _selected = r),
                      );
                    },
                  );
                },
              ),
            ),

            // ── Selected preview ─────────────────────────────────────────
            if (_selected != null) ...[
              const Divider(),
              _SelectedPreview(result: _selected!),
              const SizedBox(height: 12),
            ],

            // ── Save button ──────────────────────────────────────────────
            FilledButton.icon(
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save),
              label: const Text('Save location'),
              onPressed:
                  _selected == null || _saving ? null : _saveLocation,
            ),
          ],
        ),
      ),
    );
  }

  void _doSearch() {
    final q = _nameController.text.trim();
    if (q.isEmpty) return;
    setState(() => _selected = null);
    ref.read(geocodingProvider.notifier).search(q);
  }

  Future<void> _saveLocation() async {
    final geo = _selected!;
    setState(() => _saving = true);

    try {
      final db = ref.read(databaseProvider);
      await db.insertLocation(MonitoredLocationsTableCompanion(
        name: Value(_nameController.text.trim().isNotEmpty
            ? _nameController.text.trim()
            : geo.name),
        resolvedName: Value(geo.displayName),
        latitude: Value(geo.latitude),
        longitude: Value(geo.longitude),
        isActive: const Value(true),
        createdAt: Value(DateTime.now()),
      ));

      ref.read(geocodingProvider.notifier).clear();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${geo.name} added')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _SelectedPreview extends StatelessWidget {
  final GeocodingResult result;

  const _SelectedPreview({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Selected: ${result.displayName}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onPrimaryContainer)),
          Text(
            'Lat: ${result.latitude.toStringAsFixed(5)}, '
            'Lon: ${result.longitude.toStringAsFixed(5)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _SearchHint extends StatelessWidget {
  const _SearchHint();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text('Search for a place',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text('e.g. "Nari Bari near Prayagraj" or "Lucknow"',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
