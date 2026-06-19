import 'producto_model.dart';

class CarritoItem {
  final String id;
  final Producto producto;
  int cantidad;
  double get precioEfectivo =>
      (producto.enOferta && producto.precioOferta != null)
          ? producto.precioOferta!
          : producto.precio;
  double get subtotal => precioEfectivo * cantidad;

  CarritoItem({
    required this.id,
    required this.producto,
    required this.cantidad,
  });

  CarritoItem copyWith({
    String? id,
    Producto? producto,
    int? cantidad,
  }) {
    return CarritoItem(
      id: id ?? this.id,
      producto: producto ?? this.producto,
      cantidad: cantidad ?? this.cantidad,
    );
  }
}
