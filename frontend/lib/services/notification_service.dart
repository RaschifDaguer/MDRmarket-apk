import 'package:logger/logger.dart';

class NotificationService {
  static final Logger _logger = Logger();

  Future<void> initializeNotifications() async {
    _logger.i('Notification service initialized (no Firebase integration).');
  }

  Future<String?> getFCMToken() async {
    _logger.w('FCM token is not available because Firebase Messaging was removed.');
    return null;
  }

  Future<void> saveFCMToken(String usuarioId, String token) async {
    _logger.i('Ignoring saveFCMToken for user $usuarioId because Firebase is removed.');
  }

  Future<void> sendNotificationToUser({
    required String usuarioId,
    required String titulo,
    required String mensaje,
    Map<String, String>? datos,
  }) async {
    _logger.i('sendNotificationToUser called for $usuarioId - title: $titulo');
  }

  Future<void> subscribeToTopic(String topic) async {
    _logger.i('subscribeToTopic called for topic $topic (not supported).');
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    _logger.i('unsubscribeFromTopic called for topic $topic (not supported).');
  }

  Future<void> notificarNuevoPedidoComercio({
    required String comercianteId,
    required String numeroPedido,
  }) async {
    _logger.i('Notificando nuevo pedido $numeroPedido al comerciante $comercianteId');
  }

  Future<void> notificarCambioEstadoPedido({
    required String clienteId,
    required String numeroPedido,
    required String nuevoEstado,
  }) async {
    _logger.i('Cambio de estado pedido $numeroPedido: $nuevoEstado');
  }

  Future<void> notificarAsignacionRepartidor({
    required String repartidorId,
    required String numeroPedido,
  }) async {
    _logger.i('Asignación de repartidor $repartidorId para pedido $numeroPedido');
  }
}
