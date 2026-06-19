import '../utils/model_utils.dart';
import 'pedido_model.dart';

class HistorialEstado {
  final String id;
  final String pedidoId;
  final EstadoPedido estadoAnterior;
  final EstadoPedido estadoNuevo;
  final String usuarioId;
  final String usuarioRol;
  final DateTime? fecha;
  final String? razon;
  final String? detalles;

  HistorialEstado({
    required this.id,
    required this.pedidoId,
    required this.estadoAnterior,
    required this.estadoNuevo,
    required this.usuarioId,
    required this.usuarioRol,
    this.fecha,
    this.razon,
    this.detalles,
  });

  factory HistorialEstado.fromMap(Map<String, dynamic> map, String id) {
    return HistorialEstado(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      estadoAnterior: EstadoPedidoExtension.fromString(map['estadoAnterior']?.toString() ?? 'pendiente'),
      estadoNuevo: EstadoPedidoExtension.fromString(map['estadoNuevo']?.toString() ?? 'pendiente'),
      usuarioId: map['usuarioId']?.toString() ?? '',
      usuarioRol: map['usuarioRol']?.toString() ?? '',
      fecha: parseDate(map['fecha'] ?? map['createdAt']),
      razon: map['razon']?.toString(),
      detalles: map['detalles']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'estadoAnterior': estadoAnterior.value,
      'estadoNuevo': estadoNuevo.value,
      'usuarioId': usuarioId,
      'usuarioRol': usuarioRol,
      'fecha': dateToString(fecha),
      'razon': razon,
      'detalles': detalles,
    };
  }

  HistorialEstado copyWith({
    String? id,
    String? pedidoId,
    EstadoPedido? estadoAnterior,
    EstadoPedido? estadoNuevo,
    String? usuarioId,
    String? usuarioRol,
    DateTime? fecha,
    String? razon,
    String? detalles,
  }) {
    return HistorialEstado(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      estadoAnterior: estadoAnterior ?? this.estadoAnterior,
      estadoNuevo: estadoNuevo ?? this.estadoNuevo,
      usuarioId: usuarioId ?? this.usuarioId,
      usuarioRol: usuarioRol ?? this.usuarioRol,
      fecha: fecha ?? this.fecha,
      razon: razon ?? this.razon,
      detalles: detalles ?? this.detalles,
    );
  }
}
