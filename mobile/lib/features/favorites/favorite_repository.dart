import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../shared/models/property.dart';

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepository(ref.watch(apiClientProvider)),
);

final favoriteIdsProvider = FutureProvider<Set<String>>(
  (ref) => ref.watch(favoriteRepositoryProvider).ids(),
);

final favoriteListsProvider = FutureProvider<List<FavoriteList>>(
  (ref) => ref.watch(favoriteRepositoryProvider).lists(),
);

final myFavoritesProvider = FutureProvider.family<List<PropertyListItem>, String?>(
  (ref, listId) => ref.watch(favoriteRepositoryProvider).mine(listId: listId),
);

class FavoriteList {
  FavoriteList({required this.id, required this.name, required this.isDefault, required this.itemsCount});
  final String id;
  final String name;
  final bool isDefault;
  final int itemsCount;

  factory FavoriteList.fromJson(Map<String, dynamic> j) => FavoriteList(
    id: j['id'] as String,
    name: j['name'] as String,
    isDefault: j['is_default'] == true,
    itemsCount: (j['items_count'] as num?)?.toInt() ?? 0,
  );
}

class FavoriteRepository {
  FavoriteRepository(this._api);
  final ApiClient _api;

  Future<Set<String>> ids() async {
    try {
      final r = await _api.dio.get('/favorites/ids');
      return (r.data['data'] as List).map((e) => e as String).toSet();
    } catch (_) { return <String>{}; }
  }

  Future<List<PropertyListItem>> mine({String? listId}) async {
    final r = await _api.dio.get('/favorites',
        queryParameters: listId != null ? {'listId': listId} : null);
    return (r.data['data'] as List)
        .map((e) => PropertyListItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<FavoriteList>> lists() async {
    final r = await _api.dio.get('/favorites/lists');
    return (r.data['data'] as List)
        .map((e) => FavoriteList.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<bool> toggle({required String propertyId, String? listId}) async {
    final r = await _api.dio.post('/favorites/toggle',
        data: {'propertyId': propertyId, if (listId != null) 'listId': listId});
    return r.data['favorited'] == true;
  }

  Future<FavoriteList> createList(String name) async {
    final r = await _api.dio.post('/favorites/lists', data: {'name': name});
    return FavoriteList.fromJson(Map<String, dynamic>.from(r.data['data']));
  }

  Future<void> renameList(String id, String name) async {
    await _api.dio.put('/favorites/lists/$id', data: {'name': name});
  }

  Future<void> deleteList(String id) async {
    await _api.dio.delete('/favorites/lists/$id');
  }
}
