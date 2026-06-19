import 'package:flutter/material.dart';
import '../models/producto_model.dart';
import '../models/categoria_model.dart';
import '../models/negocio_model.dart';
import '../services/api_service.dart';

class ProductProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Producto> _productos = [];
  List<Categoria> _categorias = [];
  List<Producto> _productosFiltrados = [];
  List<Producto> _catalogoGeneral = [];
  List<NegocioModel> _negocios = [];
  List<Producto> _productosRecomendados = [];
  int? _categoriaSeleccionadaId;
  String _busquedaTienda = '';

  int _activeLoads = 0;
  bool _isLoadingCatalogo = false;
  bool _cargandoCategorias = false;
  bool _cargandoProductos = false;
  bool _cargandoBusqueda = false;
  bool _cargandoNegocios = false;
  bool _cargandoRecomendados = false;

  String? _errorMessage;
  String? _errorCategorias;
  String? _errorProductos;
  String? _errorBusqueda;
  String? _errorCatalogo;
  String? _errorNegocios;
  String? _errorRecomendados;

  List<Producto> get productos => _productos;
  List<Categoria> get categorias => _categorias;
  List<Producto> get productosFiltrados => _productosFiltrados;
  List<Producto> get catalogoGeneral => _catalogoGeneral;
  List<NegocioModel> get negocios => _negocios;
  List<Producto> get productosRecomendados => _productosRecomendados;
  int? get categoriaSeleccionadaId => _categoriaSeleccionadaId;

  bool get isLoading => _activeLoads > 0;
  bool get isLoadingCatalogo => _isLoadingCatalogo;
  bool get cargandoCategorias => _cargandoCategorias;
  bool get cargandoProductos => _cargandoProductos;
  bool get cargandoBusqueda => _cargandoBusqueda;
  bool get cargandoNegocios => _cargandoNegocios;
  bool get cargandoRecomendados => _cargandoRecomendados;

  String? get errorMessage => _errorMessage;
  String? get errorCategorias => _errorCategorias;
  String? get errorProductos => _errorProductos;
  String? get errorBusqueda => _errorBusqueda;
  String? get errorCatalogo => _errorCatalogo;
  String? get errorNegocios => _errorNegocios;
  String? get errorRecomendados => _errorRecomendados;

  List<NegocioModel> get negociosFiltrados {
    var lista = _negocios;
    if (_busquedaTienda.isNotEmpty) {
      final q = _busquedaTienda.toLowerCase();
      lista = lista
          .where((n) => n.nombreNegocio.toLowerCase().contains(q) ||
              (n.descripcion ?? '').toLowerCase().contains(q))
          .toList();
    }
    if (_categoriaSeleccionadaId != null) {
      lista = lista
          .where((n) => n.categoriasIds.contains(_categoriaSeleccionadaId!))
          .toList();
    }
    return lista;
  }

  void filtrarNegocios(String query) {
    _busquedaTienda = query;
    notifyListeners();
  }

  void _incrementActiveLoads() {
    _activeLoads += 1;
  }

  void _decrementActiveLoads() {
    _activeLoads = (_activeLoads - 1).clamp(0, 999999).toInt();
  }

  Future<void> cargarHomeData() async {
    await Future.wait([
      cargarCategorias(),
      cargarNegocios(),
      cargarProductosRecomendados(categoriaId: _categoriaSeleccionadaId),
    ]);
  }

  Future<void> cargarCategorias() async {
    if (_cargandoCategorias) return;

    _cargandoCategorias = true;
    _errorCategorias = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _categorias = await _apiService.obtenerCategorias();
      _errorCategorias = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar categorías: $e');
      _categorias = [];
      _errorCategorias = 'No se pudieron cargar las categorías. Revisa la conexión o el backend.';
    } finally {
      _cargandoCategorias = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  Future<void> cargarNegocios() async {
    if (_cargandoNegocios) return;

    _cargandoNegocios = true;
    _errorNegocios = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      final response = await _apiService.dio.get('/comerciantes');
      final rawData = response.data;
      final dynamic listData = rawData is Map<String, dynamic> && rawData.containsKey('data')
          ? rawData['data']
          : rawData;
      final items = listData is List
          ? List<Map<String, dynamic>>.from(listData)
          : <Map<String, dynamic>>[];
      _negocios = items
          .map((item) => NegocioModel.fromMap(item, item['id']?.toString() ?? item['uid']?.toString() ?? ''))
          .toList();
      _errorNegocios = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar negocios: $e');
      _negocios = [];
      _errorNegocios = 'No se pudieron cargar los comercios. Intenta nuevamente más tarde.';
    } finally {
      _cargandoNegocios = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  Future<void> seleccionarCategoria(int? categoriaId) async {
    if (_categoriaSeleccionadaId == categoriaId) return;
    _categoriaSeleccionadaId = categoriaId;
    notifyListeners();
    await cargarProductosRecomendados(categoriaId: categoriaId);
  }

  Future<void> cargarProductosRecomendados({int? categoriaId}) async {
    if (_cargandoRecomendados) return;

    _cargandoRecomendados = true;
    _errorRecomendados = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _productosRecomendados = await _apiService.obtenerCatalogoPublico(idCategoria: categoriaId);
      _errorRecomendados = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar productos recomendados: $e');
      _productosRecomendados = [];
      _errorRecomendados = 'No se pudieron cargar los productos recomendados.';
    } finally {
      _cargandoRecomendados = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  Future<void> cargarProductosPorCategoria(String categoriaId) async {
    if (_cargandoProductos) return;

    _cargandoProductos = true;
    _errorProductos = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _productos = await _apiService.obtenerProductosPorCategoria(categoriaId);
      _productosFiltrados = _productos;
      _catalogoGeneral = [];
      _errorProductos = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar productos por categoría: $e');
      _productos = [];
      _productosFiltrados = [];
      _catalogoGeneral = [];
      _errorProductos = 'No se pudieron cargar los productos de esta categoría.';
    } finally {
      _cargandoProductos = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  Future<void> cargarProductosPorComercio(String comercianteId) async {
    if (_cargandoProductos) return;

    _cargandoProductos = true;
    _errorProductos = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _productos = await _apiService.obtenerProductosPorComercio(comercianteId);
      _productosFiltrados = _productos;
      _errorProductos = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar productos del comercio: $e');
      _productos = [];
      _productosFiltrados = [];
      _errorProductos = 'No se pudieron cargar los productos del comercio seleccionado.';
    } finally {
      _cargandoProductos = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  void filtrarProductos(String query) {
    if (query.isEmpty) {
      _productosFiltrados = _productos;
    } else {
      _productosFiltrados = _productos
          .where((producto) =>
              producto.nombre.toLowerCase().contains(query.toLowerCase()) ||
              (producto.descripcion?.toLowerCase().contains(query.toLowerCase()) ?? false))
          .toList();
    }
    notifyListeners();
  }

  Future<void> buscarProductos(String query, {String? categoryId}) async {
    if (_cargandoBusqueda) return;

    _cargandoBusqueda = true;
    _errorBusqueda = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _productosFiltrados = await _apiService.buscarProductos(query, categoryId: categoryId);
      _catalogoGeneral = [];
      _errorBusqueda = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al buscar productos: $e');
      _productosFiltrados = [];
      _catalogoGeneral = [];
      _errorBusqueda = 'No se pudo buscar productos. Intenta nuevamente.';
    } finally {
      _cargandoBusqueda = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  void clearSearchResults() {
    _productosFiltrados = [];
    _catalogoGeneral = [];
    _errorBusqueda = null;
    _errorCatalogo = null;
    notifyListeners();
  }

  Future<void> fetchGlobalCatalog({String buscar = '', int? idCategoria}) async {
    if (_isLoadingCatalogo) return;

    _isLoadingCatalogo = true;
    _errorCatalogo = null;
    _incrementActiveLoads();
    notifyListeners();

    try {
      _catalogoGeneral = await _apiService.obtenerCatalogoPublico(idCategoria: idCategoria, buscar: buscar);
      _errorCatalogo = null;
    } catch (e) {
      debugPrint('❌ Error en ProductProvider al cargar catálogo global: $e');
      _catalogoGeneral = [];
      _errorCatalogo = 'No se pudo cargar el catálogo. Revisa tu conexión o intenta de nuevo.';
    } finally {
      _isLoadingCatalogo = false;
      _decrementActiveLoads();
      notifyListeners();
    }
  }

  Future<void> crearCalificacion({
    String? idPedido,
    required Producto producto,
    required int estrellasProducto,
    int? estrellasRepartidor,
    required String comentario,
  }) async {
    try {
      final result = await _apiService.crearCalificacion(
        idPedido: idPedido,
        idProducto: producto.id,
        estrellasProducto: estrellasProducto,
        estrellasRepartidor: estrellasRepartidor,
        comentario: comentario,
      );

      // Always update locally — don't depend on response shape
      final existingCount = producto.numeroResenas ?? 0;
      final currentRating = producto.rating ?? 0.0;
      final updatedCount = existingCount + 1;

      // Prefer the API-returned average; fall back to local weighted average
      final apiRating = result['rating_producto']
          ?? (result['data'] is Map ? (result['data'] as Map)['rating_producto'] : null);
      final newRating = apiRating != null
          ? (apiRating as num).toDouble()
          : ((currentRating * existingCount) + estrellasProducto) / updatedCount;

      final updatedProduct = producto.copyWith(
        rating: newRating,
        numeroResenas: updatedCount,
      );
      _actualizarProductoEnListas(updatedProduct);
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error al crear calificación: $e');
      rethrow;
    }
  }

  Future<void> actualizarRatingProducto(Producto producto, int estrellas) async {
    final existingCount = producto.numeroResenas ?? 0;
    final currentRating = producto.rating ?? 0.0;
    final updatedCount = existingCount + 1;
    final updatedRating = ((currentRating * existingCount) + estrellas) / updatedCount;

    final updatedProduct = producto.copyWith(
      rating: updatedRating,
      numeroResenas: updatedCount,
    );

    _actualizarProductoEnListas(updatedProduct);
    notifyListeners();

    try {
      await _apiService.actualizarProducto(producto.id, {
        'rating': updatedRating,
        'numeroResenas': updatedCount,
      });
    } catch (e) {
      debugPrint('❌ Error al actualizar calificación del producto: $e');
    }
  }

  void _replaceProductInList(List<Producto> list, Producto updatedProduct) {
    final index = list.indexWhere((p) => p.id == updatedProduct.id);
    if (index != -1) {
      list[index] = updatedProduct;
    }
  }

  void _actualizarProductoEnListas(Producto updatedProduct) {
    _replaceProductInList(_productos, updatedProduct);
    _replaceProductInList(_productosFiltrados, updatedProduct);
    _replaceProductInList(_catalogoGeneral, updatedProduct);
    _replaceProductInList(_productosRecomendados, updatedProduct);
  }

  Producto? findProductoById(String id) {
    for (final list in [_catalogoGeneral, _productosFiltrados, _productos, _productosRecomendados]) {
      final idx = list.indexWhere((p) => p.id == id);
      if (idx >= 0) return list[idx];
    }
    return null;
  }

  Future<Map<String, dynamic>> getCalificacionesProducto(String idProducto) async {
    return await _apiService.getCalificacionesProducto(idProducto);
  }

  void limpiar() {
    _productos = [];
    _productosFiltrados = [];
    _catalogoGeneral = [];
    _categorias = [];
    _negocios = [];
    _productosRecomendados = [];
    _categoriaSeleccionadaId = null;
    _errorMessage = null;
    _errorCategorias = null;
    _errorProductos = null;
    _errorBusqueda = null;
    _errorCatalogo = null;
    _errorNegocios = null;
    _errorRecomendados = null;
    notifyListeners();
  }
}
