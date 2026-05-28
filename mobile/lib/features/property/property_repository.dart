import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../shared/models/property.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>(
      (ref) => PropertyRepository(ref.watch(apiClientProvider)),
);

final featuredPropertiesProvider = FutureProvider<List<PropertyListItem>>(
      (ref) => ref.watch(propertyRepositoryProvider).featured(),
);

final popularPropertiesProvider = FutureProvider<List<PropertyListItem>>(
      (ref) => ref.watch(propertyRepositoryProvider).popular(),
);

final recentPropertiesProvider = FutureProvider<List<PropertyListItem>>(
      (ref) => ref.watch(propertyRepositoryProvider).recent(),
);

final popularCitiesProvider = FutureProvider<List<Map<String, dynamic>>>(
      (ref) => ref.watch(propertyRepositoryProvider).popularCities(),
);

class PropertyRepository {
  PropertyRepository(this._api);

  final ApiClient _api;

  List<dynamic> _extractList(dynamic responseData) {
    if (responseData is List) return responseData;

    if (responseData is Map<String, dynamic>) {
      final data = responseData['data'];

      if (data is List) return data;

      if (data is Map<String, dynamic>) {
        if (data['items'] is List) return data['items'] as List;
        if (data['properties'] is List) return data['properties'] as List;
        if (data['rows'] is List) return data['rows'] as List;
        if (data['results'] is List) return data['results'] as List;
      }
    }

    return [];
  }

  Map<String, dynamic> _safeMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  List<PropertyListItem> _parseProperties(dynamic responseData) {
    final items = _extractList(responseData);

    return items
        .map((e) => PropertyListItem.fromJson(_safeMap(e)))
        .toList();
  }

  Future<List<PropertyListItem>> featured() async {
    final r = await _api.dio.get('/properties/featured');
    return _parseProperties(r.data);
  }

  Future<List<PropertyListItem>> popular() async {
    final r = await _api.dio.get('/properties/popular');
    return _parseProperties(r.data);
  }

  Future<List<PropertyListItem>> recent() async {
    final r = await _api.dio.get('/properties/recent');
    return _parseProperties(r.data);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final r = await _api.dio.get('/properties/$id');

    if (r.data is Map<String, dynamic>) {
      final data = r.data['data'];
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
      return Map<String, dynamic>.from(r.data);
    }

    return <String, dynamic>{};
  }

  Future<List<PropertyListItem>> search(Map<String, dynamic> filters) async {
    final cleanFilters = Map<String, dynamic>.from(filters)
      ..removeWhere((key, value) => value == null || value.toString().isEmpty);

    final r = await _api.dio.get(
      '/properties',
      queryParameters: cleanFilters,
    );

    return _parseProperties(r.data);
  }

  Future<List<Map<String, dynamic>>> popularCities() async {
    final r = await _api.dio.get('/cities/popular');
    final items = _extractList(r.data);

    return items.map((e) => _safeMap(e)).toList();
  }
}