class LocationPoint {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String address;

  LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.address = '',
  });

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'timestamp': timestamp.toIso8601String(),
    'address': address,
  };

  factory LocationPoint.fromJson(Map<String, dynamic> json) => LocationPoint(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    timestamp: DateTime.parse(json['timestamp']),
    address: json['address'] ?? '',
  );
}
