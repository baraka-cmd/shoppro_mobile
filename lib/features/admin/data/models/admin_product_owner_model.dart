class AdminProductOwner {
  final int id;
  final String name;
  final String email;
  final String? storeName;
  final String? storeStatus;

  const AdminProductOwner({
    required this.id,
    required this.name,
    required this.email,
    this.storeName,
    this.storeStatus,
  });

  factory AdminProductOwner.fromJson(Map<String, dynamic> json) {
    return AdminProductOwner(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      storeName: json['store_name']?.toString(),
      storeStatus: json['store_status']?.toString(),
    );
  }

  String get label => (storeName?.trim().isNotEmpty ?? false)
      ? '${storeName!} — $name'
      : name;

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
