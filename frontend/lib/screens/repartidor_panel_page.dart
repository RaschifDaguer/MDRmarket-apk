import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../models/pedido_model.dart';

class RepartidorPanelPage extends StatefulWidget {
  const RepartidorPanelPage({super.key});

  @override
  State<RepartidorPanelPage> createState() => _RepartidorPanelPageState();
}

class _RepartidorPanelPageState extends State<RepartidorPanelPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final auth = context.read<AppAuthProvider>();
      if (auth.userId != null) {
        context.read<OrderProvider>().cargarPedidosRepartidor(auth.userId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel del Repartidor')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Consumer<OrderProvider>(
          builder: (context, orderProvider, _) {
            if (orderProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final pedidos = orderProvider.pedidosRepartidor;
            final entregasPendientes = pedidos.where((p) => p.estado != EstadoPedido.entregado).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Entregas asignadas', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text('Pedidos totales: ${pedidos.length}'),
                const SizedBox(height: 4),
                Text('Pendientes: $entregasPendientes'),
                const SizedBox(height: 20),
                if (pedidos.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        'No tienes entregas asignadas todavía.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: pedidos.length,
                      itemBuilder: (context, index) {
                        final pedido = pedidos[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const Icon(Icons.delivery_dining),
                            title: Text('Pedido #${pedido.id}'),
                            subtitle: Text(pedido.direccionEntrega ?? 'Sin dirección'),
                            trailing: Text(pedido.estado.displayName),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
