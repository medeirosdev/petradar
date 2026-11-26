import 'package:flutter/material.dart';

enum AlertType { safeZoneExit, lowBattery, collarReconnected, newSafeZone }

class PetAlert {
  final String id;
  final AlertType type;
  final String title;
  final String description;
  final DateTime timestamp;

  PetAlert({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
  };

  factory PetAlert.fromJson(Map<String, dynamic> json) => PetAlert(
    id: json['id'],
    type: AlertType.values.firstWhere((e) => e.name == json['type']),
    title: json['title'],
    description: json['description'],
    timestamp: DateTime.parse(json['timestamp']),
  );

  IconData get icon {
    switch (type) {
      case AlertType.safeZoneExit:
        return Icons.location_on;
      case AlertType.lowBattery:
        return Icons.battery_alert;
      case AlertType.collarReconnected:
        return Icons.bluetooth_connected;
      case AlertType.newSafeZone:
        return Icons.shield;
    }
  }

  Color get color {
    switch (type) {
      case AlertType.safeZoneExit:
        return const Color(0xFF35C275);
      case AlertType.lowBattery:
        return const Color(0xFFF2A83B);
      case AlertType.collarReconnected:
        return const Color(0xFF3BA6F2);
      case AlertType.newSafeZone:
        return const Color(0xFF6C4CE0);
    }
  }
}
