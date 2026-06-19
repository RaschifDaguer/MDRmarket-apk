import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/network_image_with_fallback.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/detalle_pedido_model.dart';
import '../../models/pago_model.dart';
import '../../models/pedido_model.dart';
import '../../models/negocio_model.dart';
import '../../widgets/mapa_seguimiento_widget.dart';
import '../../services/geocoding_service.dart';
import '../tracking_page.dart';
import '../../widgets/qr_code_card.dart';
import 'business_detail_page.dart';
import 'products_list_page.dart';
import 'cart_page.dart';
import 'orders_page.dart';
import 'profile_page.dart';
import '../merchant/merchant_products_page.dart';

class HomePageClient extends StatefulWidget {
  const HomePageClient({super.key});

  @override
  State<HomePageClient> createState() => _HomePageClientState();
}

class _HomePageClientState extends State<HomePageClient> {
  int _selectedIndex = 0;
  bool _mostrarCheckout = false;
  String _metodoPagoElegido = 'Efectivo';
  final _direccionController = TextEditingController();
  bool _isProcesandoPedido = false;
  bool _pedidoCreado = false;
  String? _qrReferencia;
  double? _selectedLatEntrega;
  double? _selectedLngEntrega;

  // Control de Roles en el Home
  String _rolVisualActual = 'Cliente';

  @override
  void initState() {
    super.initState();
    final auth = context.read<AppAuthProvider>();

    final rol = auth.currentUserData?['rol']?.toString().toLowerCase() ?? 'cliente';
    if (rol == 'comerciante') {
      _rolVisualActual = 'Comerciante';
    } else if (rol == 'repartidor') {
      _rolVisualActual = 'Repartidor';
    } else {
      _rolVisualActual = 'Cliente';
    }

    _direccionController.text = auth.currentUserData?['direccion'] ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().cargarHomeData();
      if (auth.userId != null) {
        context.read<OrderProvider>().cargarPedidosCliente(auth.userId!);
        if (rol == 'comerciante') {
          context.read<OrderProvider>().cargarPedidosComercio(auth.userId!);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppAuthProvider>(
      builder: (context, auth, _) {
        final String rol =
            auth.currentUserData?['rol']?.toString() ?? 'cliente';
        final isComerciante = (rol == 'comerciante');

        final Widget clienteBody = _buildClienteBody(context, isComerciante);

        Widget bodyActual;
        if (_rolVisualActual == 'Repartidor') {
          final List<Widget> repartidorViews = [
            _buildPanelRepartidor(),
            const ProductsListPage(),
            CartPage(
              onCheckout: () {
                setState(() => _mostrarCheckout = true);
              },
            ),
            const OrdersPage(),
            const ProfilePage(),
          ];

          bodyActual = Stack(
            children: [
              IndexedStack(index: _selectedIndex, children: repartidorViews),
              if (_mostrarCheckout)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: _buildCheckoutIntegrado(),
                  ),
                ),
            ],
          );
        } else if (_rolVisualActual == 'Comerciante') {
          // Para comerciante, crear un body similar al cliente con la navegación de pestañas
          final List<Widget> comercianteViews = [
            _buildPanelComerciante(), // Pestaña 0: Panel de control
            const ProductsListPage(), // Pestaña 1: Explorar
            CartPage(
              onCheckout: () {
                setState(() => _mostrarCheckout = true);
              },
            ), // Pestaña 2: Carrito
            const OrdersPage(), // Pestaña 3: Pedidos
            const ProfilePage(), // Pestaña 4: Perfil
            const MerchantProductsPage(), // Pestaña 5: Productos (para comerciante)
          ];

          bodyActual = Stack(
            children: [
              IndexedStack(index: _selectedIndex, children: comercianteViews),
              if (_mostrarCheckout)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: _buildCheckoutIntegrado(),
                  ),
                ),
            ],
          );
        } else {
          bodyActual = clienteBody;
        }

        final List<BottomNavigationBarItem> items =
            _rolVisualActual == 'Comerciante'
            ? [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_rounded),
                  label: 'Panel',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded),
                  label: 'Explorar',
                ),
                BottomNavigationBarItem(
                  icon: Consumer<CartProvider>(
                    builder: (context, cart, _) => Badge(
                      label: Text(cart.itemCount.toString()),
                      isLabelVisible: cart.itemCount > 0,
                      child: const Icon(Icons.shopping_cart_rounded),
                    ),
                  ),
                  label: 'Carrito',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long_rounded),
                  label: 'Pedidos',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_rounded),
                  label: 'Perfil',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.storefront, color: Colors.purple),
                  label: 'Productos',
                ),
              ]
            : _rolVisualActual == 'Repartidor'
            ? [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_rounded),
                  label: 'Panel',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded),
                  label: 'Explorar',
                ),
                BottomNavigationBarItem(
                  icon: Consumer<CartProvider>(
                    builder: (context, cart, _) => Badge(
                      label: Text(cart.itemCount.toString()),
                      isLabelVisible: cart.itemCount > 0,
                      child: const Icon(Icons.shopping_cart_rounded),
                    ),
                  ),
                  label: 'Carrito',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long_rounded),
                  label: 'Pedidos',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_rounded),
                  label: 'Perfil',
                ),
              ]
            : [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.home_rounded),
                  label: 'Inicio',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded),
                  label: 'Explorar',
                ),
                BottomNavigationBarItem(
                  icon: Consumer<CartProvider>(
                    builder: (context, cart, _) => Badge(
                      label: Text(cart.itemCount.toString()),
                      isLabelVisible: cart.itemCount > 0,
                      child: const Icon(Icons.shopping_cart_rounded),
                    ),
                  ),
                  label: 'Carrito',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long_rounded),
                  label: 'Pedidos',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_rounded),
                  label: 'Perfil',
                ),
                if (isComerciante)
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.storefront, color: Colors.purple),
                    label: 'Productos',
                  ),
              ];

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FE),
          appBar: AppBar(
            title: _rolVisualActual == 'Cliente'
                ? const Text('MDRMarket - Inicio')
                : Text('MDRMarket - $_rolVisualActual'),
            backgroundColor: _rolVisualActual == 'Cliente'
                ? Colors.white
                : Colors.deepPurple,
            elevation: _rolVisualActual == 'Cliente' ? 1 : 5,
            foregroundColor: _rolVisualActual == 'Cliente'
                ? Colors.deepPurple
                : Colors.white,
            actions: [
              NotificationBell(color: _rolVisualActual == 'Cliente' ? Colors.deepPurple : Colors.white),
            ],
          ),
          drawer: _buildDrawer(context),
          body: bodyActual,
          bottomNavigationBar:
              (_rolVisualActual == 'Cliente' ||
                  _rolVisualActual == 'Comerciante')
              ? Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha:0.1),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: BottomNavigationBar(
                    currentIndex: _selectedIndex,
                    type: BottomNavigationBarType.fixed,
                    selectedItemColor: _rolVisualActual == 'Comerciante'
                        ? Colors.purple
                        : Colors.deepPurple,
                    unselectedItemColor: Colors.grey,
                    showUnselectedLabels: true,
                    onTap: (index) => setState(() => _selectedIndex = index),
                    items: items,
                  ),
                )
              : null,
        );
      },
    );
  }

  Future<void> _procesarCheckoutIntegrado() async {
    final cart = context.read<CartProvider>();
    final auth = context.read<AppAuthProvider>();
    final orderProvider = context.read<OrderProvider>();

    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El carrito está vacío. Agrega productos antes de continuar.')),
      );
      return;
    }

    if (_direccionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa una dirección de entrega.')),
      );
      return;
    }

    // Requerir que el usuario seleccione una ubicación en el mapa
    if (_selectedLatEntrega == null || _selectedLngEntrega == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor selecciona la ubicación exacta en el mapa.')),
      );
      return;
    }

    setState(() {
      _isProcesandoPedido = true;
    });

    final clienteId = auth.userId;
    if (clienteId == null) {
      setState(() {
        _isProcesandoPedido = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inicia sesión nuevamente para completar el pedido.')),
      );
      return;
    }

    final String comercianteId = cart.items.first.producto.comercianteId;
    final double subtotal = cart.subtotal;
    const double costoEnvio = 5.0;
    const double comisiones = 0.0;
    final double total = subtotal + costoEnvio + comisiones;
    final String referencia =
        'MDRQR-${DateTime.now().millisecondsSinceEpoch}';

    final pedido = Pedido(
      id: '',
      clienteId: clienteId,
      comercianteId: comercianteId,
      estado: EstadoPedido.pendiente,
      subtotal: subtotal,
      costoEnvio: costoEnvio,
      comisiones: comisiones,
      total: total,
      notas: _metodoPagoElegido == 'QR' ? 'Pago QR' : 'Pago en efectivo',
      direccionEntrega: _direccionController.text.trim(),
      latitudEntrega: _selectedLatEntrega,
      longitudEntrega: _selectedLngEntrega,
      fechaCreacion: DateTime.now(),
    );

    final detalles = cart.items
        .map(
          (item) => DetallePedido(
            id: item.id,
            pedidoId: '',
            productoId: item.producto.id,
            productoNombre: item.producto.nombre,
            precioUnitario: item.precioEfectivo,
            cantidad: item.cantidad,
            subtotal: item.subtotal,
          ),
        )
        .toList();

    final pago = Pago(
      id: '',
      pedidoId: '',
      monto: total,
      tipoPago: _metodoPagoElegido == 'QR' ? TipoPago.qr : TipoPago.efectivo,
      estado: EstadoPago.pendiente,
      fecha: DateTime.now(),
      referenciaPago: _metodoPagoElegido == 'QR' ? referencia : null,
      detalles: _metodoPagoElegido,
    );

    final pedidoId = await orderProvider.crearPedidoCompleto(pedido, detalles, pago);

    if (!mounted) return;

    setState(() {
      _isProcesandoPedido = false;
      _pedidoCreado = pedidoId != null && pedidoId.isNotEmpty;
      _qrReferencia = _metodoPagoElegido == 'QR' ? referencia : null;
    });

    if (_pedidoCreado) {
      cart.clearCart();
      final notifP = context.read<NotificationProvider>();
      notifP.notificarPedidoCreado(pedidoId ?? '');
      notifP.notificarVenta(pedidoId ?? '');
      setState(() {
        _mostrarCheckout = false;
        _qrReferencia = null;
        _selectedIndex = 3;
      });
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TrackingPage(
          pedidoId: pedidoId ?? 'pedido_desconocido',
          clienteUbicacion: (_selectedLatEntrega != null && _selectedLngEntrega != null)
              ? LatLng(_selectedLatEntrega!, _selectedLngEntrega!)
              : null,
          rol: 'Cliente',
          estadoPedido: 'En Camino',
        ),
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pedido creado correctamente con ${_metodoPagoElegido == 'QR' ? 'pago QR' : 'efectivo'}.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al crear el pedido. Intenta nuevamente.')),
      );
    }
  }

  Widget _buildCheckoutIntegrado() {
    final cart = context.read<CartProvider>();
    final totalCompra = cart.subtotal + 5.0;
    final hasLocation = _selectedLatEntrega != null && _selectedLngEntrega != null;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Header ──
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shopping_bag_rounded, color: Colors.deepPurple, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Text('Finalizar Compra',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.grey),
              onPressed: () => setState(() => _mostrarCheckout = false),
            ),
          ]),
          const SizedBox(height: 14),

          // ── Dirección ──
          Text('Dirección de entrega',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[600])),
          const SizedBox(height: 6),
          TextFormField(
            controller: _direccionController,
            decoration: InputDecoration(
              hintText: 'Av. Ejemplo 123, Ciudad',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),

          // ── Mapa ──
          Text('Marca tu ubicación en el mapa',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: hasLocation ? Colors.green.shade200 : Colors.grey.shade300),
            ),
            clipBehavior: Clip.antiAlias,
            child: MapaSeguimientoWidget(
              rolContexto: 'Cliente',
              allowSelection: true,
              onLocationSelected: (latLng) async {
                final direccion = await GeocodingService.reverseGeocode(latLng);
                setState(() {
                  _selectedLatEntrega = latLng.latitude;
                  _selectedLngEntrega = latLng.longitude;
                  _direccionController.text = direccion ??
                      '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}';
                });
              },
            ),
          ),
          const SizedBox(height: 8),

          // ── Status de ubicación ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: hasLocation ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Icon(hasLocation ? Icons.check_circle_rounded : Icons.info_outline,
                  size: 16, color: hasLocation ? Colors.green[700] : Colors.orange[700]),
              const SizedBox(width: 8),
              Expanded(child: Text(
                hasLocation
                    ? 'Ubicación confirmada (${_selectedLatEntrega!.toStringAsFixed(4)}, ${_selectedLngEntrega!.toStringAsFixed(4)})'
                    : 'Toca el mapa para marcar dónde recibirás tu pedido',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                    color: hasLocation ? Colors.green[800] : Colors.orange[800]),
              )),
            ]),
          ),
          const SizedBox(height: 14),

          // ── Método de pago ──
          Text('Método de pago',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Row(children: [
            _payMethodChip('Efectivo', Icons.payments_rounded, _metodoPagoElegido == 'Efectivo',
                () => setState(() => _metodoPagoElegido = 'Efectivo')),
            const SizedBox(width: 8),
            _payMethodChip('Pago QR', Icons.qr_code_rounded, _metodoPagoElegido == 'QR',
                () => setState(() => _metodoPagoElegido = 'QR')),
          ]),

          if (_qrReferencia != null) ...[
            const SizedBox(height: 12),
            QrCodeCard(qrData: _qrReferencia!, label: 'Escanea para pagar'),
          ],
          const SizedBox(height: 14),

          // ── Total ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.deepPurple.shade50, Colors.deepPurple.shade100]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.receipt_long_rounded, color: Colors.deepPurple, size: 22),
              const SizedBox(width: 10),
              const Text('Total:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('Bs. ${totalCompra.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
            ]),
          ),
          if (_isProcesandoPedido) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(color: Colors.deepPurple),
          ],
          const SizedBox(height: 14),

          // ── Botón principal ──
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: hasLocation ? Colors.deepPurple : Colors.grey,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: hasLocation ? 4 : 0,
              ),
              onPressed: (_isProcesandoPedido || !hasLocation) ? null : _procesarCheckoutIntegrado,
              icon: const Icon(Icons.check_circle_rounded),
              label: Text(hasLocation ? 'Confirmar Pedido' : 'Selecciona ubicación primero',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _payMethodChip(String label, IconData icon, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.deepPurple.shade50 : const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? Colors.deepPurple : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? Colors.deepPurple : Colors.grey[600]),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                color: selected ? Colors.deepPurple : Colors.grey[700])),
          ]),
        ),
      ),
    );
  }

  Widget _buildLandingHeader(BuildContext context) {
    final auth = context.read<AppAuthProvider>();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¡Hola de nuevo!',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 6),
              const Text(
                '¿Qué quieres pedir hoy?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _selectedIndex = 4),
          child: CircleAvatar(
            radius: 26,
            backgroundColor: Colors.purple.shade100,
            child: ClipOval(
              child: NetworkImageWithFallback(
                imageUrl: auth.currentUserData?['fotoPerfil']?.toString(),
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorWidget: const Icon(Icons.person, color: Colors.purple, size: 28),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClienteBody(BuildContext context, bool isComerciante) {
    final List<Widget> views = [
      _buildClienteDashboard(context),
      const ProductsListPage(),
      CartPage(
        onCheckout: () {
          setState(() => _mostrarCheckout = true);
        },
      ),
      const OrdersPage(),
      const ProfilePage(),
    ];

    if (isComerciante) {
      views.add(const MerchantProductsPage());
    }

    return Stack(
      children: [
        IndexedStack(index: _selectedIndex, children: views),
        if (_mostrarCheckout)
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                child: _buildCheckoutIntegrado(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildClienteDashboard(BuildContext context) {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, _) {
        final negocios = productProvider.negociosFiltrados;
        final recomendados = productProvider.productosRecomendados;

        return SafeArea(
          child: RefreshIndicator(
            onRefresh: productProvider.cargarHomeData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLandingHeader(context),
                  const SizedBox(height: 24),
                  _buildSearchBar(),
                  const SizedBox(height: 24),
                  const Text(
                    'Explora por categoría',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildCategoriesList(),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Comercios cercanos', () => setState(() => _selectedIndex = 1)),
                  const SizedBox(height: 12),
                  if (productProvider.cargandoNegocios)
                    const Center(child: CircularProgressIndicator())
                  else if (negocios.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Text(
                        'No se han encontrado comercios cerca. Intenta actualizar la página.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    SizedBox(
                      height: 220,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: negocios.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 16),
                        itemBuilder: (context, index) {
                          final negocio = negocios[index];
                          return _buildBusinessCard(context, negocio);
                        },
                      ),
                    ),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Productos recomendados', () => setState(() => _selectedIndex = 1)),
                  const SizedBox(height: 12),
                  if (productProvider.cargandoRecomendados)
                    const Center(child: CircularProgressIndicator())
                  else if (recomendados.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Text(
                        'No hay productos recomendados disponibles en este momento.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    _buildPopularProducts(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBusinessCard(BuildContext context, NegocioModel negocio) {
    final rating = negocio.rating != null ? negocio.rating!.toStringAsFixed(1) : 'Nuevo';
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => BusinessDetailPage(negocio: negocio),
        ));
      },
      child: Container(
        width: 260,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha:0.05),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: negocio.bannerFoto != null
                    ? NetworkImageWithFallback(
                        imageUrl: negocio.bannerFoto,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: Colors.purple.shade50,
                        child: const Center(child: Icon(Icons.storefront, size: 40, color: Colors.deepPurple)),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    negocio.nombreNegocio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    negocio.descripcion ?? 'Comercio con productos frescos y rápidos.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.deepPurple, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              rating,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelRepartidor() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Panel del repartidor',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aquí verás tus pedidos asignados y podrás actualizar el estado de entrega desde la pantalla de pedidos.',
          ),
          const SizedBox(height: 20),
          const Text(
            'Mapa de ruta activa',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          MapaSeguimientoWidget(
            rolContexto: 'Repartidor',
            estadoPedido: 'En Camino',
          ),
        ],
      ),
    );
  }

  Widget _buildPanelComerciante() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Panel del comerciante',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          Text(
            'Administra tus productos y revisa tus pedidos desde las secciones correspondientes.',
          ),
          SizedBox(height: 20),
          Text(
            'Ubicación de tu negocio',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          MapaSeguimientoWidget(rolContexto: 'Comerciante'),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _direccionController.dispose();
    _busquedaTiendaCtrl.dispose();
    super.dispose();
  }

  Widget _buildDrawer(BuildContext context) {
    final auth = context.read<AppAuthProvider>();
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.deepPurple),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.delivery_dining, color: Colors.white, size: 36),
                const SizedBox(height: 8),
                Text(
                  auth.currentUserData?['nombre']?.toString() ?? 'Usuario',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  auth.currentUserData?['email']?.toString() ?? '',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_rounded),
            title: const Text('Inicio'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_rounded),
            title: const Text('Mi Perfil'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 4);
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_rounded),
            title: const Text('Mis Pedidos'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _selectedIndex = 3);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await auth.logout(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesList() {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, _) {
        final categorias = productProvider.categorias;
        if (categorias.isEmpty) {
          return const SizedBox(
            height: 36,
            child: Center(child: Text('Sin categorías', style: TextStyle(color: Colors.grey))),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: productProvider.categoriaSeleccionadaId == null,
                onSelected: (_) => productProvider.seleccionarCategoria(null),
                selectedColor: Colors.deepPurple,
                labelStyle: TextStyle(
                  color: productProvider.categoriaSeleccionadaId == null ? Colors.white : Colors.black87,
                ),
              ),
              ...categorias.map((cat) {
                final selected = productProvider.categoriaSeleccionadaId == int.tryParse(cat.id);
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(cat.nombre),
                    selected: selected,
                    onSelected: (_) => productProvider.seleccionarCategoria(int.tryParse(cat.id)),
                    selectedColor: Colors.deepPurple,
                    labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        TextButton(onPressed: onTap, child: const Text('Ver más')),
      ],
    );
  }

  Widget _buildPopularProducts() {
    final recomendados = context.watch<ProductProvider>().productosRecomendados;

    return SizedBox(
      height: 220,
      child: recomendados.isEmpty
          ? const Center(child: Text('No hay productos para mostrar.'))
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recomendados.length,
              padding: const EdgeInsets.only(right: 8),
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, index) {
                final producto = recomendados[index];
                return GestureDetector(
                  onTap: () {
                    // Navegar a la lista de productos o detalle según prefieras
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ProductsListPage(),
                    ));
                  },
                  child: Container(
                    width: 280,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha:0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Stack(children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                              child: producto.fotoPrincipal != null && producto.fotoPrincipal!.isNotEmpty
                                  ? NetworkImageWithFallback(
                                      imageUrl: producto.fotoPrincipal,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: Icon(Icons.image, size: 40, color: Colors.grey),
                                      ),
                                    ),
                            ),
                            if (producto.enOferta && producto.precioOferta != null)
                              Positioned(
                                left: 8, top: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '-${((1 - producto.precioOferta! / producto.precio) * 100).round()}%',
                                    style: const TextStyle(color: Colors.white, fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ]),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                producto.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                producto.descripcion ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  if (producto.enOferta && producto.precioOferta != null) ...[
                                    Text(
                                      'Bs. ${producto.precioOferta!.toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold,
                                          color: Colors.deepPurple),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Bs. ${producto.precio.toStringAsFixed(2)}',
                                      style: TextStyle(fontSize: 11, color: Colors.grey[500],
                                          decoration: TextDecoration.lineThrough),
                                    ),
                                  ] else
                                    Text(
                                      'Bs. ${producto.precio.toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  const Spacer(),
                                  Icon(Icons.add_shopping_cart, color: Colors.deepPurple.withValues(alpha:0.9), size: 20),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  final _busquedaTiendaCtrl = TextEditingController();

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _busquedaTiendaCtrl,
        onChanged: (val) {
          context.read<ProductProvider>().filtrarNegocios(val.trim());
        },
        decoration: InputDecoration(
          hintText: 'Buscar tiendas...',
          hintStyle: TextStyle(color: Colors.grey[500], fontSize: 15),
          prefixIcon: const Icon(Icons.storefront_rounded, color: Colors.deepPurple),
          suffixIcon: _busquedaTiendaCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18, color: Colors.grey),
                  onPressed: () {
                    _busquedaTiendaCtrl.clear();
                    context.read<ProductProvider>().filtrarNegocios('');
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}
