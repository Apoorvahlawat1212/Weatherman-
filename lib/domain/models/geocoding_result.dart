/// Result from the geocoding API when resolving a place name.
class GeocodingResult {
  final String name;
  final double latitude;
  final double longitude;
  final String? country;
  final String? admin1; // State / Province
  final String? admin2; // District / County

  const GeocodingResult({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.country,
    this.admin1,
    this.admin2,
  });

  String get displayName {
    final parts = [name, admin2, admin1, country]
        .where((p) => p != null && p.isNotEmpty)
        .toList();
    return parts.join(', ');
  }
}
