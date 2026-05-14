class City {
  final int id;
  final int governorateId;
  final String name;

  City({
    required this.id,
    required this.governorateId,
    required this.name,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      id: _parseInt(json['id'] ?? json['city_id'] ?? 0),
      governorateId: _parseInt(json['governorate_id'] ?? json['governorateId'] ?? 0),
      name: (json['name'] ?? json['city_name'] ?? '').toString(),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }
}

