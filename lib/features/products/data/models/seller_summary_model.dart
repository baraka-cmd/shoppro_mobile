import '../../domain/entities/seller_summary.dart';

class SellerSummaryModel extends SellerSummary {
  const SellerSummaryModel({
    required super.id,
    required super.shopName,
    required super.shopSlug,
    super.description,
    super.logoUrl,
    super.bannerUrl,
    super.city,
    super.country,
    super.isVerified,
    super.isFeatured,
    super.averageRating,
    super.reviewsCount,
    super.productsCount,
  });

  factory SellerSummaryModel.fromJson(Map<String, dynamic> json) {
    return SellerSummaryModel(
      id: _parseInt(json['id']),
      shopName: _parseString(json['shop_name']),
      shopSlug: _parseString(json['shop_slug']),
      description: _parseNullableString(json['description']),
      logoUrl: _parseNullableString(json['logo_url']),
      bannerUrl: _parseNullableString(json['banner_url']),
      city: _parseNullableString(json['city']),
      country: _parseNullableString(json['country']),
      isVerified: _parseBool(json['is_verified']),
      isFeatured: _parseBool(json['is_featured']),
      averageRating: _parseDouble(json['average_rating']),
      reviewsCount: _parseInt(json['reviews_count']),
      productsCount: _parseInt(json['products_count']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_name': shopName,
      'shop_slug': shopSlug,
      'description': description,
      'logo_url': logoUrl,
      'banner_url': bannerUrl,
      'city': city,
      'country': country,
      'is_verified': isVerified,
      'is_featured': isFeatured,
      'average_rating': averageRating,
      'reviews_count': reviewsCount,
      'products_count': productsCount,
    };
  }

  factory SellerSummaryModel.fromEntity(SellerSummary seller) {
    return SellerSummaryModel(
      id: seller.id,
      shopName: seller.shopName,
      shopSlug: seller.shopSlug,
      description: seller.description,
      logoUrl: seller.logoUrl,
      bannerUrl: seller.bannerUrl,
      city: seller.city,
      country: seller.country,
      isVerified: seller.isVerified,
      isFeatured: seller.isFeatured,
      averageRating: seller.averageRating,
      reviewsCount: seller.reviewsCount,
      productsCount: seller.productsCount,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static String _parseString(dynamic value) => value?.toString().trim() ?? '';

  static String? _parseNullableString(dynamic value) {
    final parsed = value?.toString().trim();
    return parsed == null || parsed.isEmpty ? null : parsed;
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    return false;
  }
}
