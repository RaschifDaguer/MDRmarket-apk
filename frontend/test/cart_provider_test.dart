import 'package:flutter_test/flutter_test.dart';
import 'package:mdrmarket/models/producto_model.dart';
import 'package:mdrmarket/providers/cart_provider.dart';

void main() {
  Producto product({
    required String id,
    required String merchantId,
    int stock = 10,
  }) {
    return Producto(
      id: id,
      comercianteId: merchantId,
      categoriaId: 'general',
      nombre: 'Producto $id',
      precio: 10,
      stock: stock,
    );
  }

  test('adds products from the same merchant and rejects mixed merchants', () {
    final cart = CartProvider();

    expect(cart.addToCart(product(id: '1', merchantId: 'merchant-a')), isTrue);
    expect(cart.addToCart(product(id: '2', merchantId: 'merchant-a')), isTrue);
    expect(cart.addToCart(product(id: '3', merchantId: 'merchant-b')), isFalse);

    expect(cart.itemCount, 2);
    expect(cart.subtotal, 20);
  });

  test('does not exceed available stock', () {
    final cart = CartProvider();
    final item = product(id: '1', merchantId: 'merchant-a', stock: 1);

    expect(cart.addToCart(item), isTrue);
    expect(cart.addToCart(item), isFalse);

    expect(cart.getQuantity(item.id), 1);
  });
}
