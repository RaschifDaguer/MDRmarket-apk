import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/pedido_model.dart';
import '../../utils/date_utils.dart';
import '../../screens/client/order_rating_page.dart';
import '../../screens/client/delivery_rating_page.dart';
import '../../screens/tracking/order_tracking_page.dart';
import '../../widgets/order_card.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final authProvider = context.read<AppAuthProvider>();
      if (authProvider.userId != null) {
        context.read<OrderProvider>().cargarPedidosCliente(
          authProvider.userId!,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Pedidos'),
        elevation: 0,
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          if (orderProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (orderProvider.pedidosCliente.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No tienes pedidos aún',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orderProvider.pedidosCliente.length,
            itemBuilder: (context, index) {
              final pedido = orderProvider.pedidosCliente[index];
              return OrderCard(
                pedido: pedido,
                onTap: () {
                  if (pedido.estado == EstadoPedido.entregado) {
                    _showRatingOptions(context, pedido);
                  } else {
                    _showOrderDetail(context, orderProvider, pedido.id);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _detalleRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  void _showOrderDetail(BuildContext context, OrderProvider provider, String pedidoId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Detalles del Pedido',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            FutureBuilder(
              future: provider.obtenerPedidoDetalles(pedidoId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text('Error: ${snapshot.error}');
                }
                if (provider.pedidoSeleccionado == null) {
                  return const Text('No hay datos disponibles');
                }
                
                final pedido = provider.pedidoSeleccionado!;

                // Estado → color del chip
                final estadoColor = {
                  EstadoPedido.pendiente:  Colors.orange,
                  EstadoPedido.confirmado: Colors.blue,
                  EstadoPedido.preparando: Colors.indigo,
                  EstadoPedido.listo:      Colors.teal,
                  EstadoPedido.en_camino:  Colors.purple,
                  EstadoPedido.entregado:  Colors.green,
                  EstadoPedido.cancelado:  Colors.red,
                }[pedido.estado] ?? Colors.grey;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Fila ID + chip estado
                    Row(
                      children: [
                        Text('Pedido #${pedido.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Spacer(),
                        Chip(
                          label: Text(pedido.estado.displayName,
                              style: const TextStyle(color: Colors.white, fontSize: 12)),
                          backgroundColor: estadoColor,
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    // Montos
                    _detalleRow('Subtotal', 'Bs. ${pedido.subtotal.toStringAsFixed(2)}'),
                    _detalleRow('Envío',    'Bs. ${pedido.costoEnvio.toStringAsFixed(2)}'),
                    _detalleRow('Total',    'Bs. ${pedido.total.toStringAsFixed(2)}',
                        bold: true),
                    const SizedBox(height: 12),

                    // Dirección
                    if (pedido.direccionEntrega != null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                          const SizedBox(width: 6),
                          Expanded(child: Text(pedido.direccionEntrega!,
                              style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Fecha
                    if (pedido.fechaCreacion != null) ...[
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 16, color: Colors.grey),
                          const SizedBox(width: 6),
                          Text(
                            FechaUtil.relativaConHora(pedido.fechaCreacion),
                            style: const TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    const SizedBox(height: 20),
                    if (pedido.repartidorId != null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderTrackingPage(pedido: pedido),
                              ),
                            );
                          },
                          icon: const Icon(Icons.location_on),
                          label: const Text('Ver rastreo en vivo'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple[700],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRatingOptions(BuildContext context, Pedido pedido) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Opciones de Reseña',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Pedido #${pedido.id}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            // Opción 1: Reseña del Producto
            GestureDetector(
              onTap: () {
                Navigator.pop(context); // Cerrar modal
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderRatingPage(
                      pedidoId: pedido.id,
                      productoId: null,
                      nombreProducto: 'Tu producto',
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.orange.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.fastfood, color: Colors.orange),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Reseña del Producto',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Califica la calidad y presentación',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward, color: Colors.orange),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Opción 2: Reseña del Repartidor
            GestureDetector(
              onTap: () {
                Navigator.pop(context); // Cerrar modal
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DeliveryRatingPage(
                      pedidoId: pedido.id,
                      repartidorId: pedido.repartidorId,
                      repartidorNombre: 'Tu repartidor',
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.two_wheeler, color: Colors.blue),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Evaluar Repartidor',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Califica el servicio de entrega',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward, color: Colors.blue),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Botón de cerrar
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
