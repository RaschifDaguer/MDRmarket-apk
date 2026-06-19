import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/pedido_model.dart';
import '../../models/detalle_pedido_model.dart';
import '../../models/pago_model.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../services/order_service.dart';
import '../../services/shipping_cost_service.dart';
import '../../widgets/network_image_with_fallback.dart';

class CartPage extends StatefulWidget {
  final VoidCallback? onCheckout;

  const CartPage({super.key, this.onCheckout});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late TextEditingController _addressController;
  final _formKey = GlobalKey<FormState>();
  final LocationService _locationService = LocationService();
  final ShippingCostService _shippingCostService = ShippingCostService();
  static const LatLng _defaultSantaCruzCenter = LatLng(-17.7833, -63.1821);
  Position? _currentPosition;
  LatLng? _selectedLocation = _defaultSantaCruzCenter;
  LatLng? _merchantLocation;
  Set<Marker> _mapMarkers = {};
  GoogleMapController? _mapController;
  bool _isFetchingLocation = false;
  String? _locationStatusMessage;
  double? _shippingCost;
  double? _deliveryDistanceKm;
  String? _deliveryCategory;
  String? _filtroTienda;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cart = context.read<CartProvider>();
      if (cart.items.isNotEmpty) {
        final String comercianteId = cart.items.first.producto.comercianteId;
        _loadMerchantLocation(comercianteId);
      }
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mi Carrito',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Consumer<CartProvider>(
        builder: (context, cartProvider, _) {
          if (cartProvider.itemCount == 0) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_basket_outlined,
                    size: 100,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Tu carrito está vacío',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      // Volver a la pestaña de inicio o productos
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Explorar Tienda'),
                  ),
                ],
              ),
            );
          }

          final comercianteIds = cartProvider.comercianteIds;
          final filteredItems = _filtroTienda == null
              ? cartProvider.items
              : cartProvider.itemsPorComerciante(_filtroTienda!);

          return Column(
            children: [
              // ── Filtro de tiendas deslizable ──
              if (comercianteIds.length > 1)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    children: [
                      _tiendaChip('Todas', null),
                      ...comercianteIds.map((id) => _tiendaChip(
                          'Tienda #${id.length > 4 ? id.substring(0, 4) : id}', id)),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha:0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: item.producto.fotoPrincipal != null
                                  ? NetworkImageWithFallback(
                                      imageUrl: item.producto.fotoPrincipal,
                                      width: 70,
                                      height: 70,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 70,
                                      height: 70,
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.image),
                                    ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.producto.nombre,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  if (item.producto.enOferta && item.producto.precioOferta != null) ...[
                                    Row(children: [
                                      Text(
                                        'Bs. ${item.producto.precioOferta!.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Colors.deepPurple,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Bs. ${item.producto.precio.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500],
                                          decoration: TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ]),
                                  ] else
                                    Text(
                                      'Bs. ${item.producto.precio.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.deepPurple,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: Colors.deepPurple,
                                  ),
                                  onPressed: () {
                                    if (item.cantidad > 1) {
                                      cartProvider.updateQuantity(
                                        item.producto.id,
                                        item.cantidad - 1,
                                      );
                                    } else {
                                      cartProvider.removeFromCart(
                                        item.producto.id,
                                      );
                                    }
                                  },
                                ),
                                Text(
                                  '${item.cantidad}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: Colors.deepPurple,
                                  ),
                                  onPressed: () => cartProvider.updateQuantity(
                                    item.producto.id,
                                    item.cantidad + 1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              _buildBottomSummary(cartProvider),
            ],
          );
        },
      ),
    );
  }

  Widget _tiendaChip(String label, String? id) {
    final selected = _filtroTienda == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => setState(() => _filtroTienda = id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? Colors.deepPurple : Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(label, style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey[700],
          )),
        ),
      ),
    );
  }

  Widget _buildBottomSummary(CartProvider cart) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _summaryRow('Subtotal', 'Bs. ${cart.subtotal.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _summaryRow(
            'Envío',
            cart.costoEnvio > 0
                ? 'Bs. ${cart.costoEnvio.toStringAsFixed(2)}'
                : 'Pendiente de cálculo',
          ),
          if (_deliveryCategory != null)
            _summaryRow('Viaje', _deliveryCategory!),
          if (_currentPosition != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ubicación actual cargada.',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
          const Divider(height: 24),
          _summaryRow(
            'Total',
            cart.costoEnvio > 0
                ? 'Bs. ${cart.totalDefinitivo.toStringAsFixed(2)}'
                : 'Pendiente de envío',
            isTotal: true,
          ),
          if (cart.costoEnvio == 0) ...[
            const SizedBox(height: 12),
            const Text(
              'Calculando costo de envío automáticamente según la distancia.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: widget.onCheckout != null
                  ? widget.onCheckout
                  : () => _showCheckoutDialog(context, cart),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Text(
                'Ir a Pagar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 22 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: isTotal ? Colors.deepPurple : Colors.black,
          ),
        ),
      ],
    );
  }

  void _showCheckoutDialog(BuildContext context, CartProvider cartProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Finalizar Pedido'),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('¿Dónde entregamos tu pedido?'),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: 'Dirección Completa',
                    prefixIcon: const Icon(Icons.location_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (val) =>
                      val!.isEmpty ? 'La dirección es requerida' : null,
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _isFetchingLocation
                      ? null
                      : () => _useCurrentLocation(cartProvider.items.first.producto.comercianteId),
                  icon: _isFetchingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(_currentPosition == null ? 'Usar ubicación actual' : 'Actualizar ubicación'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    minimumSize: const Size.fromHeight(45),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 250,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: _selectedLocation ??
                            (_currentPosition != null
                                ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                                : _merchantLocation ?? _defaultSantaCruzCenter),
                        zoom: 14,
                      ),
                      markers: _mapMarkers,
                      myLocationEnabled: true,
                      myLocationButtonEnabled: false,
                      onTap: (position) => _onMapTap(position, cartProvider.items.first.producto.comercianteId),
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (_selectedLocation != null) {
                          _mapController?.moveCamera(CameraUpdate.newLatLng(_selectedLocation!));
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Toca en el mapa para seleccionar la dirección de entrega.',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                if (_locationStatusMessage != null)
                  Text(
                    _locationStatusMessage!,
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                if (_currentPosition != null)
                  ...[
                    const SizedBox(height: 8),
                    Text(
                      'Ubicación actual: ${_currentPosition!.latitude.toStringAsFixed(5)}, ${_currentPosition!.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                  ],
                if (_deliveryDistanceKm != null)
                  Text(
                    'Distancia estimada: ${_deliveryDistanceKm!.toStringAsFixed(2)} km',
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                if (_deliveryCategory != null)
                  Text(
                    'Tipo de viaje: $_deliveryCategory',
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => _realizarPedido(cartProvider),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
            child: const Text(
              'Realizar Pedido',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _calculateShippingCost(String comercianteId) async {
    final LatLng? destination = _selectedLocation ??
        (_currentPosition != null
            ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
            : null);

    if (destination == null) {
      return;
    }

    try {
      final shippingResult = await _shippingCostService.calcularCostoEnvio(
        comercianteId: comercianteId,
        destinoLatitud: destination.latitude,
        destinoLongitud: destination.longitude,
      );
      if (!mounted) return;
      context.read<CartProvider>().setCostoEnvio(shippingResult.cost);
      setState(() {
        _shippingCost = shippingResult.cost;
        _deliveryDistanceKm = shippingResult.distanceKm;
        _deliveryCategory = shippingResult.distanceCategory;
        _locationStatusMessage = 'Costo de envío calculado para la ubicación seleccionada.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Costo de envío calculado: Bs. ${shippingResult.cost.toStringAsFixed(2)}.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error calculando el envío: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _useCurrentLocation(String comercianteId) async {
    setState(() {
      _isFetchingLocation = true;
      _locationStatusMessage = 'Obteniendo ubicación...';
    });

    final currentPosition = await _locationService.getCurrentLocation();
    if (currentPosition == null) {
      if (mounted) {
        setState(() {
          _isFetchingLocation = false;
          _locationStatusMessage = 'No se pudo obtener la ubicación. Verifica permisos.';
        });
      }
      return;
    }

    _currentPosition = currentPosition;
    _setSelectedLocation(
      LatLng(currentPosition.latitude, currentPosition.longitude),
      updateAddress: true,
    );

    await _calculateShippingCost(comercianteId);

    if (!mounted) return;
    setState(() {
      _isFetchingLocation = false;
      _locationStatusMessage = 'Ubicación actual cargada y envío actualizado.';
    });
  }

  Future<void> _loadMerchantLocation(String comercianteId) async {
    final merchantUbicacion = await _locationService.obtenerUbicacionUsuario(comercianteId);
    if (merchantUbicacion == null) return;

    final location = LatLng(merchantUbicacion.latitud, merchantUbicacion.longitud);
    setState(() {
      _merchantLocation = location;
      _mapMarkers.removeWhere((marker) => marker.markerId == const MarkerId('merchant'));
      _mapMarkers.add(
        Marker(
          markerId: const MarkerId('merchant'),
          position: location,
          infoWindow: const InfoWindow(title: 'Tienda / Local'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    });
  }

  void _setSelectedLocation(LatLng position, {bool updateAddress = false}) {
    _selectedLocation = position;
    if (updateAddress) {
      _addressController.text = '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    }

    setState(() {
      _mapMarkers.removeWhere((marker) => marker.markerId == const MarkerId('destination'));
      _mapMarkers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: position,
          draggable: true,
          infoWindow: const InfoWindow(title: 'Dirección de entrega'),
          onDragEnd: (newPosition) {
            _setSelectedLocation(newPosition, updateAddress: true);
          },
        ),
      );
    });

    _mapController?.animateCamera(CameraUpdate.newLatLng(position));
  }

  void _onMapTap(LatLng position, String comercianteId) {
    _setSelectedLocation(position, updateAddress: true);
    _calculateShippingCost(comercianteId);
  }

  Future<void> _realizarPedido(CartProvider cartProvider) async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AppAuthProvider>();
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final apiService = ApiService();
    final orderSvc = OrderService();

    double? deliveryLat;
    double? deliveryLng;
    if (_selectedLocation != null) {
      deliveryLat = _selectedLocation!.latitude;
      deliveryLng = _selectedLocation!.longitude;
    } else if (_currentPosition != null) {
      deliveryLat = _currentPosition!.latitude;
      deliveryLng = _currentPosition!.longitude;
    } else {
      final currentPosition = await _locationService.getCurrentLocation();
      if (currentPosition != null) {
        deliveryLat = currentPosition.latitude;
        deliveryLng = currentPosition.longitude;
      }
    }

    if (auth.userId == null) return;
    if (cartProvider.items.isEmpty) return;

    final merchantIds = cartProvider.items
        .map((item) => item.producto.comercianteId)
        .toSet();
    if (merchantIds.length != 1) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text(
            'El pedido solo puede contener productos de un comercio.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final hasInvalidStock = cartProvider.items.any(
      (item) => item.cantidad > item.producto.stock,
    );
    if (hasInvalidStock) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Hay productos sin stock suficiente.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => const Center(child: CircularProgressIndicator()),
      );

      final subtotal = cartProvider.subtotal;
      double envio = cartProvider.costoEnvio > 0 ? cartProvider.costoEnvio : 5.0;
      if (envio <= 0 && deliveryLat != null && deliveryLng != null) {
        final shippingResult = await _shippingCostService.calcularCostoEnvio(
          comercianteId: cartProvider.items.first.producto.comercianteId,
          destinoLatitud: deliveryLat,
          destinoLongitud: deliveryLng,
        );
        envio = shippingResult.cost;
        cartProvider.setCostoEnvio(envio);
        _deliveryDistanceKm = shippingResult.distanceKm;
        _deliveryCategory = shippingResult.distanceCategory;
      }
      final comisiones = orderSvc.calcularComisiones(
        subtotal: subtotal,
        costoEnvio: envio,
      );

      final pedido = Pedido(
        id: '',
        clienteId: auth.userId!,
        comercianteId: cartProvider.items.first.producto.comercianteId,
        estado: EstadoPedido.pendiente,
        subtotal: subtotal,
        costoEnvio: envio,
        comisiones: comisiones['totalComisiones']!,
        total: subtotal + envio,
        direccionEntrega: _addressController.text,
        latitudEntrega: deliveryLat,
        longitudEntrega: deliveryLng,
        fechaCreacion: DateTime.now(),
      );

      final detalles = cartProvider.items
          .map(
            (it) => DetallePedido(
              id: '',
              pedidoId: '',
              productoId: it.producto.id.toString(),
              productoNombre: it.producto.nombre,
              precioUnitario: it.precioEfectivo,
              cantidad: it.cantidad,
              subtotal: it.subtotal,
            ),
          )
          .toList();

      final pago = Pago(
        id: '',
        pedidoId: '',
        monto: pedido.total,
        tipoPago: TipoPago.efectivo,
        estado: EstadoPago.pendiente,
      );

      final pedidoId = await apiService.crearPedidoCompleto(
        pedido,
        detalles,
        pago,
      );

      if (!mounted) return;
      navigator.pop(); // Close loading
      navigator.pop(); // Close dialog
      cartProvider.clearCart();
      _addressController.clear();

      final shippingInfo = _deliveryDistanceKm != null
          ? 'Distancia aproximada: ${_deliveryDistanceKm!.toStringAsFixed(2)} km · Envío: Bs. ${_shippingCost?.toStringAsFixed(2) ?? 'N/A'}'
          : 'Costo de envío base aplicado.';

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('¡Pedido #$pedidoId realizado con éxito! $shippingInfo'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      navigator.pop();
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
