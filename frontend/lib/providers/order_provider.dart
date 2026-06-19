import 'package:flutter/material.dart';
import '../models/pedido_model.dart';
import '../models/detalle_pedido_model.dart';
import '../models/pago_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/api_service.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  List<Pedido> _pedidosCliente = [];
  List<Pedido> _pedidosComercio = [];
  List<Pedido> _pedidosRepartidor = [];
  Pedido? _pedidoSeleccionado;

  bool _cargandoPedidosCliente = false;
  bool _cargandoPedidosComercio = false;
  bool _cargandoPedidosRepartidor = false;
  bool _creandoPedido = false;
  bool _actualizandoEstado = false;

  int _activeLoads = 0;

  String? _errorPedidosCliente;
  String? _errorPedidosComercio;
  String? _errorPedidosRepartidor;
  String? _errorCreacion;
  String? _errorActualizacion;
  String? _errorMessage;

  List<Pedido> get pedidosCliente => _pedidosCliente;
  List<Pedido> get pedidosComercio => _pedidosComercio;
  List<Pedido> get pedidosRepartidor => _pedidosRepartidor;
  Pedido? get pedidoSeleccionado => _pedidoSeleccionado;

  bool get cargandoPedidosCliente => _cargandoPedidosCliente;
  bool get cargandoPedidosComercio => _cargandoPedidosComercio;
  bool get cargandoPedidosRepartidor => _cargandoPedidosRepartidor;
  bool get creandoPedido => _creandoPedido;
  bool get actualizandoEstado => _actualizandoEstado;

  bool get isLoading => _activeLoads > 0;

  String? get errorPedidosCliente => _errorPedidosCliente;
  String? get errorPedidosComercio => _errorPedidosComercio;
  String? get errorPedidosRepartidor => _errorPedidosRepartidor;
  String? get errorCreacion => _errorCreacion;
  String? get errorActualizacion => _errorActualizacion;
  String? get errorMessage => _errorMessage;

  void _incrementLoad() {
    _activeLoads++;
    notifyListeners();
  }

  void _decrementLoad() {
    if (_activeLoads > 0) {
      _activeLoads--;
      notifyListeners();
    }
  }

  Future<void> cargarPedidosCliente(String clienteId) async {
    if (_cargandoPedidosCliente) return;

    _cargandoPedidosCliente = true;
    _errorPedidosCliente = null;
    _errorMessage = null;
    _incrementLoad();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) {
        _apiService.setAuthToken(token);
      }

      _pedidosCliente = await _apiService.obtenerPedidosCliente(clienteId);
      _errorPedidosCliente = null;
    } catch (e) {
      _errorPedidosCliente = e.toString();
      _errorMessage = e.toString();
    } finally {
      _cargandoPedidosCliente = false;
      _decrementLoad();
    }
  }

  Future<void> cargarPedidosComercio(String comercianteId) async {
    if (_cargandoPedidosComercio) return;

    _cargandoPedidosComercio = true;
    _errorPedidosComercio = null;
    _errorMessage = null;
    _incrementLoad();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) _apiService.setAuthToken(token);

      _pedidosComercio = await _apiService.obtenerPedidosComercio(comercianteId);
      _errorPedidosComercio = null;
    } catch (e) {
      _errorPedidosComercio = e.toString();
      _errorMessage = e.toString();
    } finally {
      _cargandoPedidosComercio = false;
      _decrementLoad();
    }
  }

  Future<void> cargarPedidosRepartidor(String repartidorId) async {
    if (_cargandoPedidosRepartidor) return;

    _cargandoPedidosRepartidor = true;
    _errorPedidosRepartidor = null;
    _errorMessage = null;
    _incrementLoad();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) _apiService.setAuthToken(token);

      _pedidosRepartidor = await _apiService.obtenerPedidosRepartidor(repartidorId);
      _errorPedidosRepartidor = null;
    } catch (e) {
      _errorPedidosRepartidor = e.toString();
      _errorMessage = e.toString();
    } finally {
      _cargandoPedidosRepartidor = false;
      _decrementLoad();
    }
  }

  Future<String?> crearPedido(Pedido pedido) async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) {
        _apiService.setAuthToken(token);
      }
      return await _apiService.crearPedido(pedido);
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    }
  }

  Future<String?> crearPedidoCompleto(Pedido pedido, List<DetallePedido> detalles, Pago pago) async {
    if (_creandoPedido) return null;

    _creandoPedido = true;
    _errorCreacion = null;
    _errorMessage = null;
    _incrementLoad();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) {
        _apiService.setAuthToken(token);
      }
      final String? pedidoId = await _apiService.crearPedidoCompleto(pedido, detalles, pago);
      if (pedidoId != null && pedidoId.isNotEmpty) {
        final Pedido pedidoCreado = pedido.copyWith(id: pedidoId);
        _pedidosCliente.insert(0, pedidoCreado);
        notifyListeners();
      }
      return pedidoId;
    } catch (e) {
      _errorCreacion = e.toString();
      _errorMessage = e.toString();
      return null;
    } finally {
      _creandoPedido = false;
      _decrementLoad();
    }
  }

  Future<void> actualizarEstadoPedido(String pedidoId, EstadoPedido nuevoEstado, {String? usuarioId, String? usuarioRol, EstadoPedido? estadoAnterior}) async {
    if (_actualizandoEstado) return;

    _actualizandoEstado = true;
    _errorActualizacion = null;
    _errorMessage = null;
    _incrementLoad();

    try {
      await _apiService.actualizarEstadoPedido(
        pedidoId,
        nuevoEstado,
        usuarioId: usuarioId,
        usuarioRol: usuarioRol,
        estadoAnterior: estadoAnterior,
      );
      _actualizarEstadoLocal(pedidoId, nuevoEstado);
    } catch (e) {
      _errorActualizacion = e.toString();
      _errorMessage = e.toString();
    } finally {
      _actualizandoEstado = false;
      _decrementLoad();
      notifyListeners();
    }
  }

  void _actualizarEstadoLocal(String pedidoId, EstadoPedido nuevoEstado) {
    _actualizarEnLista(_pedidosCliente, pedidoId, nuevoEstado);
    _actualizarEnLista(_pedidosComercio, pedidoId, nuevoEstado);
    _actualizarEnLista(_pedidosRepartidor, pedidoId, nuevoEstado);
  }

  void _actualizarEnLista(List<Pedido> lista, String pedidoId, EstadoPedido nuevoEstado) {
    final index = lista.indexWhere((p) => p.id == pedidoId);
    if (index >= 0) {
      lista[index] = lista[index].copyWith(estado: nuevoEstado);
    }
  }

  Future<Pedido?> obtenerPedidoDetalles(String pedidoId) async {
    try {
      _pedidoSeleccionado = await _apiService.obtenerPedido(pedidoId);
      notifyListeners();
      return _pedidoSeleccionado;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    }
  }

  /// Califica un pedido y retorna los ratings del producto
  /// Retorna: { rating_producto, rating_general } o null si hay error
  Future<Map<String, dynamic>?> calificarPedido({
    required String pedidoId,
    String? productoId,
    int? estrellasProducto,
    int? estrellasRepartidor,
    String? comentario,
  }) async {
    _errorMessage = null;
    try {
      _incrementLoad();
      notifyListeners();

      final response = await _apiService.crearCalificacion(
        idPedido: pedidoId,
        idProducto: productoId,
        estrellasProducto: estrellasProducto,
        estrellasRepartidor: estrellasRepartidor,
        comentario: comentario,
      );

      final ratingProducto = response['rating_producto'];
      final ratingGeneral = response['rating_general'];

      debugPrint('✅ Calificación exitosa:');
      debugPrint('   - rating_producto: $ratingProducto');
      debugPrint('   - rating_general: $ratingGeneral');

      _decrementLoad();
      notifyListeners();

      return {
        'rating_producto': ratingProducto,
        'rating_general': ratingGeneral,
      };
    } catch (e) {
      _errorMessage = 'Error al calificar: ${e.toString()}';
      debugPrint('❌ Error en calificarPedido: $_errorMessage');
      _decrementLoad();
      notifyListeners();
      return null;
    }
  }

  Future<Map<String, dynamic>?> calificarRepartidorDelPedido({
    required String pedidoId,
    required int estrellasRepartidor,
    String? comentario,
  }) async {
    _errorMessage = null;
    try {
      _incrementLoad();
      notifyListeners();
      final response = await _apiService.calificarRepartidor(
        idPedido: pedidoId,
        estrellasRepartidor: estrellasRepartidor,
        comentario: comentario,
      );
      _decrementLoad();
      notifyListeners();
      return response;
    } catch (e) {
      _errorMessage = 'Error al calificar repartidor: ${e.toString()}';
      _decrementLoad();
      notifyListeners();
      return null;
    }
  }

  void limpiar() {
    _pedidosCliente = [];
    _pedidosComercio = [];
    _pedidosRepartidor = [];
    _pedidoSeleccionado = null;
    _errorMessage = null;
    notifyListeners();
  }
}
