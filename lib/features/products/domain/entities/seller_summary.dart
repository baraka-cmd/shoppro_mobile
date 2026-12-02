class SellerSummary {
  final int id;
  final String shopName;
  final String shopSlug;
  final String? description;
  final String? logoUrl;
  final String? bannerUrl;
  final String? city;
  final String? country;
  final bool isVerified;
  final bool isFeatured;
  final double averageRating;
  final int reviewsCount;
  final int productsCount;

  const SellerSummary({
    required this.id,
    required this.shopName,
    required this.shopSlug,
    this.description,
    this.logoUrl,
    this.bannerUrl,
    this.city,
    this.country,
    this.isVerified = false,
    this.isFeatured = false,
    this.averageRating = 0,
    this.reviewsCount = 0,
    this.productsCount = 0,
  });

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

  factory SellerSummary.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    double parseDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    String? parseNullableString(dynamic value) {
      final parsed = value?.toString().trim();
      return parsed == null || parsed.isEmpty ? null : parsed;
    }

    bool parseBool(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value != 0;
      return value?.toString().toLowerCase() == 'true' || value == '1';
    }

    return SellerSummary(
      id: parseInt(json['id']),
      shopName: json['shop_name']?.toString().trim() ?? '',
      shopSlug: json['shop_slug']?.toString().trim() ?? '',
      description: parseNullableString(json['description']),
      logoUrl: parseNullableString(json['logo_url']),
      bannerUrl: parseNullableString(json['banner_url']),
      city: parseNullableString(json['city']),
      country: parseNullableString(json['country']),
      isVerified: parseBool(json['is_verified']),
      isFeatured: parseBool(json['is_featured']),
      averageRating: parseDouble(json['average_rating']),
      reviewsCount: parseInt(json['reviews_count']),
      productsCount: parseInt(json['products_count']),
    );
  }
}
