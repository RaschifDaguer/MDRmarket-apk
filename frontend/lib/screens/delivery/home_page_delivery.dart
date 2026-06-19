import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/pedido_model.dart';
import '../../utils/date_utils.dart';
import '../client/products_list_page.dart';
import '../client/cart_page.dart';
import 'delivery_orders_page.dart';
import 'delivery_tracking_page.dart';
import 'delivery_profile_page.dart';

class HomePageDelivery extends StatefulWidget {
  const HomePageDelivery({super.key});

  @override
  State<HomePageDelivery> createState() => _HomePageDeliveryState();
}

class _HomePageDeliveryState extends State<HomePageDelivery> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final authProvider = context.read<AppAuthProvider>();
      if (authProvider.userId != null) {
        context
            .read<OrderProvider>()
            .cargarPedidosRepartidor(authProvider.userId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeTab(),
          const DeliveryOrdersPage(),
          const DeliveryTrackingPage(),
          const DeliveryProfilePage(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Pedidos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'Tracking',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Consumer2<AppAuthProvider, OrderProvider>(
          builder: (context, authProvider, orderProvider, _) {
            final userName = authProvider.currentUserData?['nombre']?.toString() ?? 'Repartidor';
            final pending = orderProvider.pedidosRepartidor.where((p) => p.estado != EstadoPedido.entregado).length;
            final onRoute = orderProvider.pedidosRepartidor.where((p) => p.estado == EstadoPedido.en_camino).length;
            final delivered = orderProvider.pedidosRepartidor.where((p) => p.estado == EstadoPedido.entregado).length;
            final income = orderProvider.pedidosRepartidor.fold<double>(0.0, (s, p) => s + p.total);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header compacto ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.deepPurple.shade700, Colors.purple.shade400],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hola, $userName',
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                    Text(FechaUtil.largaConDia(DateTime.now()),
                        style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    const SizedBox(height: 8),
                    // Stats dentro del header
                    Row(children: [
                      _miniStat('$pending', 'Pend.', Icons.pending_actions, Colors.orange),
                      _miniStat('$onRoute', 'Ruta', Icons.two_wheeler, Colors.lightBlueAccent),
                      _miniStat('$delivered', 'Entreg.', Icons.check_circle, Colors.greenAccent),
                      _miniStat('Bs${income.toStringAsFixed(0)}', 'Ganado', Icons.attach_money, Colors.amberAccent),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                // ── Acciones en una fila ──
                Row(children: [
                  _miniAction(Icons.shopping_bag_rounded, 'Pedidos', Colors.indigo,
                      () => setState(() => _selectedIndex = 1)),
                  const SizedBox(width: 8),
                  _miniAction(Icons.map_outlined, 'Tracking', Colors.deepPurple,
                      () => setState(() => _selectedIndex = 2)),
                  const SizedBox(width: 8),
                  _miniAction(Icons.search_rounded, 'Explorar', Colors.teal,
                      () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const ProductsListPage()))),
                  const SizedBox(width: 8),
                  _miniAction(Icons.shopping_cart_rounded, 'Carrito', Colors.purple,
                      () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const CartPage()))),
                ]),
                const SizedBox(height: 14),
                // ── Entregas ──
                Text('Próximas Entregas',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                const SizedBox(height: 8),
                if (orderProvider.pedidosRepartidor.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: Text('No hay entregas asignadas',
                        style: TextStyle(color: Colors.grey, fontSize: 13))),
                  )
                else
                  ...orderProvider.pedidosRepartidor
                      .take(5)
                      .map((p) => _buildOrderPreviewCard(p)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _miniStat(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white,
              fontSize: 11, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 8)),
        ]),
      ),
    );
  }

  Widget _miniAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4, offset: const Offset(0, 1))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
                color: Colors.grey[700])),
          ]),
        ),
      ),
    );
  }

  Widget _buildOrderPreviewCard(Pedido pedido) {
    final Color statusColor = pedido.estado == EstadoPedido.entregado
        ? Colors.green
        : pedido.estado == EstadoPedido.en_camino
            ? Colors.blue
            : Colors.orange;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.grey.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            pedido.estado == EstadoPedido.entregado ? Icons.check_circle
                : pedido.estado == EstadoPedido.en_camino ? Icons.delivery_dining
                : Icons.receipt_long,
            color: statusColor, size: 16),
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('#${pedido.id.length > 6 ? pedido.id.substring(0, 6) : pedido.id} · Bs ${pedido.total.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          Text(pedido.direccionEntrega ?? 'Sin dirección',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.grey[500], fontSize: 10)),
        ])),
        Text(FechaUtil.relativa(pedido.fechaCreacion),
            style: TextStyle(color: Colors.grey[400], fontSize: 9)),
      ]),
    );
  }
}
