class PhotoRecord {
  final int? id;
  final String filePath;
  final String category;
  final String driverName;
  final double latitude;
  final double longitude;
  final String address;
  final String timestamp;
  final String createdAt;

  PhotoRecord({
    this.id,
    required this.filePath,
    required this.category,
    required this.driverName,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.timestamp,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filePath': filePath,
      'category': category,
      'driverName': driverName,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': timestamp,
      'createdAt': createdAt,
    };
  }

  factory PhotoRecord.fromMap(Map<String, dynamic> map) {
    return PhotoRecord(
      id: map['id'],
      filePath: map['filePath'],
      category: map['category'],
      driverName: map['driverName'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      address: map['address'],
      timestamp: map['timestamp'],
      createdAt: map['createdAt'],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoRecord &&
          runtimeType == other.runtimeType &&
          (id != null && other.id != null ? id == other.id : filePath == other.filePath);

  @override
  int get hashCode => id != null ? id.hashCode : filePath.hashCode;
}
