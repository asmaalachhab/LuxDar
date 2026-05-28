import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class MapsLauncherService {
  MapsLauncherService._();
  static final instance = MapsLauncherService._();

  Future<bool> openDirections({
    required double destinationLat,
    required double destinationLng,
    LatLng? origin,
  }) async {
    final originPart = origin == null
        ? ''
        : '&origin=${origin.latitude},${origin.longitude}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1$originPart&destination=$destinationLat,$destinationLng&travelmode=driving',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> openPlace({required double lat, required double lng}) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
