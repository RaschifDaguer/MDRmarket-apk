import '../utils/model_utils.dart';

enum TipoPago { qr, tarjeta, efectivo, billetera_digital }

extension TipoPagoExtension on TipoPago {
  String get value {
    switch (this) {
      case TipoPago.qr:
        return 'qr';
      case TipoPago.tarjeta:
        return 'tarjeta';
      case TipoPago.efectivo:
        return 'efectivo';
      case TipoPago.billetera_digital:
        return 'billetera_digital';
    }
  }

  String get displayName {
    switch (this) {
      case TipoPago.qr:
        return 'Código QR';
      case TipoPago.tarjeta:
        return 'Tarjeta';
      case TipoPago.efectivo:
        return 'Efectivo';
      case TipoPago.billetera_digital:
        return 'Billetera Digital';
    }
  }

  static TipoPago fromString(String value) {
    switch (value) {
      case 'qr':
        return TipoPago.qr;
      case 'tarjeta':
        return TipoPago.tarjeta;
      case 'efectivo':
        return TipoPago.efectivo;
      case 'billetera_digital':
        return TipoPago.billetera_digital;
      default:
        return TipoPago.efectivo;
    }
  }
}

enum EstadoPago { pendiente, completado, fallido, reembolsado }

extension EstadoPagoExtension on EstadoPago {
  String get value {
    switch (this) {
      case EstadoPago.pendiente:
        return 'pendiente';
      case EstadoPago.completado:
        return 'completado';
      case EstadoPago.fallido:
        return 'fallido';
      case EstadoPago.reembolsado:
        return 'reembolsado';
    }
  }

  static EstadoPago fromString(String value) {
    switch (value) {
      case 'pendiente':
        return EstadoPago.pendiente;
      case 'completado':
        return EstadoPago.completado;
      case 'fallido':
        return EstadoPago.fallido;
      case 'reembolsado':
        return EstadoPago.reembolsado;
      default:
        return EstadoPago.pendiente;
    }
  }
}

class Pago {
  final String id;
  final String pedidoId;
  final double monto;
  final TipoPago tipoPago;
  final EstadoPago estado;
  final DateTime? fecha;
  final String? referenciaPago;
  final String? detalles;

  Pago({
    required this.id,
    required this.pedidoId,
    required this.monto,
    required this.tipoPago,
    required this.estado,
    this.fecha,
    this.referenciaPago,
    this.detalles,
  });

  factory Pago.fromMap(Map<String, dynamic> map, String id) {
    return Pago(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? map['pedido_id']?.toString() ?? '',
      monto: map['monto'] is num ? (map['monto'] as num).toDouble() : double.tryParse(map['monto']?.toString() ?? '') ?? 0.0,
      tipoPago: TipoPagoExtension.fromString(map['tipoPago']?.toString() ?? map['tipo_pago']?.toString() ?? 'efectivo'),
      estado: EstadoPagoExtension.fromString(map['estado']?.toString() ?? 'pendiente'),
      fecha: parseDate(map['fecha'] ?? map['createdAt'] ?? map['fecha']),
      referenciaPago: map['referenciaPago']?.toString() ?? map['referencia_pago']?.toString(),
      detalles: map['detalles']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedido_id': pedidoId,
      'monto': monto,
      'tipo_pago': tipoPago.value,
      'estado': estado.value,
      'fecha': dateToString(fecha),
      'referencia_pago': referenciaPago,
      'detalles': detalles,
    };
  }

  Pago copyWith({
    String? id,
    String? pedidoId,
    double? monto,
    TipoPago? tipoPago,
    EstadoPago? estado,
    DateTime? fecha,
    String? referenciaPago,
    String? detalles,
  }) {
    return Pago(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      monto: monto ?? this.monto,
      tipoPago: tipoPago ?? this.tipoPago,
      estado: estado ?? this.estado,
      fecha: fecha ?? this.fecha,
      referenciaPago: referenciaPago ?? this.referenciaPago,
      detalles: detalles ?? this.detalles,
    );
  }
}
