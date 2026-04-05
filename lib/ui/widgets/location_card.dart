import 'package:flutter/material.dart';

import '../../domain/models/monitored_location.dart';

class LocationCard extends StatelessWidget {
  final MonitoredLocation location;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const LocationCard({
    super.key,
    required this.location,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: location.isActive
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      location.name,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: location.isActive
                                ? null
                                : colorScheme.onSurfaceVariant,
                          ),
                    ),
                    if (location.resolvedName != location.name)
                      Text(
                        location.resolvedName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      '${location.latitude.toStringAsFixed(4)}, '
                      '${location.longitude.toStringAsFixed(4)}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: location.isActive,
                onChanged: onToggle,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                iconSize: 20,
                color: colorScheme.error,
                onPressed: onDelete,
                tooltip: 'Remove',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
