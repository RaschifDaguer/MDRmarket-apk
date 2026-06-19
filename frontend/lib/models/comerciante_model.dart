import '../utils/model_utils.dart';

enum MerchantVerificationStatus { no_verificado, verificando, verificado, rechazado }

extension MerchantVerificationStatusExtension on MerchantVerificationStatus {
  String get value {
    switch (this) {
      case MerchantVerificationStatus.no_verificado:
        return 'no_verificado';
      case MerchantVerificationStatus.verificando:
        return 'verificando';
      case MerchantVerificationStatus.verificado:
        return 'verificado';
      case MerchantVerificationStatus.rechazado:
        return 'rechazado';
    }
  }

  static MerchantVerificationStatus fromString(String value) {
    switch (value) {
      case 'no_verificado':
        return MerchantVerificationStatus.no_verificado;
      case 'verificando':
        return MerchantVerificationStatus.verificando;
      case 'verificado':
        return MerchantVerificationStatus.verificado;
      case 'rechazado':
        return MerchantVerificationStatus.rechazado;
      default:
        return MerchantVerificationStatus.no_verificado;
    }
  }
}

class Comerciante {
  final String uid;
  final String nombreNegocio;
  final String ruc;
  final String razonSocial;
  final MerchantVerificationStatus verificado;
  final DateTime? fechaVerificacion;
  final String? descripcion;
  final String? fotoPerfil;
  final String? bannerFoto;
  final double? rating;
  final int? totalVentas;
  final bool activo;
  final DateTime? fechaCreacion;

  Comerciante({
    required this.uid,
    required this.nombreNegocio,
    required this.ruc,
    required this.razonSocial,
    required this.verificado,
    this.fechaVerificacion,
    this.descripcion,
    this.fotoPerfil,
    this.bannerFoto,
    this.rating,
    this.totalVentas = 0,
    this.activo = true,
    this.fechaCreacion,
  });

  factory Comerciante.fromMap(Map<String, dynamic> map, String uid) {
    return Comerciante(
      uid: uid,
      nombreNegocio: map['nombreNegocio']?.toString() ?? map['businessName']?.toString() ?? '',
      ruc: map['ruc']?.toString() ?? '',
      razonSocial: map['razonSocial']?.toString() ?? '',
      verificado: MerchantVerificationStatusExtension.fromString(map['verificado']?.toString() ?? 'no_verificado'),
      fechaVerificacion: parseDate(map['fechaVerificacion'] ?? map['verifiedAt']),
      descripcion: map['descripcion']?.toString(),
      fotoPerfil: map['fotoPerfil']?.toString(),
      bannerFoto: map['bannerFoto']?.toString(),
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      totalVentas: map['totalVentas'] as int? ?? int.tryParse(map['totalVentas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? true,
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombreNegocio': nombreNegocio,
      'ruc': ruc,
      'razonSocial': razonSocial,
      'verificado': verificado.value,
      'fechaVerificacion': dateToString(fechaVerificacion),
      'descripcion': descripcion,
      'fotoPerfil': fotoPerfil,
      'bannerFoto': bannerFoto,
      'rating': rating ?? 0.0,
      'totalVentas': totalVentas ?? 0,
      'activo': activo,
      'fechaCreacion': dateToString(fechaCreacion),
    };
  }

  Comerciante copyWith({
    String? uid,
    String? nombreNegocio,
    String? ruc,
    String? razonSocial,
    MerchantVerificationStatus? verificado,
    DateTime? fechaVerificacion,
    String? descripcion,
    String? fotoPerfil,
    String? bannerFoto,
    double? rating,
    int? totalVentas,
    bool? activo,
    DateTime? fechaCreacion,
  }) {
    return Comerciante(
      uid: uid ?? this.uid,
      nombreNegocio: nombreNegocio ?? this.nombreNegocio,
      ruc: ruc ?? this.ruc,
      razonSocial: razonSocial ?? this.razonSocial,
      verificado: verificado ?? this.verificado,
      fechaVerificacion: fechaVerificacion ?? this.fechaVerificacion,
      descripcion: descripcion ?? this.descripcion,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      bannerFoto: bannerFoto ?? this.bannerFoto,
      rating: rating ?? this.rating,
      totalVentas: totalVentas ?? this.totalVentas,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }
}
