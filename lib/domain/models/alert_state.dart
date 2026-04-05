/// Tracks the last alert sent for a location + event type combo.
/// Used to enforce cooldown and suppress duplicate notifications.
class AlertState {
  final int? id;
  final int locationId;
  final String eventType; // 'rain', 'hail', 'heat', 'wind', 'frost'
  final DateTime lastAlertedAt;
  final String lastAlertMessage;

  const AlertState({
    this.id,
    required this.locationId,
    required this.eventType,
    required this.lastAlertedAt,
    required this.lastAlertMessage,
  });

  AlertState copyWith({
    int? id,
    int? locationId,
    String? eventType,
    DateTime? lastAlertedAt,
    String? lastAlertMessage,
  }) {
    return AlertState(
      id: id ?? this.id,
      locationId: locationId ?? this.locationId,
      eventType: eventType ?? this.eventType,
      lastAlertedAt: lastAlertedAt ?? this.lastAlertedAt,
      lastAlertMessage: lastAlertMessage ?? this.lastAlertMessage,
    );
  }
}
