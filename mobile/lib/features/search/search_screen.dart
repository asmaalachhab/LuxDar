import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/models/property.dart';
import '../../shared/widgets/property_card.dart';
import '../property/property_repository.dart';
import 'filters_sheet.dart';
import 'search_filters.dart';
import 'search_repository.dart';
import 'voice_search.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _q = TextEditingController();
  SearchFilters _filters = SearchFilters();
  Future<List<PropertyListItem>>? _future;
  List<String> _history = [];
  List<AutocompleteItem> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _run();
    _refreshHistory();
  }

  void _run() {
    _filters.query = _q.text.trim().isEmpty ? null : _q.text.trim();
    setState(() {
      _future = ref.read(propertyRepositoryProvider).search(_filters.toQuery());
    });
    if (_filters.query != null) {
      ref.read(searchRepositoryProvider).pushLocal(_filters.query!);
      ref.read(searchRepositoryProvider).pushRemote(
        query: _filters.query, filters: _filters.toQuery());
      _refreshHistory();
    }
  }

  Future<void> _refreshHistory() async {
    final h = await ref.read(searchRepositoryProvider).localHistory();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _onChanged(String v) async {
    if (v.trim().length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    final s = await ref.read(searchRepositoryProvider).autocomplete(v);
    if (mounted) setState(() => _suggestions = s);
  }

  Future<void> _openFilters() async {
    final r = await FiltersSheet.show(context, _filters);
    if (r != null) {
      setState(() => _filters = r);
      _run();
    }
  }

  Future<void> _voice() async {
    final r = await VoiceSearchSheet.show(context);
    if (r != null && r.isNotEmpty) {
      _q.text = r;
      _run();
    }
  }


  IconData _suggestionIcon(String kind) {
    switch (kind) {
      case 'city':
        return Icons.location_city;
      case 'property':
        return Icons.home_work_outlined;
      case 'address':
        return Icons.signpost_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recherche')),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _q,
                  onSubmitted: (_) => _run(),
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: 'Ville, quartier, type de bien…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.mic_none),
                      onPressed: _voice,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Badge.count(
                count: _filters.activeCount,
                isLabelVisible: _filters.activeCount > 0,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.black,
                  ),
                  icon: const Icon(Icons.tune),
                  onPressed: _openFilters,
                ),
              ),
            ]),
          ),
          if (_suggestions.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                itemBuilder: (_, i) {
                  final s = _suggestions[i];
                  return ListTile(
                    dense: true,
                    leading: Icon(_suggestionIcon(s.kind), color: AppColors.gold),
                    title: Text(s.name),
                    subtitle: s.cityName != null ? Text(s.cityName!) : null,
                    onTap: () {
                      if (s.kind == 'property' && s.propertyId != null) {
                        context.push('/property/${s.propertyId}');
                        return;
                      }
                      if (s.kind == 'city') {
                        _filters.city = s.name;
                      } else if (s.kind == 'neighborhood') {
                        _filters.neighborhood = s.name;
                      }
                      _q.text = s.name;
                      _suggestions = [];
                      _run();
                    },
                  );
                },
              ),
            )
          else if (_history.isNotEmpty && _q.text.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                const Icon(Icons.history, size: 16, color: AppColors.gray500),
                const SizedBox(width: 6),
                Text('Récents', style: Theme.of(context).textTheme.bodySmall),
                const Spacer(),
                TextButton(
                  onPressed: () async {
                    await ref.read(searchRepositoryProvider).clearLocal();
                    _refreshHistory();
                  },
                  child: const Text('Effacer'),
                ),
              ]),
            ),
          if (_history.isNotEmpty && _q.text.isEmpty && _suggestions.isEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _history.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  avatar: const Icon(Icons.history, size: 16),
                  label: Text(_history[i]),
                  onPressed: () { _q.text = _history[i]; _run(); },
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<PropertyListItem>>(
              future: _future,
              builder: (_, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.gold));
                }
                if (snap.hasError) {
                  return const Center(child: Text('Erreur. Vérifiez le backend.'));
                }
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return const Center(child: Text("Aucun résultat. Essayez d'élargir les filtres."));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => PropertyCard(
                    property: list[i],
                    wide: true,
                    onTap: () => context.push('/property/${list[i].id}'),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
