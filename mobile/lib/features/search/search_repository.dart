import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(apiClientProvider)),
);

class AutocompleteItem {
  AutocompleteItem({
    required this.kind,
    required this.name,
    this.cityName,
    this.propertyId,
  });

  final String kind; // city | neighborhood | address | property
  final String name;
  final String? cityName;
  final String? propertyId;
}

class SearchRepository {
  SearchRepository(this._api);
  final ApiClient _api;

  static const _kLocalHistory = 'luxdar.search.history';

  Future<List<AutocompleteItem>> autocomplete(String q) async {
    if (q.trim().length < 2) return [];
    final r = await _api.dio.get('/search/autocomplete', queryParameters: {'q': q});
    return (r.data['data'] as List).map((e) => AutocompleteItem(
      kind: e['kind'] as String,
      name: e['name'] as String,
      cityName: e['city_name'] as String?,
      propertyId: e['property_id'] as String?,
    )).toList();
  }

  /// Historique local (toujours dispo, même hors-ligne).
  Future<List<String>> localHistory() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList(_kLocalHistory) ?? [];
  }

  Future<void> pushLocal(String q) async {
    if (q.trim().isEmpty) return;
    final p = await SharedPreferences.getInstance();
    final cur = p.getStringList(_kLocalHistory) ?? [];
    cur.remove(q);
    cur.insert(0, q);
    while (cur.length > 12) {
      cur.removeLast();
    }
    await p.setStringList(_kLocalHistory, cur);
  }

  Future<void> clearLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kLocalHistory);
  }

  /// Historique serveur (synchronisé pour les utilisateurs connectés).
  Future<void> pushRemote({String? query, Map<String, dynamic>? filters}) async {
    try {
      await _api.dio.post('/search/history', data: {'query': query, 'filters': filters});
    } catch (_) { /* offline ok */ }
  }
}
