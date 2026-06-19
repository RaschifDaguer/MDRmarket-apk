import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../models/detalle_pedido_model.dart';
import '../models/pago_model.dart';
import '../models/pedido_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../services/location_service.dart';
import '../services/shipping_cost_service.dart';
import '../widgets/qr_code_card.dart';
import 'tracking_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String _metodoPago = 'Efectivo';
  final _direccionController = TextEditingController();
  final LocationService _locationService = LocationService();
  final ShippingCostService _shippingCostService = ShippingCostService();
  bool _isProcessing = false;
  bool _pedidoCreado = false;
  String _estadoPedido = 'Pendiente';
  String? _qrReferencia;
  double? _destLatitud;
  double? _destLongitud;
  double? _shippingCost;
  String? _deliveryDistanceText;
  String? _deliveryDurationText;
  String? _deliveryCategory;
  String? _shippingMessage;
  LatLng? _merchantLocation;
  LatLng? _selectedLocation;
  Set<Marker> _mapMarkers = {};
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AppAuthProvider>();
    _direccionController.text = auth.currentUserData?['direccion'] ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cart = context.read<CartProvider>();
      if (cart.items.isNotEmpty) {
        final String comercianteId = cart.items.first.producto.comercianteId;
        _loadMerchantLocation(comercianteId);
        _useCurrentLocation(comercianteId);
      }
    });
  }

  @override
  void dispose() {
    _direccionController.dispose();
    super.dispose();
  }

  Future<void> _procesarPedido() async {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El carrito está vacío. Agrega productos antes de pagar.')),
      );
      return;
    }

    if (_direccionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa una dirección de entrega válida.')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _estadoPedido = 'Generando pedido...';
      _pedidoCreado = false;
    });

    final auth = context.read<AppAuthProvider>();
    final orderProvider = context.read<OrderProvider>();
    final clienteId = auth.userId;
    if (clienteId == null) {
      setState(() {
        _isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuario no autenticado. Inicia sesión de nuevo.')),
      );
      return;
    }

    final String comercianteId = cart.items.first.producto.comercianteId;
    final double subtotal = cart.subtotal;
    double costoEnvio = 5.0;
    if (_destLatitud != null && _destLongitud != null) {
      final shippingResult = await _shippingCostService.calcularCostoEnvio(
        comercianteId: comercianteId,
        destinoLatitud: _destLatitud!,
        destinoLongitud: _destLongitud!,
      );
      costoEnvio = shippingResult.cost;
      _shippingCost = shippingResult.cost;
      _deliveryDistanceText = shippingResult.distanceText;
      _deliveryDurationText = shippingResult.durationText;
      _deliveryCategory = shippingResult.distanceCategory;
      _shippingMessage = shippingResult.message;
    }
    final double comisiones = 0.0;
    final double total = subtotal + costoEnvio + comisiones;
    final String referencia = _metodoPago == 'QR'
        ? 'MDRQR-${DateTime.now().millisecondsSinceEpoch}'
        : 'EFECTIVO-${DateTime.now().millisecondsSinceEpoch}';

    final pedido = Pedido(
      id: '',
      clienteId: clienteId,
      comercianteId: comercianteId,
      estado: EstadoPedido.pendiente,
      subtotal: subtotal,
      costoEnvio: costoEnvio,
      comisiones: comisiones,
      total: total,
      notas: _metodoPago == 'QR' ? 'Pago QR' : 'Pago en efectivo',
      direccionEntrega: _direccionController.text.trim(),
      latitudEntrega: _destLatitud,
      longitudEntrega: _destLongitud,
      fechaCreacion: DateTime.now(),
    );

    final detalles = cart.items
        .map(
          (item) => DetallePedido(
            id: item.id,
            pedidoId: '',
            productoId: item.producto.id.toString(),
            productoNombre: item.producto.nombre,
            precioUnitario: item.producto.precio,
            cantidad: item.cantidad,
            subtotal: item.subtotal,
          ),
        )
        .toList();

    final pago = Pago(
      id: '',
      pedidoId: '',
      monto: total,
      tipoPago: _metodoPago == 'QR' ? TipoPago.qr : TipoPago.efectivo,
      estado: EstadoPago.pendiente,
      fecha: DateTime.now(),
      referenciaPago: referencia,
      detalles: _metodoPago,
    );

    final pedidoId = await orderProvider.crearPedidoCompleto(pedido, detalles, pago);

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _pedidoCreado = pedidoId != null && pedidoId.isNotEmpty;
      _qrReferencia = pedidoId != null && _metodoPago == 'QR' ? referencia : null;
      _estadoPedido = _pedidoCreado ? 'Pedido creado con éxito' : 'Error al crear el pedido';
    });

    if (_pedidoCreado) {
      cart.clearCart();
      if (_metodoPago == 'Efectivo') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pedido creado correctamente. El pago se realizará en efectivo al recibirlo.')),
        );
        // Navegar al tracking inmediatamente para la demo
        final clienteLoc = (_destLatitud != null && _destLongitud != null)
            ? LatLng(_destLatitud!, _destLongitud!)
            : null;
        await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => TrackingPage(
            pedidoId: pedidoId ?? 'pedido_desconocido',
            comercioUbicacion: _merchantLocation,
            clienteUbicacion: clienteLoc,
            rol: 'Cliente',
            estadoPedido: 'En Camino',
          ),
        ));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo crear el pedido. Intenta nuevamente.')),
      );
    }
  }

  Future<void> _useCurrentLocation(String comercianteId) async {
    setState(() {
      _isProcessing = true;
    });

    final position = await _locationService.getCurrentLocation();
    if (position == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación actual. Verifica permisos de ubicación.')),
        );
      }
      setState(() {
        _isProcessing = false;
      });
      return;
    }

    _setSelectedLocation(LatLng(position.latitude, position.longitude), updateAddress: true);
    setState(() {
      _isProcessing = false;
    });

    await _calculateShippingCost(comercianteId);
  }

  Future<void> _calculateShippingCost(String comercianteId) async {
    if (_destLatitud == null || _destLongitud == null) return;

    setState(() {
      _isProcessing = true;
      _shippingMessage = null;
    });

    final result = await _shippingCostService.calcularCostoEnvio(
      comercianteId: comercianteId,
      destinoLatitud: _destLatitud!,
      destinoLongitud: _destLongitud!,
    );

    setState(() {
      _shippingCost = result.cost;
      _deliveryDistanceText = result.distanceText;
      _deliveryDurationText = result.durationText;
      _deliveryCategory = result.distanceCategory;
      _shippingMessage = result.message;
      _isProcessing = false;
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

  Future<void> _geocodificarDireccion(LatLng position) async {
    try {
      final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks[0];
        final partes = [p.street, p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .join(', ');
        setState(() {
          _direccionController.text = partes.isNotEmpty
              ? partes
              : '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
        });
      }
    } catch (_) {
      // fallback: keep raw coordinates
    }
  }

  void _setSelectedLocation(LatLng position, {bool updateAddress = false}) {
    _selectedLocation = position;
    _destLatitud = position.latitude;
    _destLongitud = position.longitude;

    if (updateAddress) {
      _direccionController.text = '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      _geocodificarDireccion(position);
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

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final String comercianteId = cart.items.isNotEmpty ? cart.items.first.producto.comercianteId : '';
    final shippingCostValue = _shippingCost ?? 0.0;
    final totalCompra = cart.subtotal + shippingCostValue;
    final shippingDisplay = _shippingCost != null
        ? 'Bs. ${_shippingCost!.toStringAsFixed(2)}'
        : 'Pendiente de cálculo';
    final totalDisplay = _shippingCost != null
        ? 'Bs. ${totalCompra.toStringAsFixed(2)}'
        : 'Pendiente de cálculo';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout y Pago'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: SafeArea(
        child: _isProcessing
            ? const Center(child: CircularProgressIndicator())
            : _pedidoCreado
                ? Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Pedido registrado', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 16),
                        Text('Estado: $_estadoPedido'),
                        const SizedBox(height: 16),
                        if (_metodoPago == 'QR' && _qrReferencia != null)
                          QrCodeCard(
                            qrData: _qrReferencia!,
                            label: 'Escanea para pagar con QR',
                          ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          ),
                          child: const Text('Volver al inicio'),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Resumen de pago', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 14),
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total productos', style: TextStyle(color: Colors.grey[700])),
                                const SizedBox(height: 4),
                                Text('Bs. ${cart.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 12),
                                Text('Costo de envío', style: TextStyle(color: Colors.grey[700])),
                                const SizedBox(height: 4),
                                Text(shippingDisplay, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                if (_deliveryDistanceText != null || _deliveryDurationText != null || _deliveryCategory != null) ...[
                                  const SizedBox(height: 12),
                                  const Divider(),
                                  const SizedBox(height: 12),
                                  if (_deliveryDistanceText != null)
                                    Text('Distancia estimada: $_deliveryDistanceText', style: TextStyle(color: Colors.grey[700])),
                                  if (_deliveryDurationText != null)
                                    Text('Tiempo estimado: $_deliveryDurationText', style: TextStyle(color: Colors.grey[700])),
                                  if (_deliveryCategory != null)
                                    Text('Tipo de viaje: $_deliveryCategory', style: TextStyle(color: Colors.grey[700])),
                                ],
                                if (_shippingMessage != null) ...[
                                  const SizedBox(height: 12),
                                  Text(_shippingMessage!, style: TextStyle(color: Colors.grey[700])),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _useCurrentLocation(comercianteId),
                              icon: const Icon(Icons.my_location),
                              label: const Text('Usar ubicación actual'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _direccionController,
                          decoration: InputDecoration(
                            labelText: 'Dirección de entrega',
                            hintText: 'Av. Ejemplo 123, Ciudad',
                            prefixIcon: const Icon(Icons.location_on),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
                            ),
                          ),
                          keyboardType: TextInputType.streetAddress,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Icon(Icons.place, color: Colors.red[700], size: 20),
                            const SizedBox(width: 8),
                            const Text('Confirmar ubicación de entrega', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 260,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: GoogleMap(
                              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                                Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
                              },
                              initialCameraPosition: CameraPosition(
                                target: _selectedLocation ?? _merchantLocation ?? const LatLng(-16.4897, -68.1193),
                                zoom: 14,
                              ),
                              markers: _mapMarkers,
                              onMapCreated: (controller) {
                                _mapController = controller;
                              },
                              onTap: (position) {
                                if (comercianteId.isNotEmpty) {
                                  _onMapTap(position, comercianteId);
                                }
                              },
                              myLocationEnabled: true,
                              myLocationButtonEnabled: false,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_shippingMessage != null)
                          Text(_shippingMessage!, style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 24),
                        const Text('Seleccione método de pago', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey[300]!)),
                          elevation: 0,
                          child: Column(
                            children: [
                              RadioListTile<String>(
                                title: const Text('Efectivo', style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: const Text('Paga al recibir tu pedido'),
                                value: 'Efectivo',
                                groupValue: _metodoPago,
                                activeColor: Colors.deepPurple,
                                onChanged: (value) => setState(() => _metodoPago = value ?? 'Efectivo'),
                              ),
                              Divider(height: 1, color: Colors.grey[300]),
                              RadioListTile<String>(
                                title: const Text('Pago QR', style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: const Text('Genera un código QR inmediato'),
                                value: 'QR',
                                groupValue: _metodoPago,
                                activeColor: Colors.deepPurple,
                                onChanged: (value) => setState(() => _metodoPago = value ?? 'QR'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.deepPurple.shade100),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Total estimado', style: TextStyle(color: Colors.deepPurple.shade800, fontSize: 13)),
                                  const SizedBox(height: 4),
                                  Text(totalDisplay, style: TextStyle(color: Colors.deepPurple.shade900, fontSize: 24, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () async {
                                  if (_isProcessing) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Row(
                                        children: [
                                          SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                          ),
                                          SizedBox(width: 16),
                                          Expanded(child: Text('Procesando pedido de forma segura...')),
                                        ],
                                      ),
                                      duration: Duration(seconds: 1),
                                      backgroundColor: Colors.deepPurple,
                                    ),
                                  );
                                  await _procesarPedido();
                                },
                                child: const Text('Confirmar Pedido', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
      ),
    );
  }
}
