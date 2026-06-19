import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';

class ReportesComerciantePage extends StatefulWidget {
  const ReportesComerciantePage({super.key});

  @override
  State<ReportesComerciantePage> createState() => _ReportesComerciantePageState();
}

class _ReportesComerciantePageState extends State<ReportesComerciantePage> {
  @override
  void initState() {
    super.initState();
    final auth = context.read<AppAuthProvider>();
    if (auth.userId != null) {
      context.read<OrderProvider>().cargarPedidosComercio(auth.userId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final pedidos = orderProvider.pedidosComercio;
    final bool isLoading = orderProvider.isLoading;
    final bool hasOrders = pedidos.isNotEmpty;

    final ingresos = pedidos.fold<double>(0.0, (sum, item) => sum + item.total);
    final egresos = ingresos * 0.15;
    final ganancias = ingresos - egresos;

    return Scaffold(
      appBar: AppBar(title: const Text('Auditoría e Historial de Ventas')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Reportes de Auditoría (RF13)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMetricCard('Ingresos', 'Bs. ${ingresos.toStringAsFixed(2)}', Colors.green),
                      _buildMetricCard('Egresos (15%)', 'Bs. ${egresos.toStringAsFixed(2)}', Colors.red),
                      _buildMetricCard('Ganancias', 'Bs. ${ganancias.toStringAsFixed(2)}', Colors.blue),
                    ],
                  ),
                  const SizedBox(height: 25),
                  const Text('Historial de Transacciones (RF15)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (!hasOrders)
                    const Expanded(
                      child: Center(
                        child: Text('No hay pedidos registrados aún.'),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: pedidos.length,
                        itemBuilder: (context, index) {
                          final pedido = pedidos[index];
                          return ListTile(
                            leading: const Icon(Icons.receipt_long),
                            title: Text('Pedido #${pedido.id}'),
                            subtitle: Text('Estado: ${pedido.estado.name} • Pago: ${pedido.notas ?? 'N/A'}'),
                            trailing: Text('Bs. ${pedido.total.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                          );
                        },
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color) {
    return Card(
      elevation: 4,
      child: Container(
        width: 110,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 5),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
