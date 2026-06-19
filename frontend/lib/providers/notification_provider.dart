import 'package:flutter/material.dart';
import '../utils/date_utils.dart';

class AppNotification {
  final String id;
  final String titulo;
  final String mensaje;
  final String tipo; // pedido_nuevo, venta, entrega, asignacion
  final DateTime fecha;
  bool leida;

  AppNotification({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    required this.fecha,
    this.leida = false,
  });

  String get fechaRelativa => FechaUtil.tiempoTranscurrido(fecha);

  IconData get icono {
    switch (tipo) {
      case 'venta':       return Icons.shopping_bag_rounded;
      case 'entrega':     return Icons.check_circle_rounded;
      case 'asignacion':  return Icons.delivery_dining_rounded;
      case 'pedido_nuevo': return Icons.receipt_long_rounded;
      default:            return Icons.notifications_rounded;
    }
  }

  Color get color {
    switch (tipo) {
      case 'venta':       return Colors.green;
      case 'entrega':     return Colors.blue;
      case 'asignacion':  return Colors.orange;
      case 'pedido_nuevo': return Colors.deepPurple;
      default:            return Colors.grey;
    }
  }
}

class NotificationProvider with ChangeNotifier {
  final List<AppNotification> _notificaciones = [];

  List<AppNotification> get todas => List.unmodifiable(_notificaciones);
  List<AppNotification> get noLeidas => _notificaciones.where((n) => !n.leida).toList();
  int get countNoLeidas => noLeidas.length;

  void agregar({
    required String titulo,
    required String mensaje,
    required String tipo,
  }) {
    _notificaciones.insert(0, AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      titulo: titulo,
      mensaje: mensaje,
      tipo: tipo,
      fecha: DateTime.now(),
    ));
    notifyListeners();
  }

  void marcarLeida(String id) {
    final idx = _notificaciones.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      _notificaciones[idx].leida = true;
      notifyListeners();
    }
  }

  void marcarTodasLeidas() {
    for (final n in _notificaciones) {
      n.leida = true;
    }
    notifyListeners();
  }

  void limpiar() {
    _notificaciones.clear();
    notifyListeners();
  }

  // ── Helpers específicos por rol ──

  void notificarVenta(String pedidoId) => agregar(
    titulo: '¡Nueva venta!',
    mensaje: 'Recibiste el pedido #$pedidoId. Prepáralo lo antes posible.',
    tipo: 'venta',
  );

  void notificarAsignacion(String pedidoId) => agregar(
    titulo: 'Nuevo delivery asignado',
    mensaje: 'Te asignaron el pedido #$pedidoId para entregar.',
    tipo: 'asignacion',
  );

  void notificarEntrega(String pedidoId) => agregar(
    titulo: '¡Pedido entregado!',
    mensaje: 'Tu pedido #$pedidoId ha sido entregado con éxito.',
    tipo: 'entrega',
  );

  void notificarPedidoCreado(String pedidoId) => agregar(
    titulo: 'Pedido confirmado',
    mensaje: 'Tu pedido #$pedidoId fue creado. Te avisaremos cuando esté en camino.',
    tipo: 'pedido_nuevo',
  );
}
