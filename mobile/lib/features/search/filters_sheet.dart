import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'search_filters.dart';

class FiltersSheet extends StatefulWidget {
  const FiltersSheet({super.key, required this.initial});
  final SearchFilters initial;

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();

  static Future<SearchFilters?> show(BuildContext context, SearchFilters initial) {
    return showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FiltersSheet(initial: initial),
    );
  }
}

class _FiltersSheetState extends State<FiltersSheet> {
  late SearchFilters f;

  static const _features = [
    ('pool', 'Piscine', Icons.pool),
    ('parking', 'Parking', Icons.local_parking),
    ('ac', 'Climatisation', Icons.ac_unit),
    ('wifi', 'Wi-Fi', Icons.wifi),
    ('sea_view', 'Vue mer', Icons.waves),
    ('pets', 'Animaux', Icons.pets),
    ('elevator', 'Ascenseur', Icons.elevator),
    ('security', 'Sécurité', Icons.security),
    ('gym', 'Salle de sport', Icons.fitness_center),
    ('garden', 'Jardin', Icons.park),
  ];

  @override
  void initState() {
    super.initState();
    f = widget.initial.copy();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scroll) => Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4, decoration: BoxDecoration(
          color: AppColors.gray300, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: Text('Filtres', style: Theme.of(context).textTheme.titleLarge)),
            TextButton(
              onPressed: () => setState(() => f = SearchFilters()),
              child: const Text('Réinitialiser'),
            ),
          ]),
        ),
        const Divider(),
        Expanded(
          child: ListView(controller: scroll, padding: const EdgeInsets.all(20), children: [
            _section('Localisation'),
            TextFormField(
              initialValue: f.city ?? '',
              decoration: const InputDecoration(
                labelText: 'Ville',
                prefixIcon: Icon(Icons.location_city),
              ),
              onChanged: (v) => f.city = v.trim().isEmpty ? null : v.trim(),
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: f.neighborhood ?? '',
              decoration: const InputDecoration(
                labelText: 'Quartier',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              onChanged: (v) => f.neighborhood = v.trim().isEmpty ? null : v.trim(),
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: f.address ?? '',
              decoration: const InputDecoration(
                labelText: 'Adresse',
                prefixIcon: Icon(Icons.signpost_outlined),
              ),
              onChanged: (v) => f.address = v.trim().isEmpty ? null : v.trim(),
            ),
            const SizedBox(height: 20),
            _section('Transaction'),
            Wrap(spacing: 8, children: const [
              ('all', 'Toutes'), ('short_rental', 'Courte durée'),
              ('long_rental', 'Longue durée'), ('sale', 'Vente'),
            ].map((p) => ChoiceChip(
              label: Text(p.$2),
              selected: f.transaction == p.$1,
              onSelected: (_) => setState(() => f.transaction = p.$1),
            )).toList()),
            const SizedBox(height: 16),
            _section('Type de bien'),
            Wrap(spacing: 8, runSpacing: 8, children: const [
              ('all', 'Tous'), ('apartment', 'Appartement'), ('villa', 'Villa'),
              ('house', 'Maison'), ('riad', 'Riad'), ('studio', 'Studio'),
              ('land', 'Terrain'), ('commercial', 'Local'), ('office', 'Bureau'),
            ].map((p) => ChoiceChip(
              label: Text(p.$2),
              selected: f.type == p.$1,
              onSelected: (_) => setState(() => f.type = p.$1),
            )).toList()),
            const SizedBox(height: 20),
            _section('Prix (DH)'),
            Row(children: [
              Expanded(child: _numField('Min', f.minPrice, (v) => f.minPrice = v)),
              const SizedBox(width: 10),
              Expanded(child: _numField('Max', f.maxPrice, (v) => f.maxPrice = v)),
            ]),
            const SizedBox(height: 20),
            _section('Surface (m²)'),
            Row(children: [
              Expanded(child: _numField('Min', f.minSurface, (v) => f.minSurface = v)),
              const SizedBox(width: 10),
              Expanded(child: _numField('Max', f.maxSurface, (v) => f.maxSurface = v)),
            ]),
            const SizedBox(height: 20),
            _section('Chambres'),
            _intCounter(f.bedrooms ?? 0, (v) => f.bedrooms = v == 0 ? null : v),
            const SizedBox(height: 16),
            _section('Salles de bain'),
            _intCounter(f.bathrooms ?? 0, (v) => f.bathrooms = v == 0 ? null : v),
            const SizedBox(height: 20),
            _section('Équipements'),
            Wrap(spacing: 8, runSpacing: 8, children: _features.map((feat) {
              final selected = f.features.contains(feat.$1);
              return FilterChip(
                avatar: Icon(feat.$3, size: 16,
                  color: selected ? AppColors.black : AppColors.gold),
                label: Text(feat.$2),
                selected: selected,
                onSelected: (v) => setState(() {
                  if (v) {
                    f.features.add(feat.$1);
                  } else {
                    f.features.remove(feat.$1);
                  }
                }),
                selectedColor: AppColors.gold,
              );
            }).toList()),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: f.luxury,
              activeColor: AppColors.gold,
              title: const Text('Biens de luxe uniquement'),
              onChanged: (v) => setState(() => f.luxury = v),
            ),
            const SizedBox(height: 20),
            _section('Trier par'),
            Wrap(spacing: 8, children: const [
              ('newest', 'Nouveautés'), ('price_asc', 'Prix ↑'),
              ('price_desc', 'Prix ↓'), ('popular', 'Populaires'),
            ].map((p) => ChoiceChip(
              label: Text(p.$2),
              selected: f.sort == p.$1,
              onSelected: (_) => setState(() => f.sort = p.$1),
            )).toList()),
            const SizedBox(height: 30),
          ]),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(f),
              child: const Text('Appliquer les filtres'),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _numField(String label, double? value, ValueChanged<double?> on) {
    return TextFormField(
      initialValue: value?.toStringAsFixed(0) ?? '',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      onChanged: (v) => setState(() => on(double.tryParse(v))),
    );
  }

  Widget _intCounter(int value, ValueChanged<int> on) {
    return Row(children: [
      IconButton.outlined(
        onPressed: value > 0 ? () => setState(() => on(value - 1)) : null,
        icon: const Icon(Icons.remove),
      ),
      const SizedBox(width: 20),
      Text(value == 0 ? 'Indifférent' : '$value+',
        style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(width: 20),
      IconButton.outlined(
        onPressed: () => setState(() => on(value + 1)),
        icon: const Icon(Icons.add),
      ),
    ]);
  }
}
