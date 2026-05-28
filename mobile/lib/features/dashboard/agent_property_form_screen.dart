import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import 'agent_dashboard.dart';

class AgentPropertyFormScreen extends ConsumerStatefulWidget {
  const AgentPropertyFormScreen({super.key, this.property});
  final Map<String, dynamic>? property;

  @override
  ConsumerState<AgentPropertyFormScreen> createState() => _AgentPropertyFormScreenState();
}

class _AgentPropertyFormScreenState extends ConsumerState<AgentPropertyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _surface;
  late final TextEditingController _bedrooms;
  late final TextEditingController _bathrooms;
  late final TextEditingController _address;
  late String _transactionType;
  late String _propertyType;
  bool _isLuxury = false;
  bool _saving = false;

  bool get _isEdit => widget.property != null;

  @override
  void initState() {
    super.initState();
    final p = widget.property ?? const <String, dynamic>{};
    _title = TextEditingController(text: '${p['title'] ?? ''}');
    _description = TextEditingController(text: '${p['description'] ?? ''}');
    _price = TextEditingController(text: '${p['price'] ?? ''}');
    _surface = TextEditingController(text: '${p['surface_m2'] ?? ''}');
    _bedrooms = TextEditingController(text: '${p['bedrooms'] ?? ''}');
    _bathrooms = TextEditingController(text: '${p['bathrooms'] ?? ''}');
    _address = TextEditingController(text: '${p['address'] ?? ''}');
    _transactionType = '${p['transaction_type'] ?? 'short_rental'}';
    _propertyType = '${p['property_type'] ?? 'apartment'}';
    _isLuxury = p['is_luxury'] == true;
  }

  @override
  void dispose() {
    _title.dispose(); _description.dispose(); _price.dispose(); _surface.dispose();
    _bedrooms.dispose(); _bathrooms.dispose(); _address.dispose();
    super.dispose();
  }

  int? _intOrNull(String v) => int.tryParse(v.trim());
  double? _doubleOrNull(String v) => double.tryParse(v.trim());

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final data = <String, dynamic>{
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'transactionType': _transactionType,
      'propertyType': _propertyType,
      'price': _doubleOrNull(_price.text) ?? 0,
      'surfaceM2': _intOrNull(_surface.text),
      'bedrooms': _intOrNull(_bedrooms.text),
      'bathrooms': _intOrNull(_bathrooms.text),
      'address': _address.text.trim(),
      'isLuxury': _isLuxury,
    }..removeWhere((_, v) => v == null || v == '');

    try {
      final dio = ref.read(apiClientProvider).dio;
      if (_isEdit) {
        await dio.put('/agent/properties/${widget.property!['id']}', data: data);
      } else {
        await dio.post('/agent/properties', data: data);
      }
      ref.invalidate(agentPropertiesProvider);
      ref.invalidate(agentStatsProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sauvegarde : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Modifier le bien' : 'Ajouter un bien')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Titre'), validator: (v) => v == null || v.trim().isEmpty ? 'Titre requis' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 4),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _transactionType,
              decoration: const InputDecoration(labelText: 'Transaction'),
              items: const [
                DropdownMenuItem(value: 'short_rental', child: Text('Location courte duree')),
                DropdownMenuItem(value: 'long_rental', child: Text('Location longue duree')),
                DropdownMenuItem(value: 'sale', child: Text('Vente')),
              ],
              onChanged: (v) => setState(() => _transactionType = v ?? 'short_rental'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _propertyType,
              decoration: const InputDecoration(labelText: 'Type de bien'),
              items: const [
                DropdownMenuItem(value: 'apartment', child: Text('Appartement')),
                DropdownMenuItem(value: 'villa', child: Text('Villa')),
                DropdownMenuItem(value: 'riad', child: Text('Riad')),
                DropdownMenuItem(value: 'office', child: Text('Bureau')),
                DropdownMenuItem(value: 'land', child: Text('Terrain')),
              ],
              onChanged: (v) => setState(() => _propertyType = v ?? 'apartment'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix DH'), validator: (v) => (v == null || double.tryParse(v) == null) ? 'Prix valide requis' : null),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextFormField(controller: _surface, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Surface m²'))),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _bedrooms, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Chambres'))),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _bathrooms, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'SDB'))),
            ]),
            const SizedBox(height: 12),
            TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Adresse / quartier')),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('Bien luxe'),
              value: _isLuxury,
              onChanged: (v) => setState(() => _isLuxury = v),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
              label: Text(_isEdit ? 'Enregistrer' : 'Créer'),
            ),
          ],
        ),
      ),
    );
  }
}
