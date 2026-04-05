/// A location the user wants to monitor for weather events.
class MonitoredLocation {
  final int? id;
  final String name;         // Display name, e.g. "Nari Bari near Prayagraj"
  final double latitude;
  final double longitude;
  final String resolvedName; // Name returned by geocoding API
  final bool isActive;       // Per-location active toggle
  final DateTime createdAt;

  const MonitoredLocation({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.resolvedName,
    this.isActive = true,
    required this.createdAt,
  });

  MonitoredLocation copyWith({
    int? id,
    String? name,
    double? latitude,
    double? longitude,
    String? resolvedName,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return MonitoredLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      resolvedName: resolvedName ?? this.resolvedName,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'MonitoredLocation(id: $id, name: $name, lat: $latitude, lon: $longitude)';
}
