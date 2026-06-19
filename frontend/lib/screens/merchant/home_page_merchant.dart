import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/pedido_model.dart';
import '../../widgets/notification_bell.dart';
import 'merchant_products_page.dart';
import '../merchant_audit_page.dart';
import 'orders_management_page.dart';
import 'merchant_profile_page.dart';

class HomePageMerchant extends StatefulWidget {
  const HomePageMerchant({super.key});

  @override
  State<HomePageMerchant> createState() => _HomePageMerchantState();
}

class _HomePageMerchantState extends State<HomePageMerchant> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final authProvider = context.read<AppAuthProvider>();
      if (authProvider.userId != null) {
        context
            .read<ProductProvider>()
            .cargarProductosPorComercio(authProvider.userId!);
        context
            .read<OrderProvider>()
            .cargarPedidosComercio(authProvider.userId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MDRMarket', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: const [NotificationBell()],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeTab(),
          const MerchantProductsPage(),
          const OrdersManagementPage(),
          const MerchantProfilePage(),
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
            icon: Icon(Icons.inventory),
            label: 'Productos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt),
            label: 'Pedidos',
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
        padding: const EdgeInsets.all(16),
        child: Consumer2<AppAuthProvider, OrderProvider>(
          builder: (context, authProvider, orderProvider, _) {
            final totalIngresos = orderProvider.pedidosComercio.fold<double>(0.0, (sum, pedido) => sum + pedido.total);
            final egresos = totalIngresos * 0.15;
            final ganancias = totalIngresos - egresos;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Bienvenido, ${authProvider.currentUserData?['nombre'] ?? 'Comerciante'}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Pedidos Hoy',
                        '${orderProvider.pedidosComercio.where((p) => p.estado != EstadoPedido.entregado && p.estado != EstadoPedido.cancelado).length}',
                        Icons.shopping_bag,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'Entregados',
                        '${orderProvider.pedidosComercio.where((p) => p.estado == EstadoPedido.entregado).length}',
                        Icons.check_circle,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Consumer<ProductProvider>(
                        builder: (context, productProvider, _) => _buildStatCard(
                          'Productos',
                          '${productProvider.productos.length}',
                          Icons.inventory,
                          Colors.purple,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'Ganancias',
                        'Bs. ${_formatMoney(ganancias)}',
                        Icons.trending_up,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Acciones Rápidas',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/publicar-producto'),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar Producto'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _selectedIndex = 2),
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text('Ver Pedidos'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: authProvider.userId != null
                        ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MerchantAuditPage(merchantUid: authProvider.userId!),
                              ),
                            )
                        : null,
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Registro de Auditoría'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/reportes-comerciante'),
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Ver Reportes'),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Pedidos Recientes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (orderProvider.pedidosComercio.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('No hay pedidos pendientes'),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: orderProvider.pedidosComercio.length > 3 ? 3 : orderProvider.pedidosComercio.length,
                    itemBuilder: (context, index) {
                      final pedido = orderProvider.pedidosComercio[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text('Pedido #${_shortOrderId(pedido.id)}'),
                          subtitle: Text(pedido.estado.displayName),
                          trailing: Text('Bs. ${pedido.total.toStringAsFixed(2)}'),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _shortOrderId(String id) {
    final shortId = id.length > 8 ? id.substring(0, 8) : id;
    return shortId.toUpperCase();
  }

  String _formatMoney(double amount) {
    return amount.toStringAsFixed(2);
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha:0.1), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
