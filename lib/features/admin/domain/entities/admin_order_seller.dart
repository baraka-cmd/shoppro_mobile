class AdminOrderSeller {
  final int id;
  final String name;
  final String email;
  final String? storeName;

  const AdminOrderSeller({
    required this.id,
    required this.name,
    required this.email,
    this.storeName,
  });

  String get label =>
      (storeName?.trim().isNotEmpty ?? false) ? '${storeName!} — $name' : name;
}
