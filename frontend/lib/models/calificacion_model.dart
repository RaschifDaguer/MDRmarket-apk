import '../utils/model_utils.dart';

class Calificacion {
  final String id;
  final String pedidoId;
  final String clienteId;
  final String productoId;
  final String repartidorId;
  final double calificacion;
  final String comentario;
  final DateTime? fecha;

  Calificacion({
    required this.id,
    required this.pedidoId,
    required this.clienteId,
    required this.productoId,
    required this.repartidorId,
    required this.calificacion,
    required this.comentario,
    this.fecha,
  });

  factory Calificacion.fromMap(Map<String, dynamic> map, String id) {
    return Calificacion(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      clienteId: map['clienteId']?.toString() ?? '',
      productoId: map['productoId']?.toString() ?? '',
      repartidorId: map['repartidorId']?.toString() ?? '',
      calificacion: map['calificacion'] is num ? (map['calificacion'] as num).toDouble() : double.tryParse(map['calificacion']?.toString() ?? '') ?? 0.0,
      comentario: map['comentario']?.toString() ?? '',
      fecha: parseDate(map['fecha'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'clienteId': clienteId,
      'productoId': productoId,
      'repartidorId': repartidorId,
      'calificacion': calificacion,
      'comentario': comentario,
      'fecha': dateToString(fecha),
    };
  }

  Calificacion copyWith({
    String? id,
    String? pedidoId,
    String? clienteId,
    String? productoId,
    String? repartidorId,
    double? calificacion,
    String? comentario,
    DateTime? fecha,
  }) {
    return Calificacion(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      clienteId: clienteId ?? this.clienteId,
      productoId: productoId ?? this.productoId,
      repartidorId: repartidorId ?? this.repartidorId,
      calificacion: calificacion ?? this.calificacion,
      comentario: comentario ?? this.comentario,
      fecha: fecha ?? this.fecha,
    );
  }
}
