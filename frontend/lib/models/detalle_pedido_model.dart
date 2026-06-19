class DetallePedido {
  final String id;
  final String pedidoId;
  final String productoId;
  final String productoNombre;
  final double precioUnitario;
  final int cantidad;
  final double subtotal;

  DetallePedido({
    required this.id,
    required this.pedidoId,
    required this.productoId,
    required this.productoNombre,
    required this.precioUnitario,
    required this.cantidad,
    required this.subtotal,
  });

  factory DetallePedido.fromMap(Map<String, dynamic> map, String id) {
    return DetallePedido(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? map['pedido_id']?.toString() ?? '',
      productoId: map['productoId']?.toString() ?? map['producto_id']?.toString() ?? '',
      productoNombre: map['productoNombre']?.toString() ?? map['producto_nombre']?.toString() ?? '',
      precioUnitario: map['precioUnitario'] is num
          ? (map['precioUnitario'] as num).toDouble()
          : map['precio_unitario'] is num
              ? (map['precio_unitario'] as num).toDouble()
              : double.tryParse(map['precioUnitario']?.toString() ?? map['precio_unitario']?.toString() ?? '') ?? 0.0,
      cantidad: map['cantidad'] as int? ?? int.tryParse(map['cantidad']?.toString() ?? '') ?? 1,
      subtotal: map['subtotal'] is num
          ? (map['subtotal'] as num).toDouble()
          : double.tryParse(map['subtotal']?.toString() ?? '') ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedido_id': pedidoId,
      'id_producto': int.tryParse(productoId.toString()) ?? 0,
      'producto_nombre': productoNombre,
      'precio': precioUnitario,
      'cantidad': cantidad,
      'subtotal': subtotal,
    };
  }

  DetallePedido copyWith({
    String? id,
    String? pedidoId,
    String? productoId,
    String? productoNombre,
    double? precioUnitario,
    int? cantidad,
    double? subtotal,
  }) {
    return DetallePedido(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      productoId: productoId ?? this.productoId,
      productoNombre: productoNombre ?? this.productoNombre,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      cantidad: cantidad ?? this.cantidad,
      subtotal: subtotal ?? this.subtotal,
    );
  }
}
