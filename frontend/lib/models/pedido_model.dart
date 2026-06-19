import '../utils/model_utils.dart';

enum EstadoPedido {
  pendiente,
  confirmado,
  preparando,
  listo,
  en_camino,
  entregado,
  cancelado
}

extension EstadoPedidoExtension on EstadoPedido {
  String get value {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'pendiente';
      case EstadoPedido.confirmado:
        return 'confirmado';
      case EstadoPedido.preparando:
        return 'preparando';
      case EstadoPedido.listo:
        return 'listo';
      case EstadoPedido.en_camino:
        return 'en_camino';
      case EstadoPedido.entregado:
        return 'entregado';
      case EstadoPedido.cancelado:
        return 'cancelado';
    }
  }

  String get displayName {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'Pendiente';
      case EstadoPedido.confirmado:
        return 'Confirmado';
      case EstadoPedido.preparando:
        return 'Preparando';
      case EstadoPedido.listo:
        return 'Listo';
      case EstadoPedido.en_camino:
        return 'En camino';
      case EstadoPedido.entregado:
        return 'Entregado';
      case EstadoPedido.cancelado:
        return 'Cancelado';
    }
  }

  static EstadoPedido fromString(String value) {
    switch (value) {
      case 'pendiente':
        return EstadoPedido.pendiente;
      case 'confirmado':
        return EstadoPedido.confirmado;
      case 'preparando':
        return EstadoPedido.preparando;
      case 'listo':
        return EstadoPedido.listo;
      case 'en_camino':
        return EstadoPedido.en_camino;
      case 'entregado':
        return EstadoPedido.entregado;
      case 'cancelado':
        return EstadoPedido.cancelado;
      default:
        return EstadoPedido.pendiente;
    }
  }
}

/// Lightweight store data used for Routes API waypoints.
class TiendaLatLng {
  final String id;
  final String nombre;
  final double latitud;
  final double longitud;

  const TiendaLatLng({
    required this.id,
    required this.nombre,
    required this.latitud,
    required this.longitud,
  });

  factory TiendaLatLng.fromMap(Map<String, dynamic> m) => TiendaLatLng(
        id:       m['id']?.toString() ?? '',
        nombre:   m['nombre']?.toString() ?? '',
        latitud:  (m['latitud']  as num?)?.toDouble() ?? 0.0,
        longitud: (m['longitud'] as num?)?.toDouble() ?? 0.0,
      );
}

class Pedido {
  final String id;
  final String clienteId;
  final String comercianteId;
  final String? repartidorId;
  final EstadoPedido estado;
  final double subtotal;
  final double costoEnvio;
  final double comisiones;
  final double total;
  final String? notas;
  final DateTime? fechaCreacion;
  final DateTime? fechaConfirmacion;
  final DateTime? fechaEntrega;
  final String? direccionEntrega;
  final double? latitudEntrega;
  final double? longitudEntrega;
  /// Stores involved in this order (populated by /pedidos/{id} endpoint).
  final List<TiendaLatLng> tiendas;

  Pedido({
    required this.id,
    required this.clienteId,
    required this.comercianteId,
    this.repartidorId,
    required this.estado,
    required this.subtotal,
    required this.costoEnvio,
    required this.comisiones,
    required this.total,
    this.notas,
    this.fechaCreacion,
    this.fechaConfirmacion,
    this.fechaEntrega,
    this.direccionEntrega,
    this.latitudEntrega,
    this.longitudEntrega,
    this.tiendas = const [],
  });

  factory Pedido.fromMap(Map<String, dynamic> map, String id) {
    double toNum(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;

    // Backend keys: subtotal_productos, monto_total, costo_envio, comisiones, total
    final subtotalRaw    = map['subtotal_productos'] ?? map['subtotal'] ?? 0;
    final costoRaw       = map['costo_envio']  ?? map['costoEnvio']  ?? 0;
    final comisionesRaw  = map['comisiones']   ?? 0;
    final totalRaw       = map['monto_total']  ?? map['total']        ?? 0;

    return Pedido(
      id: id,
      clienteId:      map['id_cliente']?.toString()     ?? map['clienteId']?.toString()     ?? map['cliente_id']?.toString()     ?? '',
      comercianteId:  map['id_comerciante']?.toString() ?? map['comercianteId']?.toString() ?? map['comerciante_id']?.toString() ?? '',
      repartidorId:   map['id_repartidor']?.toString()  ?? map['repartidorId']?.toString()  ?? map['repartidor_id']?.toString(),
      estado:         EstadoPedidoExtension.fromString(map['estado']?.toString() ?? 'pendiente'),
      subtotal:       toNum(subtotalRaw),
      costoEnvio:     toNum(costoRaw),
      comisiones:     toNum(comisionesRaw),
      total:          toNum(totalRaw),
      notas:          map['notas']?.toString(),
      fechaCreacion:  parseDate(map['created_at']  ?? map['fechaCreacion']      ?? map['createdAt']   ?? map['fecha_creacion']),
      fechaConfirmacion: parseDate(map['fecha_confirmacion'] ?? map['fechaConfirmacion'] ?? map['confirmedAt']),
      fechaEntrega:   parseDate(map['fecha_entrega'] ?? map['fechaEntrega']     ?? map['deliveredAt']),
      direccionEntrega: map['direccion_entrega']?.toString() ?? map['direccionEntrega']?.toString(),
      latitudEntrega: toNum(map['latitud_entrega']  ?? map['latitudEntrega']),
      longitudEntrega: toNum(map['longitud_entrega'] ?? map['longitudEntrega']),
      tiendas: () {
        final raw = map['tiendas'];
        if (raw is! List) return <TiendaLatLng>[];
        return raw
            .whereType<Map>()
            .map((m) => TiendaLatLng.fromMap(Map<String, dynamic>.from(m)))
            .where((t) => t.latitud != 0.0 && t.longitud != 0.0)
            .toList();
      }(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id_cliente': clienteId,
      'id_comerciante': comercianteId,
      'repartidor_id': repartidorId,
      'estado': estado.value,
      'subtotal': subtotal,
      'costo_envio': costoEnvio,
      'comisiones': comisiones,
      'total': total,
      'notas': notas,
      'fecha_creacion': dateToString(fechaCreacion),
      'fecha_confirmacion': dateToString(fechaConfirmacion),
      'fecha_entrega': dateToString(fechaEntrega),
      'direccion_entrega': direccionEntrega,
      'latitud_entrega': latitudEntrega,
      'longitud_entrega': longitudEntrega,
    };
  }

  Pedido copyWith({
    String? id,
    String? clienteId,
    String? comercianteId,
    String? repartidorId,
    EstadoPedido? estado,
    double? subtotal,
    double? costoEnvio,
    double? comisiones,
    double? total,
    String? notas,
    DateTime? fechaCreacion,
    DateTime? fechaConfirmacion,
    DateTime? fechaEntrega,
    String? direccionEntrega,
    double? latitudEntrega,
    double? longitudEntrega,
    List<TiendaLatLng>? tiendas,
  }) {
    return Pedido(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      comercianteId: comercianteId ?? this.comercianteId,
      repartidorId: repartidorId ?? this.repartidorId,
      estado: estado ?? this.estado,
      subtotal: subtotal ?? this.subtotal,
      costoEnvio: costoEnvio ?? this.costoEnvio,
      comisiones: comisiones ?? this.comisiones,
      total: total ?? this.total,
      notas: notas ?? this.notas,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaConfirmacion: fechaConfirmacion ?? this.fechaConfirmacion,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
      direccionEntrega: direccionEntrega ?? this.direccionEntrega,
      latitudEntrega: latitudEntrega ?? this.latitudEntrega,
      longitudEntrega: longitudEntrega ?? this.longitudEntrega,
      tiendas: tiendas ?? this.tiendas,
    );
  }
}
