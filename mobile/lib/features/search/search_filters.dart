/// Modèle de filtres immobiliers Phase 2.
class SearchFilters {
  SearchFilters({
    this.query,
    this.city,
    this.neighborhood,
    this.address,
    this.transaction = 'all',
    this.type = 'all',
    this.minPrice,
    this.maxPrice,
    this.minSurface,
    this.maxSurface,
    this.bedrooms,
    this.bathrooms,
    Set<String>? features,
    this.luxury = false,
    this.sort = 'newest',
  }) : features = features ?? <String>{};

  String? query;
  String? city;
  String? neighborhood;
  String? address;
  String transaction;
  String type;
  double? minPrice;
  double? maxPrice;
  double? minSurface;
  double? maxSurface;
  int? bedrooms;
  int? bathrooms;
  Set<String> features;
  bool luxury;
  String sort;

  Map<String, dynamic> toQuery() {
    final m = <String, dynamic>{};
    if (query != null && query!.isNotEmpty) m['q'] = query;
    if (city != null && city!.isNotEmpty) m['city'] = city;
    if (neighborhood != null && neighborhood!.isNotEmpty) m['neighborhood'] = neighborhood;
    if (address != null && address!.isNotEmpty) m['address'] = address;
    if (transaction != 'all') m['transaction'] = transaction;
    if (type != 'all') m['type'] = type;
    if (minPrice != null) m['minPrice'] = minPrice;
    if (maxPrice != null) m['maxPrice'] = maxPrice;
    if (minSurface != null) m['minSurface'] = minSurface;
    if (maxSurface != null) m['maxSurface'] = maxSurface;
    if (bedrooms != null) m['bedrooms'] = bedrooms;
    if (bathrooms != null) m['bathrooms'] = bathrooms;
    if (features.isNotEmpty) m['features'] = features.join(',');
    if (luxury) m['luxury'] = 'true';
    m['sort'] = sort;
    return m;
  }

  int get activeCount {
    int n = 0;
    if (query?.isNotEmpty == true) n++;
    if (city?.isNotEmpty == true) n++;
    if (neighborhood?.isNotEmpty == true) n++;
    if (address?.isNotEmpty == true) n++;
    if (transaction != 'all') n++;
    if (type != 'all') n++;
    if (minPrice != null) n++;
    if (maxPrice != null) n++;
    if (minSurface != null) n++;
    if (maxSurface != null) n++;
    if (bedrooms != null) n++;
    if (bathrooms != null) n++;
    if (features.isNotEmpty) n++;
    if (luxury) n++;
    return n;
  }

  SearchFilters copy() => SearchFilters(
        query: query,
        city: city,
        neighborhood: neighborhood,
        address: address,
        transaction: transaction,
        type: type,
        minPrice: minPrice,
        maxPrice: maxPrice,
        minSurface: minSurface,
        maxSurface: maxSurface,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        features: {...features},
        luxury: luxury,
        sort: sort,
      );
}
