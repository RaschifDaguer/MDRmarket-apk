import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/ubicacion_model.dart';

const String _locationApiBaseUrl = 'https://mdrmarket-docker-production.up.railway.app/api';

Map<String, dynamic> _normalizeMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return raw.map((key, value) => MapEntry(key.toString(), value));
  return {};
}

class LocationService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: _locationApiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.json,
  ));

  Future<bool> requestLocationPermission() async {
    try {
      final permission = await Geolocator.requestPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      debugPrint('Error solicitando permisos: $e');
      return false;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<Position?> getCurrentLocation() async {
    try {
      final hasPermission = await requestLocationPermission();
      if (!hasPermission) return null;

      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) return null;

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      debugPrint('Error obteniendo ubicación: $e');
      return null;
    }
  }

  Future<void> guardarUbicacion({
    required String usuarioId,
    required double latitud,
    required double longitud,
    String? direccion,
    String? referencia,
  }) async {
    try {
      await _dio.post('/ubicaciones', data: {
        'usuarioId': usuarioId,
        'latitud': latitud,
        'longitud': longitud,
        'direccion': direccion,
        'referencia': referencia,
        'fechaActualizacion': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error guardando ubicación: $e');
      rethrow;
    }
  }

  Future<Ubicacion?> obtenerUbicacionUsuario(String usuarioId) async {
    try {
      final response = await _dio.get('/ubicaciones/$usuarioId');
      final data = _normalizeMap(response.data);
      if (data.isEmpty) return null;
      return Ubicacion.fromMap(data, data['id']?.toString() ?? usuarioId);
    } catch (e) {
      debugPrint('Error obteniendo ubicación: $e');
      return null;
    }
  }

  Future<double> getDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) async {
    try {
      return Geolocator.distanceBetween(
        startLatitude,
        startLongitude,
        endLatitude,
        endLongitude,
      ) / 1000;
    } catch (e) {
      debugPrint('Error calculando distancia: $e');
      return 0.0;
    }
  }

  Stream<Position> getLocationUpdates({
    int distanceFilter = 10,
    int intervalDuration = 5000,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        timeLimit: Duration(milliseconds: intervalDuration),
      ),
    );
  }

  Future<List<String>> obtenerRepartidoresCercanos(
    double latitud,
    double longitud,
    double radiusKm,
  ) async {
    try {
      final response = await _dio.get('/ubicaciones/repartidores', queryParameters: {
        'latitud': latitud,
        'longitud': longitud,
        'radiusKm': radiusKm,
      });
      final items = response.data;
      if (items is List) {
        return items
            .map((item) {
              final data = _normalizeMap(item);
              return data['usuarioId']?.toString() ?? '';
            })
            .where((id) => id.isNotEmpty)
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error obteniendo repartidores cercanos: $e');
      return [];
    }
  }

  Future<void> actualizarUbicacionRepartidor({
    required String repartidorId,
    required double latitud,
    required double longitud,
  }) async {
    try {
      await _dio.patch('/repartidores_ubicacion/$repartidorId', data: {
        'repartidorId': repartidorId,
        'latitud': latitud,
        'longitud': longitud,
        'fechaActualizacion': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error actualizando ubicación del repartidor: $e');
      rethrow;
    }
  }

  Future<Map<String, double>?> obtenerUbicacionRepartidor(String repartidorId) async {
    try {
      final response = await _dio.get('/repartidores_ubicacion/$repartidorId');
      final data = _normalizeMap(response.data);
      if (data.isEmpty) return null;
      return {
        'latitud': (data['latitud'] as num?)?.toDouble() ?? 0.0,
        'longitud': (data['longitud'] as num?)?.toDouble() ?? 0.0,
      };
    } catch (e) {
      debugPrint('Error obteniendo ubicación del repartidor: $e');
      return null;
    }
  }
}
