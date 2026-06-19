class OrderService {
  static const double comisionPlataforma = 0.08;
  static const double comisionDelivery = 0.30;
  static const double costoEnvioBase = 5.0;

  String obtenerCategoriaViaje(double distanciaKm) {
    if (distanciaKm <= 3) return 'Corto';
    if (distanciaKm <= 8) return 'Mediano';
    return 'Largo';
  }

  double calcularCostoEnvio(double distanciaKm) {
    if (distanciaKm <= 3) return costoEnvioBase;
    if (distanciaKm <= 8) return costoEnvioBase + 2.0;
    return costoEnvioBase + 5.0;
  }

  Map<String, double> calcularComisiones({
    required double subtotal,
    required double costoEnvio,
  }) {
    final comisionProducto = subtotal * comisionPlataforma;
    final comisionDeliv = costoEnvio * comisionDelivery;
    final pagoPorEntrega = costoEnvio - comisionDeliv;

    return {
      'comisionProducto': comisionProducto,
      'comisionDelivery': comisionDeliv,
      'pagoPorEntrega': pagoPorEntrega,
      'totalComisiones': comisionProducto + comisionDeliv,
    };
  }

  double calcularTotal({
    required double subtotal,
    required double costoEnvio,
    required double comisiones,
  }) {
    return subtotal + costoEnvio;
  }

  bool esTransicionValida(String estadoActual, String estadoNuevo) {
    const Map<String, List<String>> transicionesValidas = {
      'pendiente': ['confirmado', 'cancelado'],
      'confirmado': ['preparando', 'cancelado'],
      'preparando': ['listo', 'cancelado'],
      'listo': ['en_camino', 'cancelado'],
      'en_camino': ['entregado', 'cancelado'],
      'entregado': [],
      'cancelado': [],
    };

    final validas = transicionesValidas[estadoActual] ?? [];
    return validas.contains(estadoNuevo);
  }

  List<String> obtenerEstadosPermitidos(String estadoActual) {
    const Map<String, List<String>> transicionesValidas = {
      'pendiente': ['confirmado', 'cancelado'],
      'confirmado': ['preparando', 'cancelado'],
      'preparando': ['listo', 'cancelado'],
      'listo': ['en_camino', 'cancelado'],
      'en_camino': ['entregado', 'cancelado'],
      'entregado': [],
      'cancelado': [],
    };

    return transicionesValidas[estadoActual] ?? [];
  }

  String obtenerDescripcionEstado(String estado) {
    const Map<String, String> descripciones = {
      'pendiente': 'Tu pedido está en espera de confirmación',
      'confirmado': 'Tu pedido ha sido confirmado',
      'preparando': 'Tu pedido se está preparando',
      'listo': 'Tu pedido está listo para recoger',
      'en_camino': 'Tu pedido está en camino hacia ti',
      'entregado': 'Tu pedido ha sido entregado',
      'cancelado': 'Tu pedido ha sido cancelado',
    };

    return descripciones[estado] ?? 'Estado desconocido';
  }

  String generarNumeroPedido() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'PED-$timestamp';
  }

  Future<int> obtenerTiempoPromedio(String comercianteId) async {
    try {
      return 30;
    } catch (_) {
      return 30;
    }
  }

  Map<String, dynamic> validarPedido({
    required String clienteId,
    required String comercianteId,
    required List<Map<String, dynamic>> detalles,
    required double subtotal,
  }) {
    final errores = <String>[];

    if (clienteId.isEmpty) {
      errores.add('Cliente inválido');
    }

    if (comercianteId.isEmpty) {
      errores.add('Comercio inválido');
    }

    if (detalles.isEmpty) {
      errores.add('El pedido debe tener al menos un producto');
    }

    if (subtotal <= 0) {
      errores.add('El subtotal debe ser mayor a 0');
    }

    return {
      'valido': errores.isEmpty,
      'errores': errores,
    };
  }
}
