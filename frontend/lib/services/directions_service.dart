import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../config/google_maps_config.dart';

class RouteInfo {
  final List<LatLng> points;
  final double distanceKm;
  final int distanceMeters;
  final String distanceText;
  final double durationMinutes;
  final String durationText;

  RouteInfo({
    required this.points,
    required this.distanceKm,
    required this.distanceMeters,
    required this.distanceText,
    required this.durationMinutes,
    required this.durationText,
  });
}

class DirectionsService {
  static const String _baseUrl = 'https://maps.googleapis.com/maps/api/directions/json';

  Future<RouteInfo> fetchRouteInfo({
    required LatLng origin,
    required LatLng destination,
    bool includePolyline = true,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl?origin=${origin.latitude},${origin.longitude}'
      '&destination=${destination.latitude},${destination.longitude}'
      '&mode=driving&key=$kGoogleMapsApiKey',
    );

    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Google Directions API error: ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK' || data['routes'] == null || (data['routes'] as List).isEmpty) {
      final message = data['error_message'] ?? data['status'] ?? 'Ruta inválida';
      throw Exception('No se encontró ruta: $message');
    }

    final route = (data['routes'] as List).first as Map<String, dynamic>;
    final leg = ((route['legs'] as List).first) as Map<String, dynamic>;
    final distance = (leg['distance'] as Map<String, dynamic>)['value'] as num;
    final duration = (leg['duration'] as Map<String, dynamic>)['value'] as num;
    final distanceText = (leg['distance'] as Map<String, dynamic>)['text']?.toString() ?? '${(distance.toDouble() / 1000.0).toStringAsFixed(1)} km';
    final durationText = (leg['duration'] as Map<String, dynamic>)['text']?.toString() ?? '${(duration.toDouble() / 60.0).toStringAsFixed(1)} min';
    final encodedPolyline = (route['overview_polyline'] as Map<String, dynamic>)['points'] as String;

    return RouteInfo(
      points: includePolyline ? _decodePolyline(encodedPolyline) : const [],
      distanceKm: distance.toDouble() / 1000.0,
      distanceMeters: distance.toInt(),
      distanceText: distanceText,
      durationMinutes: duration.toDouble() / 60.0,
      durationText: durationText,
    );
  }

  Future<List<LatLng>> fetchRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final routeInfo = await fetchRouteInfo(origin: origin, destination: destination);
    return routeInfo.points;
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int shift = 0;
      int result = 0;
      int byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}
