import 'package:flutter/material.dart';
import '../models/carrito_item_model.dart';
import '../models/producto_model.dart';

class CartProvider with ChangeNotifier {
  final List<CarritoItem> _items = [];

  List<CarritoItem> get items => _items;
  int get itemCount => _items.length;
  int get totalArticulos => _items.fold(0, (sum, item) => sum + item.cantidad);
  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  double _costoEnvio = 0.0;
  double get costoEnvio => _items.isEmpty ? 0.0 : _costoEnvio;
  double get totalDefinitivo => subtotal + costoEnvio;

  void setCostoEnvio(double cost) {
    _costoEnvio = cost;
    notifyListeners();
  }

  /// IDs únicos de comerciantes en el carrito
  List<String> get comercianteIds =>
      _items.map((i) => i.producto.comercianteId).toSet().toList();

  /// Filtra items por comerciante
  List<CarritoItem> itemsPorComerciante(String comercianteId) =>
      _items.where((i) => i.producto.comercianteId == comercianteId).toList();

  /// Subtotal por comerciante
  double subtotalPorComerciante(String comercianteId) =>
      itemsPorComerciante(comercianteId).fold(0.0, (s, i) => s + i.subtotal);

  /// Categoría actual del carrito (la del primer producto)
  String? get categoriaActual =>
      _items.isNotEmpty ? _items.first.producto.categoriaId : null;

  /// Nombre de la categoría para mensajes
  String get categoriaLabel => categoriaActual ?? 'sin categoría';

  /// Agrega producto al carrito.
  /// Permite multi-tienda pero restringe a la misma categoría.
  /// Retorna: 'ok', 'categoria_diferente', 'sin_stock'
  String addToCart(Producto producto) {
    // Verificar categoría: solo se pueden mezclar productos de la misma categoría
    if (_items.isNotEmpty && categoriaActual != null &&
        producto.categoriaId != categoriaActual) {
      return 'categoria_diferente';
    }

    final existingIndex = _items.indexWhere((item) => item.producto.id == producto.id);

    if (existingIndex >= 0) {
      if (_items[existingIndex].cantidad >= producto.stock) return 'sin_stock';
      _items[existingIndex] = _items[existingIndex].copyWith(
        cantidad: _items[existingIndex].cantidad + 1,
      );
    } else {
      _items.add(CarritoItem(id: producto.id, producto: producto, cantidad: 1));
    }

    notifyListeners();
    return 'ok';
  }

  void removeFromCart(String productoId) {
    _items.removeWhere((item) => item.producto.id == productoId);
    notifyListeners();
  }

  void updateQuantity(String productoId, int cantidad) {
    final index = _items.indexWhere((item) => item.producto.id == productoId);
    if (index >= 0) {
      if (cantidad <= 0) {
        _items.removeAt(index);
      } else {
        final stock = _items[index].producto.stock;
        _items[index] = _items[index].copyWith(
          cantidad: cantidad > stock ? stock : cantidad,
        );
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    _costoEnvio = 0.0;
    notifyListeners();
  }

  bool isInCart(String productoId) => _items.any((item) => item.producto.id == productoId);

  int getQuantity(String productoId) {
    final item = _items.firstWhere(
      (item) => item.producto.id == productoId,
      orElse: () => CarritoItem(
        id: '', producto: Producto(id: '', comercianteId: '', categoriaId: '', nombre: '', precio: 0, stock: 0), cantidad: 0,
      ),
    );
    return item.cantidad;
  }
}
