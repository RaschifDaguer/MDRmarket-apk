import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../config/google_maps_config.dart';

class GeocodingService {
  /// Reverse geocode latitude/longitude to a human readable address using
  /// Google Geocoding API. Returns the formatted address or null on failure.
  static Future<String?> reverseGeocode(LatLng latLng) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/geocode/json?latlng=${latLng.latitude},${latLng.longitude}&key=$kGoogleMapsApiKey&language=es'
    );

    try {
      final resp = await http.get(url);
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;
      final results = data['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;
      final first = results.first as Map<String, dynamic>;
      return first['formatted_address']?.toString();
    } catch (_) {
      return null;
    }
  }
}
