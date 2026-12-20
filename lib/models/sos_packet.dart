// lib/models/sos_packet.dart

enum SosSeverity { minor, urgent, critical }

extension SosSeverityX on SosSeverity {
  String get label {
    switch (this) {
      case SosSeverity.minor:
        return 'MINOR';
      case SosSeverity.urgent:
        return 'URGENT';
      case SosSeverity.critical:
        return 'CRITICAL';
    }
  }
}

/// Lightweight immutable SOS packet.
///
/// Required by the spec: id, sender, severity, message, hops, timestamp, synced.
/// Extras for the hop display: [ttl] (hops left), [via] (last relay) and [rssi].
class SosPacket {
  const SosPacket({
    required this.id,
    required this.sender,
    required this.severity,
    required this.message,
    required this.hops,
    required this.timestamp,
    this.synced = false,
    this.ttl = 8,
    this.via,
    this.rssi,
  });

  final String id;
  final String sender;
  final SosSeverity severity;
  final String message;
  final int hops;
  final DateTime timestamp;
  final bool synced;
  final int ttl;
  final String? via;
  final int? rssi;

  SosPacket copyWith({
    int? hops,
    int? ttl,
    bool? synced,
    String? via,
    int? rssi,
  }) {
    return SosPacket(
      id: id,
      sender: sender,
      severity: severity,
      message: message,
      hops: hops ?? this.hops,
      timestamp: timestamp,
      synced: synced ?? this.synced,
      ttl: ttl ?? this.ttl,
      via: via ?? this.via,
      rssi: rssi ?? this.rssi,
    );
  }

  /// Wire format used by the (future) command-center upload.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'sender': sender,
    'severity': severity.name,
    'message': message,
    'hops': hops,
    'ttl': ttl,
    'timestamp': timestamp.toUtc().toIso8601String(),
    if (via != null) 'via': via,
    if (rssi != null) 'rssi': rssi,
  };

  factory SosPacket.fromJson(Map<String, dynamic> json) {
    return SosPacket(
      id: json['id'] as String,
      sender: json['sender'] as String,
      severity: SosSeverity.values.byName(json['severity'] as String),
      message: json['message'] as String,
      hops: json['hops'] as int,
      ttl: (json['ttl'] as int?) ?? 8,
      timestamp: DateTime.parse(json['timestamp'] as String),
      synced: (json['synced'] as bool?) ?? false,
      via: json['via'] as String?,
      rssi: json['rssi'] as int?,
    );
  }
}
