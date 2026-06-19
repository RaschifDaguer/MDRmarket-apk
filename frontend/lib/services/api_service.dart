import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import '../models/categoria_model.dart';
import '../models/producto_model.dart';
import '../models/pedido_model.dart';
import '../models/detalle_pedido_model.dart';
import '../models/pago_model.dart';
import '../utils/model_utils.dart';

// URL base del backend para web y emulador Android.
// En local usamos el dominio http://localhost/mdrmarket_api/api
const String baseUrl = 'https://mdrmarket-docker-production.up.railway.app/api';
const String emulatorBaseUrl = 'https://mdrmarket-docker-production.up.railway.app/api';

/// Permite sobreescribir la URL base en tiempo de ejecuciÃ³n para web
/// usando `--dart-define=API_BASE_URL=http://mi-backend/api`
const String _apiBaseFromEnv = String.fromEnvironment('API_BASE_URL', defaultValue: '');

String get _defaultApiBaseUrl => kIsWeb
  ? (_apiBaseFromEnv.isNotEmpty ? _apiBaseFromEnv : baseUrl)
  : emulatorBaseUrl;

final logger = Logger();

Map<String, dynamic> _normalizeMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return {};
}

dynamic _unwrapPayload(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    if (raw.containsKey('data')) return raw['data'];
    if (raw.containsKey('payload') && raw['payload'] is Map<String, dynamic>) {
      final payload = raw['payload'] as Map<String, dynamic>;
      if (payload.containsKey('data')) return payload['data'];
    }
  }
  return raw;
}

List<Map<String, dynamic>> _normalizeList(dynamic raw) {
  raw = _unwrapPayload(raw);
  if (raw is List) {
    return raw.map((item) => _normalizeMap(item)).toList();
  }
  return [];
}

Map<String, dynamic> _normalizeUpdatePayload(Map<String, dynamic> data) {
  final normalized = Map<String, dynamic>.from(data);

  if (normalized.containsKey('name') && !normalized.containsKey('nombre')) {
    normalized['nombre'] = normalized['name'];
  }
  if (normalized.containsKey('phone') && !normalized.containsKey('telefono')) {
    normalized['telefono'] = normalized['phone'];
  }
  if (normalized.containsKey('address') && !normalized.containsKey('direccion')) {
    normalized['direccion'] = normalized['address'];
  }
  if (normalized.containsKey('photo') && !normalized.containsKey('fotoPerfil')) {
    normalized['fotoPerfil'] = normalized['photo'];
  }

  return normalized;
}

int _toIntValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

Map<String, dynamic> _pedidoToBackendPayload(Pedido pedido) {
  return {
    if (pedido.clienteId.isNotEmpty) 'id_cliente': _toIntValue(pedido.clienteId),
    'id_comerciante': _toIntValue(pedido.comercianteId),
    if (pedido.repartidorId != null) 'repartidor_id': pedido.repartidorId,
    'estado': pedido.estado.value,
    'subtotal_productos': pedido.subtotal,
    'costo_envio': pedido.costoEnvio,
    'comisiones': pedido.comisiones,
    'monto_total': pedido.total,
    'total': pedido.total,
    'latitud_entrega': pedido.latitudEntrega ?? 0.0,
    'longitud_entrega': pedido.longitudEntrega ?? 0.0,
    if (pedido.notas != null) 'notas': pedido.notas,
    if (pedido.fechaCreacion != null) 'fecha_creacion': dateToString(pedido.fechaCreacion),
    if (pedido.fechaConfirmacion != null) 'fecha_confirmacion': dateToString(pedido.fechaConfirmacion),
    if (pedido.fechaEntrega != null) 'fecha_entrega': dateToString(pedido.fechaEntrega),
    if (pedido.direccionEntrega != null) 'direccion_entrega': pedido.direccionEntrega,
  };
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  final Dio _dio = Dio(BaseOptions(
    baseUrl: _defaultApiBaseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    responseType: ResponseType.json,
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    },
  ));

  ApiService._internal() {
    // Aceptar certificados SSL de ngrok en Android
    if (_dio.httpClientAdapter is IOHttpClientAdapter) {
      (_dio.httpClientAdapter as IOHttpClientAdapter).onHttpClientCreate = (client) {
        client.badCertificateCallback = (cert, host, port) => true;
        return client;
      };
    }
  }

  /// Permite cambiar la URL base en tiempo de ejecuciÃ³n (Ãºtil para apuntar a Laragon/local)
  void setBaseUrl(String url) {
    _dio.options.baseUrl = url;
    logger.i('ApiService baseUrl actualizado a: $url');
  }

  /// Establece el token de autorizaciÃ³n para las solicitudes autenticadas
  void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
    _dio.options.headers['Accept'] = 'application/json';
    _dio.options.headers['Content-Type'] = 'application/json';
  }

  /// Limpia el token de autorizaciÃ³n
  void clearAuthToken() {
    _dio.options.headers.remove('Authorization');
  }

  Dio get dio => _dio;

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final response = await _dio.post('/login', data: {
      'email': email,
      'password': password,
    });
    final data = _normalizeMap(response.data);
    if (data.containsKey('data')) {
      final nested = _normalizeMap(data['data']);
      return nested.isEmpty ? data : nested;
    }
    return data;
  }

  Future<Map<String, dynamic>?> register({
    required String email,
    required String password,
    required String rol,
    required String telefono,
    required String nombre,
    String? businessName,
    String? ruc,
    String? razonSocial,
    String? placaVehiculo,
    String? numeroLicencia,
    String? tipoVehiculo,
  }) async {
    final response = await _dio.post('/register', data: {
      'name': nombre,
      'nombre': nombre,
      'email': email,
      'password': password,
      'password_confirmation': password,
      'rol': rol,
      'telefono': telefono,
      'direccion': '',
      if (businessName != null) 'nombreNegocio': businessName,
      if (ruc != null) 'ruc': ruc,
      if (razonSocial != null) 'razonSocial': razonSocial,
      if (placaVehiculo != null) 'placaVehiculo': placaVehiculo,
      if (numeroLicencia != null) 'numeroLicencia': numeroLicencia,
      if (tipoVehiculo != null) 'tipo': tipoVehiculo,
    });
    final data = _normalizeMap(response.data);
    return data.containsKey('data') ? _normalizeMap(data['data']) : data;
  }

  Future<Map<String, dynamic>?> obtenerUsuario(String uid) async {
    final response = await _dio.get('/user-profile', queryParameters: {
      'uid': uid,
    });
    final data = _normalizeMap(response.data);
    return data.containsKey('data') ? _normalizeMap(data['data']) : data;
  }

  Future<Map<String, dynamic>?> updateUserProfile(String uid, Map<String, dynamic> data) async {
    final response = await _dio.patch('/user-profile', data: {
      'uid': uid,
      ..._normalizeUpdatePayload(data),
    });
    final normalized = _normalizeMap(response.data);
    if (normalized.containsKey('data')) {
      return _normalizeMap(normalized['data']);
    }
    return normalized.isEmpty ? null : normalized;
  }

  Future<bool> upgradeAccount(String uid, Map<String, dynamic> data) async {
    final response = await _dio.patch('/users/$uid/upgrade', data: data);
    return response.statusCode == 200 || response.statusCode == 204;
  }

  Future<List<Categoria>> obtenerCategorias() async {
    final response = await _dio.get('/categorias', queryParameters: {
      'activa': true,
      'orderBy': 'orden',
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Categoria.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<List<Producto>> obtenerProductosPorCategoria(String categoriaId) async {
    // Uses the public /catalogo endpoint so unauthenticated clients can filter by category
    return obtenerCatalogoPublico(idCategoria: int.tryParse(categoriaId));
  }

  Future<List<Producto>> obtenerProductosPorComercio(String comercianteId) async {
    return obtenerCatalogoPublico(comercianteId: int.tryParse(comercianteId));
  }

  // Accepts an optional categoryId so search + category filter works in one request
  Future<List<Producto>> buscarProductos(String query, {String? categoryId}) async {
    return obtenerCatalogoPublico(
      buscar: query,
      idCategoria: categoryId != null ? int.tryParse(categoryId) : null,
    );
  }

  /// Obtiene el catÃ¡logo pÃºblico (endpoint `/catalogo`).
  /// Devuelve la lista de `Producto` ya normalizada.
  Future<List<Producto>> obtenerCatalogoPublico({int? idCategoria, int? comercianteId, String? buscar}) async {
    final Map<String, dynamic> params = {};
    if (idCategoria != null) params['id_categoria'] = idCategoria;
    if (comercianteId != null) params['comerciante_id'] = comercianteId;
    if (buscar != null && buscar.isNotEmpty) params['buscar'] = buscar;

    final response = await _dio.get('/catalogo', queryParameters: params.isEmpty ? null : params);

    // Intentar extraer la lista real del payload: comÃºnmente Laravel devuelve { success, data }
    dynamic raw;
    if (response.data is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(response.data as Map);
      if (map.containsKey('data')) {
        raw = map['data'];
      } else if (map.containsKey('payload') && map['payload'] is Map && (map['payload'] as Map).containsKey('data')) {
        raw = (map['payload'] as Map)['data'];
      } else {
        // Fallback: puede ser que la API devuelva la lista directamente
        raw = response.data;
      }
    } else {
      raw = response.data;
    }

    final items = _normalizeList(raw);
    return items.map((item) => Producto.fromMap(item, item['id']?.toString() ?? '')).toList();
  }

  Future<void> crearProducto(dynamic producto, [String? token]) async {

    final Map<String, dynamic> payload;
    if (producto is Producto) {
      payload = {
        'id_categoria': producto.categoriaId,
        'nombre': producto.nombre,
        'descripcion': producto.descripcion,
        'precio': producto.precio,
        'stock': producto.stock,
        'en_oferta': false,
      };
    } else if (producto is Map<String, dynamic>) {
      payload = producto;
    } else {
      throw ArgumentError.value(producto, 'producto', 'Debe ser Producto o Map<String, dynamic>');
    }

    await _dio.post(
      '/productos',
      data: payload,
      options: Options(headers: {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      }),
    );
  }

  Future<Response<dynamic>> crearProductoConImagen(
    Map<String, dynamic> producto,
    XFile imagen,
    String token,
  ) async {
    final bytes = await imagen.readAsBytes();

    final Map<String, dynamic> cleanedProducto = Map<String, dynamic>.from(producto)
      ..removeWhere((key, value) => value == null || (value is String && value.trim().isEmpty));

    final FormData formData = FormData.fromMap({
      ...cleanedProducto,
      'imagen_producto': MultipartFile.fromBytes(
        bytes,
        filename: imagen.name,
      ),
    });

    try {
      final response = await _dio.post(
        '/productos',
        data: formData,
        options: Options(headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        }),
      );


      return response;
    } on DioException catch (e) {
      if (e.response != null) {
      } else {
      }
      rethrow;
    }
  }

  Future<void> actualizarProducto(String id, Map<String, dynamic> data) async {
    await _dio.put('/productos/$id', data: data);
  }

  Future<void> eliminarProducto(String id) async {
    await _dio.delete('/productos/$id');
  }

  Future<String> crearPedido(Pedido pedido) async {
    try {
      final response = await _dio.post('/pedidos', data: _pedidoToBackendPayload(pedido));
      // Intentar extraer el id desde distintas estructuras comÃºnmente usadas por Laravel
      dynamic raw = response.data;
      if (raw is Map && raw.containsKey('data')) {
        final nested = _normalizeMap(raw['data']);
        return nested['id']?.toString() ?? nested['pedido_id']?.toString() ?? '';
      }
      final result = _normalizeMap(raw);
      return result['id']?.toString() ?? result['pedido_id']?.toString() ?? '';
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
      }
      rethrow;
    }
  }

  Future<String> crearPedidoCompleto(
    Pedido pedido,
    List<DetallePedido> detalles,
    Pago pago,
  ) async {
    try {
      final payload = Map<String, dynamic>.from(_pedidoToBackendPayload(pedido))
        ..['subtotal_productos'] = pedido.subtotal
        ..['monto_total'] = pedido.total
        ..['total'] = pedido.total
        ..['tipo_pago'] = pago.tipoPago.value
        ..['id_zona_envio'] = 1
        ..['items'] = detalles
            .map(
              (item) => {
                'id_producto': _toIntValue(item.productoId),
                'producto_nombre': item.productoNombre,
                'precio': item.precioUnitario,
                'cantidad': item.cantidad,
                'subtotal': item.subtotal,
              },
            )
            .toList();


      final response = await _dio.post('/pedidos', data: payload);
      final pedidoId = _extractOrderIdFromResponse(response.data);
      if (pedidoId.isEmpty && response.statusCode == 201) {
        logger.w(
          'Pedido creado con status 201 pero no se encontrÃ³ id en la respuesta',
          error: response.data,
        );
      }
      return pedidoId;
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
      }
      rethrow;
    }
  }

  String _extractOrderIdFromResponse(dynamic raw) {
    if (raw is Map) {
      final normalized = _normalizeMap(raw);
      if (normalized.containsKey('data')) {
        final nested = _normalizeMap(normalized['data']);
        return nested['pedido_id']?.toString() ?? nested['id']?.toString() ?? nested['order_id']?.toString() ?? nested['id_pedido']?.toString() ?? '';
      }
      if (normalized.containsKey('payload') && normalized['payload'] is Map) {
        final payloadData = _normalizeMap(normalized['payload']);
        if (payloadData.containsKey('data')) {
          final nested = _normalizeMap(payloadData['data']);
          return nested['pedido_id']?.toString() ?? nested['id']?.toString() ?? nested['order_id']?.toString() ?? nested['id_pedido']?.toString() ?? '';
        }
      }
      return normalized['pedido_id']?.toString() ?? normalized['id']?.toString() ?? normalized['order_id']?.toString() ?? normalized['id_pedido']?.toString() ?? '';
    }
    return raw?.toString() ?? '';
  }

  Future<void> agregarDetallePedido(String pedidoId, dynamic detalle) async {
    final Map<String, dynamic> payload =
        detalle is DetallePedido ? detalle.toMap() : _normalizeMap(detalle);
    await _dio.post('/pedidos/$pedidoId/detalles', data: payload);
  }

  Future<void> actualizarEstadoPedido(
    String pedidoId,
    EstadoPedido nuevoEstado, {
    String? usuarioId,
    String? usuarioRol,
    EstadoPedido? estadoAnterior,
  }) async {
    final updateData = {
      'estado': nuevoEstado.value,
      if (usuarioId != null) 'usuarioId': usuarioId,
      if (usuarioRol != null) 'usuarioRol': usuarioRol,
      if (estadoAnterior != null) 'estadoAnterior': estadoAnterior.value,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    await _dio.put('/pedidos/$pedidoId/estado', data: updateData);

    if (usuarioId != null && usuarioRol != null && estadoAnterior != null) {
      await _dio.post('/pedidos/$pedidoId/historial_estado', data: {
        'pedidoId': pedidoId,
        'estadoAnterior': estadoAnterior.value,
        'estadoNuevo': nuevoEstado.value,
        'usuarioId': usuarioId,
        'usuarioRol': usuarioRol,
        'fecha': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<Pedido?> obtenerPedido(String pedidoId) async {
    final response = await _dio.get('/pedidos/$pedidoId');
    final raw = _normalizeMap(response.data);
    // Backend returns { success: true, data: { id, estado, ... } } — unwrap data
    final map = (raw['data'] is Map<String, dynamic>)
        ? raw['data'] as Map<String, dynamic>
        : raw;
    if (map.isEmpty) return null;
    return Pedido.fromMap(map, map['id']?.toString() ?? pedidoId);
  }

  Future<List<Pedido>> obtenerPedidosCliente(String clienteId) async {
    final response = await _dio.get('/pedidos', queryParameters: {
      'clienteId': clienteId,
      'orderBy': 'fechaCreacion',
      'order': 'desc',
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Pedido.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<List<Pedido>> obtenerPedidosComercio(String comercianteId) async {
    final response = await _dio.get('/pedidos', queryParameters: {
      'comercianteId': comercianteId,
      'orderBy': 'fechaCreacion',
      'order': 'desc',
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Pedido.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<List<Pedido>> obtenerPedidosRepartidor(String repartidorId) async {
    final response = await _dio.get('/pedidos', queryParameters: {
      'repartidorId': repartidorId,
      'orderBy': 'fechaCreacion',
      'order': 'desc',
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Pedido.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<Map<String, dynamic>?> obtenerComerciante(String uid) async {
    final response = await _dio.get('/comerciantes/$uid');
    final data = _normalizeMap(response.data);
    return data.containsKey('data') ? _normalizeMap(data['data']) : data;
  }

  /// Crea una calificaciÃ³n para un pedido y producto
  /// Retorna: { rating_producto, rating_general, status, message }
  Future<Map<String, dynamic>> crearCalificacion({
    String? idPedido,
    String? idProducto,
    int? estrellasProducto,
    int? estrellasRepartidor,
    String? comentario,
  }) async {
    try {
      final payload = {
        if (idPedido != null && idPedido.isNotEmpty) 'id_pedido': idPedido,
        if (idProducto != null && idProducto.isNotEmpty) 'id_producto': idProducto,
        if (estrellasProducto != null) 'estrellas_producto': estrellasProducto,
        if (estrellasRepartidor != null) 'estrellas_repartidor': estrellasRepartidor,
        if (comentario != null && comentario.isNotEmpty) 'comentario': comentario,
      };

      final response = await _dio.post('/calificaciones', data: payload);
      final raw = _normalizeMap(response.data);
      // Merge top-level (success, message) with nested data key (rating_produto, etc.)
      if (raw.containsKey('data') && raw['data'] is Map) {
        return {...raw, ..._normalizeMap(raw['data'])};
      }
      return raw;
    } on DioException catch (e) {
      logger.e('âŒ Error creating calificacion: ${e.message}');
      if (e.response != null) {
        logger.e('Backend error: ${e.response?.data}');
      }
      rethrow;
    }
  }


  Future<Map<String, dynamic>> calificarRepartidor({
    required String idPedido,
    required int estrellasRepartidor,
    String? comentario,
  }) async {
    try {
      final payload = <String, dynamic>{
        'id_pedido': int.tryParse(idPedido) ?? idPedido,
        'estrellas_repartidor': estrellasRepartidor,
        if (comentario != null && comentario.isNotEmpty) 'comentario': comentario,
      };
      final response = await _dio.post('/calificaciones/repartidor', data: payload);
      return _normalizeMap(response.data);
    } on DioException catch (e) {
      logger.e('Error calificando repartidor: ${e.message}');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getCalificacionesProducto(String idProducto) async {
    try {
      final response = await _dio.get('/calificaciones/producto', queryParameters: {'id_producto': idProducto});
      final raw = _normalizeMap(response.data);
      // Laravel wraps responses in {"data": {...}} — unwrap if present
      if (raw.containsKey('data')) {
        final nested = raw['data'];
        if (nested is Map<String, dynamic>) return nested;
        if (nested is Map) return _normalizeMap(nested);
        // data might be the list itself ({"data": [...]})
        if (nested is List) return {'resenas': nested, 'total': nested.length};
      }
      return raw;
    } on DioException catch (e) {
      logger.e('Error obteniendo calificaciones: ${e.message}');
      rethrow;
    }
  }

  Future<void> actualizarComercianteDetalles(String uid, Map<String, dynamic> data) async {
    await _dio.patch('/comerciantes/$uid', data: data);
  }

  static Future<void> addMerchantAudit(
    String merchantUid,
    String action, {
    String? notes,
  }) async {
    final dio = Dio(BaseOptions(baseUrl: _defaultApiBaseUrl, responseType: ResponseType.json));
    await dio.post('/comerciantes/$merchantUid/audit_logs', data: {
      'action': action,
      if (notes != null) 'notes': notes,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  static Stream<List<Map<String, dynamic>>> merchantAuditLogs(String merchantUid) async* {
    final dio = Dio(BaseOptions(baseUrl: _defaultApiBaseUrl, responseType: ResponseType.json));

    while (true) {
      try {
        final response = await dio.get('/comerciantes/$merchantUid/audit_logs');
        final items = _normalizeList(response.data);
        yield items;
      } catch (_) {
        yield [];
      }
      await Future.delayed(const Duration(seconds: 10));
    }
  }

  // ── Financial audit endpoints ─────────────────────────────────────────────

  /// GET /transacciones/resumen — returns balance, ingresos, egresos totals.
  Future<Map<String, dynamic>> resumenFinanciero() async {
    try {
      final r = await _dio.get('/transacciones/resumen');
      final raw = r.data;
      if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      return {};
    } on DioException catch (e) {
      logger.e('Error obteniendo resumen financiero: ${e.message}');
      rethrow;
    }
  }

  /// GET /merchant/audit — merchant financial audit from completed orders.
  Future<Map<String, dynamic>> merchantAudit({
    String? comercianteId,
    String? estadoLiquidacion,
    int pagina    = 1,
    int porPagina = 15,
  }) async {
    try {
      final params = <String, dynamic>{
        'pagina':     pagina,
        'por_pagina': porPagina,
      };
      if (comercianteId != null) params['comerciante_id'] = comercianteId;
      if (estadoLiquidacion != null) params['estado_liquidacion'] = estadoLiquidacion;

      final r = await _dio.get('/merchant/audit', queryParameters: params);
      final raw = r.data;
      if (raw is Map<String, dynamic>) return raw;
      return {};
    } on DioException catch (e) {
      logger.e('Error obteniendo auditoría del comerciante: ${e.message}');
      rethrow;
    }
  }

  /// GET /transacciones — paginated list with optional filters.
  ///
  /// [tipo]      'ingreso' | 'egreso' | null (all)
  /// [buscar]    text search on concepto_detalle
  /// [pagina]    1-based page number
  /// [porPagina] items per page (default 20)
  Future<Map<String, dynamic>> obtenerTransacciones({
    String? tipo,
    String? buscar,
    int pagina    = 1,
    int porPagina = 20,
  }) async {
    try {
      final params = <String, dynamic>{
        'pagina':     pagina,
        'por_pagina': porPagina,
      };
      if (tipo != null && tipo.isNotEmpty)     params['tipo']   = tipo;
      if (buscar != null && buscar.isNotEmpty) params['buscar'] = buscar;

      final r = await _dio.get('/transacciones', queryParameters: params);
      final raw = r.data;
      if (raw is Map<String, dynamic>) return raw;
      return {};
    } on DioException catch (e) {
      logger.e('Error obteniendo transacciones: ${e.message}');
      rethrow;
    }
  }
}
