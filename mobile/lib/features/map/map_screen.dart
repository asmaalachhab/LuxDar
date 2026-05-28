import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/services/location_service.dart';
import '../../core/services/maps_launcher_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/models/property.dart';
import '../property/property_repository.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  // Centre Maroc (Casablanca)
  static const _initial = CameraPosition(target: LatLng(33.5731, -7.5898), zoom: 12);

  final Completer<GoogleMapController> _mapCtrl = Completer<GoogleMapController>();
  Set<Marker> _markers = {};
  bool _loading = true;
  LatLng _lastCenter = _initial.target;
  PropertyListItem? _selected;

  @override
  void initState() {
    super.initState();
    _loadProperties(_initial.target, 30);
  }

  Future<void> _loadProperties(LatLng center, double radiusKm, {String? query}) async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(propertyRepositoryProvider);
      final list = await repo.search({
        'lat': center.latitude,
        'lng': center.longitude,
        'radiusKm': radiusKm,
        'limit': 60,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        'sort': 'nearest',
      });
      await _buildMarkers(list);
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buildMarkers(List<PropertyListItem> list) async {
    final ms = <Marker>{};
    for (final p in list) {
      final lat = p.latitude;
      final lng = p.longitude;
      if (lat == null || lng == null) continue;
      final icon = await _priceMarker(p);
      ms.add(Marker(
        markerId: MarkerId(p.id),
        position: LatLng(lat, lng),
        icon: icon,
        consumeTapEvents: true,
        onTap: () => setState(() => _selected = p),
      ));
    }
    if (mounted) setState(() => _markers = ms);
  }

  /// Marker en forme de "pilule" dorée affichant le prix abrégé.
  Future<BitmapDescriptor> _priceMarker(PropertyListItem p) async {
    final label = _shortPrice(p);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Color(0xFF0B0B0D),
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final w = tp.width + 36;
    const h = 56.0;
    final rect = RRect.fromLTRBR(0, 0, w, h, const Radius.circular(28));
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFD4A24C));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFF0B0B0D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));

    final img = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(bytes!.buffer.asUint8List());
  }

  String _shortPrice(PropertyListItem p) {
    final v = p.price;
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M DH';
    if (v >= 1000) return '${(v / 1000).round()}k DH';
    return '${v.round()} DH';
  }

  Future<void> _goToMyLocation() async {
    final loc = await LocationService.instance.current();
    if (loc == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Position non disponible. Activez le GPS.')),
      );
      return;
    }
    final c = await _mapCtrl.future;
    final target = LatLng(loc.lat, loc.lng);
    await c.animateCamera(CameraUpdate.newLatLngZoom(target, 13));
    _loadProperties(target, 15);
  }

  Future<void> _searchHere({String? query}) async {
    final c = await _mapCtrl.future;
    final bounds = await c.getVisibleRegion();
    final center = LatLng(
      (bounds.northeast.latitude + bounds.southwest.latitude) / 2,
      (bounds.northeast.longitude + bounds.southwest.longitude) / 2,
    );
    final radiusKm = _haversineKm(center, bounds.northeast);
    _loadProperties(center, radiusKm, query: query);
  }

  double _haversineKm(LatLng a, LatLng b) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(a.latitude)) * math.cos(rad(b.latitude)) *
            math.sin(dLng / 2) * math.sin(dLng / 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(h)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        GoogleMap(
          initialCameraPosition: _initial,
          markers: _markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          onMapCreated: (c) {
            if (!_mapCtrl.isCompleted) _mapCtrl.complete(c);
          },
          onCameraMove: (p) => _lastCenter = p.target,
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  color: AppColors.black,
                  onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Material(
                  borderRadius: BorderRadius.circular(30),
                  elevation: 2,
                  child: TextField(
                    onSubmitted: (value) => _searchHere(query: value),
                    decoration: const InputDecoration(
                      hintText: 'Recherche sur la carte…',
                      prefixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.all(Radius.circular(30)),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Positioned(
          right: 12, bottom: _selected == null ? 100 : 270,
          child: Column(children: [
            FloatingActionButton(
              heroTag: 'searchHere',
              backgroundColor: Colors.white,
              foregroundColor: AppColors.black,
              onPressed: _searchHere,
              child: const Icon(Icons.refresh),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.extended(
              heroTag: 'me',
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.black,
              onPressed: _goToMyLocation,
              icon: const Icon(Icons.my_location),
              label: const Text('Autour de moi'),
            ),
          ]),
        ),
        if (_loading)
          Positioned(
            top: 80, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(30),
                  boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black12)],
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold)),
                  SizedBox(width: 10),
                  Text('Chargement…'),
                ]),
              ),
            ),
          ),
        if (_selected != null)
          Positioned(
            left: 12, right: 12, bottom: 30,
            child: _SelectedCard(
              property: _selected!,
              onClose: () => setState(() => _selected = null),
              onOpen: () => context.push('/property/${_selected!.id}'),
              onDirections: () async {
                final lat = _selected!.latitude;
                final lng = _selected!.longitude;
                if (lat == null || lng == null) return;
                final loc = await LocationService.instance.current();
                await MapsLauncherService.instance.openDirections(
                  destinationLat: lat,
                  destinationLng: lng,
                  origin: loc == null ? null : LatLng(loc.lat, loc.lng),
                );
              },
            ),
          ),
      ]),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.property, required this.onClose, required this.onOpen, required this.onDirections});
  final PropertyListItem property;
  final VoidCallback onClose;
  final VoidCallback onOpen;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: property.coverUrl != null
                ? Image.network(property.coverUrl!, width: 90, height: 90, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 90, height: 90, color: AppColors.gray200))
                : Container(width: 90, height: 90, color: AppColors.gray200),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(property.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(PriceFormatter.forTransaction(property.price, property.transactionType),
                style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(children: [
                ElevatedButton(
                  onPressed: onOpen,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(80, 36)),
                  child: const Text('Voir'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onDirections,
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('Itinéraire'),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: onClose),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
