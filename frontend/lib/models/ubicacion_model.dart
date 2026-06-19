import '../utils/model_utils.dart';

class Ubicacion {
  final String id;
  final String usuarioId;
  final double latitud;
  final double longitud;
  final String? direccion;
  final String? referencia;
  final DateTime? fechaActualizacion;

  Ubicacion({
    required this.id,
    required this.usuarioId,
    required this.latitud,
    required this.longitud,
    this.direccion,
    this.referencia,
    this.fechaActualizacion,
  });

  factory Ubicacion.fromMap(Map<String, dynamic> map, String id) {
    final lat = map['latitud'] is num ? (map['latitud'] as num).toDouble() : double.tryParse(map['latitud']?.toString() ?? '') ?? 0.0;
    final lon = map['longitud'] is num ? (map['longitud'] as num).toDouble() : double.tryParse(map['longitud']?.toString() ?? '') ?? 0.0;
    return Ubicacion(
      id: id,
      usuarioId: map['usuarioId']?.toString() ?? '',
      latitud: lat,
      longitud: lon,
      direccion: map['direccion']?.toString(),
      referencia: map['referencia']?.toString(),
      fechaActualizacion: parseDate(map['fechaActualizacion'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'usuarioId': usuarioId,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
      'referencia': referencia,
      'fechaActualizacion': dateToString(fechaActualizacion),
    };
  }

  Ubicacion copyWith({
    String? id,
    String? usuarioId,
    double? latitud,
    double? longitud,
    String? direccion,
    String? referencia,
    DateTime? fechaActualizacion,
  }) {
    return Ubicacion(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
      referencia: referencia ?? this.referencia,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }
}
