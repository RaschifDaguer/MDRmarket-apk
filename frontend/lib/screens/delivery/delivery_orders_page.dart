import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pedido_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/order_card.dart';

class DeliveryOrdersPage extends StatefulWidget {
  const DeliveryOrdersPage({super.key});

  @override
  State<DeliveryOrdersPage> createState() => _DeliveryOrdersPageState();
}

class _DeliveryOrdersPageState extends State<DeliveryOrdersPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ruta de Entregas',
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

          if (orderProvider.pedidosRepartidor.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.delivery_dining_outlined,
                    size: 100,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No tienes entregas asignadas',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            itemCount: orderProvider.pedidosRepartidor.length,
            itemBuilder: (context, index) {
              final pedido = orderProvider.pedidosRepartidor[index];
              return OrderCard(
                pedido: pedido,
                onTap: () =>
                    _showDeliveryDetail(context, orderProvider, pedido),
              );
            },
          );
        },
      ),
    );
  }

  void _showDeliveryDetail(
    BuildContext context,
    OrderProvider provider,
    Pedido pedido,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                _buildStatusBadge(pedido.estado),
              ],
            ),
            const SizedBox(height: 20),
            _buildDetailRow(
              Icons.location_on_outlined,
              'Dirección de Entrega',
              pedido.direccionEntrega ?? 'No especificada',
            ),
            const SizedBox(height: 15),
            _buildDetailRow(
              Icons.attach_money,
              'Total a Cobrar',
              'Bs. ${pedido.total.toStringAsFixed(2)}',
            ),
            const SizedBox(height: 25),
            const Text(
              'Acciones de Entrega',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            _buildActionButtons(context, provider, pedido),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.deepPurple, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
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
      return const Center(
        child: Text(
          'Entrega finalizada',
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...estados.map(
          (estado) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton.icon(
              onPressed: () =>
                  _cambiarEstado(context, provider, pedido, estado),
              icon: Icon(
                estado == EstadoPedido.entregado
                    ? Icons.check
                    : Icons.directions_bike,
              ),
              label: Text(
                estado == EstadoPedido.entregado
                    ? 'Marcar como Entregado'
                    : 'Iniciar Viaje',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ),
        const Divider(height: 20),
        OutlinedButton.icon(
          onPressed: () =>
              _simularEntregaCompleta(context, provider, pedido),
          icon: const Icon(Icons.play_circle_outline, color: Colors.orange),
          label: const Text(
            'Simular entrega completa',
            style: TextStyle(color: Colors.orange),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.orange),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }

  List<EstadoPedido> _getEstadosPermitidos(EstadoPedido actual) {
    switch (actual) {
      case EstadoPedido.listo:
        return [EstadoPedido.en_camino];
      case EstadoPedido.en_camino:
        return [EstadoPedido.entregado];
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
        usuarioRol: 'repartidor',
        estadoAnterior: pedido.estado,
      );
      if (mounted) {
        navigator.pop();
        if (nuevo == EstadoPedido.entregado) {
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  List<EstadoPedido> _pasosRestantes(EstadoPedido actual) {
    const secuencia = [
      EstadoPedido.en_camino,
      EstadoPedido.entregado,
    ];
    // Si ya está en_camino, solo falta entregado; si listo o antes, ambos
    if (actual == EstadoPedido.en_camino) return [EstadoPedido.entregado];
    return secuencia;
  }

  Future<void> _simularEntregaCompleta(
    BuildContext context,
    OrderProvider provider,
    Pedido pedido,
  ) async {
    final String? userId = context.read<AppAuthProvider>().userId;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final pasos = _pasosRestantes(pedido.estado);
    if (pasos.isEmpty) return;

    navigator.pop(); // Cerrar bottom sheet

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Simulando entrega en ${pasos.length * 4} segundos...',
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );

    EstadoPedido estadoActual = pedido.estado;
    for (final nuevoEstado in pasos) {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      try {
        await provider.actualizarEstadoPedido(
          pedido.id,
          nuevoEstado,
          usuarioId: userId,
          usuarioRol: 'repartidor',
          estadoAnterior: estadoActual,
        );
        estadoActual = nuevoEstado;
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text('Estado: ${nuevoEstado.displayName}'),
              ],
            ),
            backgroundColor: nuevoEstado == EstadoPedido.entregado
                ? Colors.green
                : Colors.deepPurple,
            duration: const Duration(seconds: 2),
          ),
        );
        if (nuevoEstado == EstadoPedido.entregado) {
        }
      } catch (e) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error en simulación: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }
  }

}
