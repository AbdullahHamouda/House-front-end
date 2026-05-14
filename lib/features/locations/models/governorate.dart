class Governorate {
  final int id;
  final String name;

  Governorate({
    required this.id,
    required this.name,
  });

  factory Governorate.fromJson(Map<String, dynamic> json) {
    return Governorate(
      id: _parseInt(json['id'] ?? json['governorate_id'] ?? 0),
      name: (json['name'] ?? json['governorate_name'] ?? '').toString(),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }
}

