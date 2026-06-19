import '../utils/model_utils.dart';

enum VehicleType { moto, bicicleta, auto, camion }

extension VehicleTypeExtension on VehicleType {
  String get value {
    switch (this) {
      case VehicleType.moto:
        return 'moto';
      case VehicleType.bicicleta:
        return 'bicicleta';
      case VehicleType.auto:
        return 'auto';
      case VehicleType.camion:
        return 'camion';
    }
  }

  String get displayName {
    switch (this) {
      case VehicleType.moto:
        return 'Moto';
      case VehicleType.bicicleta:
        return 'Bicicleta';
      case VehicleType.auto:
        return 'Auto';
      case VehicleType.camion:
        return 'Camión';
    }
  }

  static VehicleType fromString(String value) {
    switch (value) {
      case 'moto':
        return VehicleType.moto;
      case 'bicicleta':
        return VehicleType.bicicleta;
      case 'auto':
        return VehicleType.auto;
      case 'camion':
        return VehicleType.camion;
      default:
        return VehicleType.moto;
    }
  }
}

class Repartidor {
  final String uid;
  final bool disponible;
  final bool verificado;
  final VehicleType tipoVehiculo;
  final String? placaVehiculo;
  final String? numeroLicencia;
  final DateTime? fechaVerificacion;
  final double? rating;
  final int? totalEntregas;
  final bool activo;

  Repartidor({
    required this.uid,
    required this.disponible,
    required this.verificado,
    required this.tipoVehiculo,
    this.placaVehiculo,
    this.numeroLicencia,
    this.fechaVerificacion,
    this.rating,
    this.totalEntregas = 0,
    this.activo = true,
  });

  factory Repartidor.fromMap(Map<String, dynamic> map, String uid) {
    return Repartidor(
      uid: uid,
      disponible: map['disponible'] as bool? ?? false,
      verificado: map['verificado'] as bool? ?? false,
      tipoVehiculo: VehicleTypeExtension.fromString(map['tipoVehiculo']?.toString() ?? 'moto'),
      placaVehiculo: map['placaVehiculo']?.toString(),
      numeroLicencia: map['numeroLicencia']?.toString(),
      fechaVerificacion: parseDate(map['fechaVerificacion'] ?? map['verifiedAt']),
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      totalEntregas: map['totalEntregas'] as int? ?? int.tryParse(map['totalEntregas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'disponible': disponible,
      'verificado': verificado,
      'tipoVehiculo': tipoVehiculo.value,
      'placaVehiculo': placaVehiculo,
      'numeroLicencia': numeroLicencia,
      'fechaVerificacion': dateToString(fechaVerificacion),
      'rating': rating ?? 0.0,
      'totalEntregas': totalEntregas ?? 0,
      'activo': activo,
    };
  }

  Repartidor copyWith({
    String? uid,
    bool? disponible,
    bool? verificado,
    VehicleType? tipoVehiculo,
    String? placaVehiculo,
    String? numeroLicencia,
    DateTime? fechaVerificacion,
    double? rating,
    int? totalEntregas,
    bool? activo,
  }) {
    return Repartidor(
      uid: uid ?? this.uid,
      disponible: disponible ?? this.disponible,
      verificado: verificado ?? this.verificado,
      tipoVehiculo: tipoVehiculo ?? this.tipoVehiculo,
      placaVehiculo: placaVehiculo ?? this.placaVehiculo,
      numeroLicencia: numeroLicencia ?? this.numeroLicencia,
      fechaVerificacion: fechaVerificacion ?? this.fechaVerificacion,
      rating: rating ?? this.rating,
      totalEntregas: totalEntregas ?? this.totalEntregas,
      activo: activo ?? this.activo,
    );
  }
}
