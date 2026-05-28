class PropertyListItem {
  PropertyListItem({
    required this.id,
    required this.title,
    required this.slug,
    required this.price,
    required this.currency,
    required this.transactionType,
    required this.propertyType,
    this.surfaceM2,
    this.bedrooms,
    this.bathrooms,
    this.isLuxury = false,
    this.city,
    this.neighborhood,
    this.coverUrl,
    this.rating,
    this.reviewsCount,
    this.latitude,
    this.longitude,
    this.address,
  });

  final String id;
  final String title;
  final String slug;
  final num price;
  final String currency;
  final String transactionType;
  final String propertyType;
  final int? surfaceM2;
  final int? bedrooms;
  final int? bathrooms;
  final bool isLuxury;
  final String? city;
  final String? neighborhood;
  final String? coverUrl;
  final num? rating;
  final int? reviewsCount;
  final double? latitude;
  final double? longitude;
  final String? address;

  static num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  static int? _toIntOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double? _toDoubleOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static String _toString(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    return v.toString();
  }

  factory PropertyListItem.fromJson(Map<String, dynamic> j) {
    return PropertyListItem(
      id: _toString(j['id']),
      title: _toString(j['title']),
      slug: _toString(j['slug']),
      price: _toNum(j['price']),
      currency: _toString(j['currency'], fallback: 'MAD'),
      transactionType: _toString(j['transaction_type']),
      propertyType: _toString(j['property_type']),
      surfaceM2: _toIntOrNull(j['surface_m2']),
      bedrooms: _toIntOrNull(j['bedrooms']),
      bathrooms: _toIntOrNull(j['bathrooms']),
      isLuxury: j['is_luxury'] == true || j['is_luxury'].toString() == 'true',
      city: j['city']?.toString(),
      neighborhood: j['neighborhood']?.toString(),
      coverUrl: j['cover_url']?.toString(),
      rating: _toNum(j['rating']),
      reviewsCount: _toIntOrNull(j['reviews_count']),
      latitude: _toDoubleOrNull(j['latitude']),
      longitude: _toDoubleOrNull(j['longitude']),
      address: j['address']?.toString(),
    );
  }
}