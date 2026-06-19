import 'package:flutter/material.dart';
import '../models/pedido_model.dart';
import '../utils/date_utils.dart';

class OrderCard extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback onTap;

  const OrderCard({
    super.key,
    required this.pedido,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(pedido.estado);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 3, offset: const Offset(0, 1))],
        ),
        child: Row(children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(_statusIcon(pedido.estado), color: color, size: 12),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(
            '${_shortId(pedido.id)} · ${pedido.estado.displayName}',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 10, color: Colors.grey[800]),
            overflow: TextOverflow.ellipsis,
          )),
          Text('Bs ${pedido.total.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          const SizedBox(width: 4),
          Text(FechaUtil.relativa(pedido.fechaCreacion),
              style: TextStyle(color: Colors.grey[400], fontSize: 8)),
        ]),
      ),
    );
  }

  String _shortId(String id) => '#${id.length > 6 ? id.substring(0, 6) : id}';

  Color _statusColor(EstadoPedido e) {
    switch (e) {
      case EstadoPedido.pendiente:  return Colors.orange;
      case EstadoPedido.confirmado: return Colors.blue;
      case EstadoPedido.preparando: return Colors.purple;
      case EstadoPedido.listo:      return Colors.teal;
      case EstadoPedido.en_camino:  return Colors.deepOrange;
      case EstadoPedido.entregado:  return Colors.green;
      case EstadoPedido.cancelado:  return Colors.red;
    }
  }

  IconData _statusIcon(EstadoPedido e) {
    switch (e) {
      case EstadoPedido.pendiente:  return Icons.schedule;
      case EstadoPedido.confirmado: return Icons.check_circle_outline;
      case EstadoPedido.preparando: return Icons.restaurant;
      case EstadoPedido.listo:      return Icons.inventory_2;
      case EstadoPedido.en_camino:  return Icons.delivery_dining;
      case EstadoPedido.entregado:  return Icons.check_circle;
      case EstadoPedido.cancelado:  return Icons.cancel;
    }
  }
}
