import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pedido_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/auth_provider.dart';
import '../../screens/tracking/order_tracking_page.dart';
import '../../widgets/order_card.dart';

class OrdersManagementPage extends StatefulWidget {
  const OrdersManagementPage({super.key});

  @override
  State<OrdersManagementPage> createState() => _OrdersManagementPageState();
}

class _OrdersManagementPageState extends State<OrdersManagementPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gestión de Pedidos',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          if (orderProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurple),
            );
          }

          if (orderProvider.pedidosComercio.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aún no tienes pedidos',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orderProvider.pedidosComercio.length,
            itemBuilder: (context, index) {
              final pedido = orderProvider.pedidosComercio[index];
              return OrderCard(
                pedido: pedido,
                onTap: () => _showOrderActions(context, orderProvider, pedido),
              );
            },
          );
        },
      ),
    );
  }

  void _showOrderActions(
    BuildContext context,
    OrderProvider provider,
    Pedido pedido,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pedido #${pedido.id.length > 8 ? pedido.id.substring(0, 8) : pedido.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                _buildStatusBadge(pedido.estado),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Actualizar Estado',
              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            _buildActionButtons(context, provider, pedido),
            const SizedBox(height: 20),
            if (pedido.repartidorId != null && pedido.latitudEntrega != null && pedido.longitudEntrega != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderTrackingPage(pedido: pedido),
                    ),
                  );
                },
                icon: const Icon(Icons.location_on),
                label: const Text('Ver rastreo en vivo'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(EstadoPedido estado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha:0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado.displayName,
        style: const TextStyle(
          color: Colors.deepPurple,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    OrderProvider provider,
    Pedido pedido,
  ) {
    final estados = _getEstadosPermitidos(pedido.estado);
    if (estados.isEmpty) {
      return const Text('No hay más acciones disponibles para este pedido.');
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: estados
          .map(
            (estado) => ElevatedButton(
              onPressed: () =>
                  _cambiarEstado(context, provider, pedido, estado),
              style: ElevatedButton.styleFrom(
                backgroundColor: estado == EstadoPedido.cancelado
                    ? Colors.red[50]
                    : Colors.deepPurple,
                foregroundColor: estado == EstadoPedido.cancelado
                    ? Colors.red
                    : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(estado.displayName),
            ),
          )
          .toList(),
    );
  }

  List<EstadoPedido> _getEstadosPermitidos(EstadoPedido actual) {
    switch (actual) {
      case EstadoPedido.pendiente:
        return [EstadoPedido.confirmado, EstadoPedido.cancelado];
      case EstadoPedido.confirmado:
        return [EstadoPedido.preparando, EstadoPedido.cancelado];
      case EstadoPedido.preparando:
        return [EstadoPedido.listo, EstadoPedido.cancelado];
      case EstadoPedido.listo:
        return [EstadoPedido.en_camino];
      default:
        return [];
    }
  }

  Future<void> _cambiarEstado(
    BuildContext context,
    OrderProvider provider,
    Pedido pedido,
    EstadoPedido nuevo,
  ) async {
    final auth = context.read<AppAuthProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await provider.actualizarEstadoPedido(
        pedido.id,
        nuevo,
        usuarioId: auth.userId,
        usuarioRol: 'comerciante',
        estadoAnterior: pedido.estado,
      );
      if (mounted) {
        navigator.pop();
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
