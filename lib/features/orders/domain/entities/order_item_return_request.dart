class OrderItemReturnRequest {
  final int id;
  final int orderItemId;
  final int quantity;
  final String reason;
  final String status;
  final String? reviewNote;
  final DateTime? requestedAt;
  final DateTime? reviewedAt;

  const OrderItemReturnRequest({
    required this.id,
    required this.orderItemId,
    required this.quantity,
    required this.reason,
    required this.status,
    this.reviewNote,
    this.requestedAt,
    this.reviewedAt,
  });

  String get statusLabel {
    switch (status) {
      case 'requested':
        return 'En attente de réponse';
      case 'approved':
        return 'Retour approuvé';
      case 'rejected':
        return 'Retour refusé';
      default:
        return status;
    }
  }

  factory OrderItemReturnRequest.fromJson(Map<String, dynamic> json) {
    return OrderItemReturnRequest(
      id: _parseInt(json['id']),
      orderItemId: _parseInt(json['order_item_id']),
      quantity: _parseInt(json['quantity']),
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'requested',
      reviewNote: json['review_note'] as String?,
      requestedAt: DateTime.tryParse(json['requested_at'] as String? ?? ''),
      reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
