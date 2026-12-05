import '../../domain/entities/admin_order_seller.dart';

class AdminOrderSellerModel extends AdminOrderSeller {
  const AdminOrderSellerModel({
    required super.id,
    required super.name,
    required super.email,
    super.storeName,
  });

  factory AdminOrderSellerModel.fromJson(Map<String, dynamic> json) {
    return AdminOrderSellerModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      storeName: json['store_name']?.toString(),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
