import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart' as dio_file;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/api_service.dart';

class ProductsProvider with ChangeNotifier {
  final ApiService _api = ApiService(); // Usamos el Singleton compartido
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  List _misProductos = [];
  bool _isLoading = false;

  List get misProductos => _misProductos;
  bool get isLoading => _isLoading;

  /// RF03: Obtener todos los productos del comerciante autenticado
  Future<void> fetchMyProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) _api.setAuthToken(token);

      final response = await _api.dio.get('/productos');

      if (response.statusCode == 200 && response.data['success'] == true) {
        _misProductos = response.data['data'];
      }
    } catch (e) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// RF03: Crear un producto nuevo con soporte para imagen (Web y MÃ³vil)
  Future<String?> createProduct({
    required int idCategoria,
    required String nombre,
    required String descripcion,
    required double precio,
    required int stock,
    required String token,
    int enOferta = 0,
    double? precioOferta,
    File? imagenSeleccionada,
    Uint8List? webImageBytes, // ðŸ‘ˆ NUEVO: Recibe los bytes para la Web
    String? imageName,        // ðŸ‘ˆ NUEVO: Nombre del archivo para la Web
  }) async {
    try {
      String? imagenBase64;
      String? mimeType;

      // ðŸ“¸ Encodifica la imagen a Base64 y determina el mime type
      if (webImageBytes != null && imageName != null) {
        imagenBase64 = base64Encode(webImageBytes);
        mimeType = imageName.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      } else if (imagenSeleccionada != null) {
        final bytes = await imagenSeleccionada.readAsBytes();
        imagenBase64 = base64Encode(bytes);
        final lowerPath = imagenSeleccionada.path.toLowerCase();
        if (lowerPath.endsWith('.png')) {
          mimeType = 'image/png';
        } else if (lowerPath.endsWith('.gif')) {
          mimeType = 'image/gif';
        } else {
          mimeType = 'image/jpeg';
        }
      }

      final payload = <String, dynamic>{
        'id_categoria': idCategoria,
        'nombre': nombre,
        'descripcion': descripcion,
        'precio': precio,
        'stock': stock,
        'en_oferta': enOferta,
        if (precioOferta != null) 'precio_oferta': precioOferta,
      };

      if (imagenBase64 != null && mimeType != null) {
        payload['imagen'] = 'data:$mimeType;base64,$imagenBase64';
      }

      // Si el token no llega por parÃ¡metro, intentamos rescatarlo del storage.
      String? authToken = token.isNotEmpty ? token : await _secureStorage.read(key: 'auth_token');
      if (authToken == null) {
        return 'No se encontrÃ³ token de autenticaciÃ³n. Vuelve a iniciar sesiÃ³n.';
      }

      _api.setAuthToken(authToken);


      final response = await _api.dio.post(
        '/productos',
        data: payload,
        options: dio_file.Options(
          validateStatus: (_) => true,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $authToken',
          },
        ),
      );


      if (response.statusCode == 201 && response.data['success'] == true) {
        _misProductos.add(response.data['data']);
        notifyListeners();
        return null;
      }

      final errorCause = response.data is Map && response.data.containsKey('message')
          ? response.data['message']
          : response.data;
      final errorMessage = 'Error al crear producto: status=${response.statusCode}, causa=$errorCause';
      return errorMessage;
    } catch (e) {
      if (e is dio_file.DioException) {
        return 'Error al crear producto: ${e.response?.statusCode} - ${e.response?.data ?? e.message}';
      } else {
        return 'Error al crear producto: $e';
      }
    }
  }

  void addLocalProduct(Map<String, dynamic> producto) {
    _misProductos.add(producto);
    notifyListeners();
  }

  /// RF03: Actualizar un producto existente en el backend
  Future<bool> updateProduct({
    required int id,
    required int idCategoria,
    required String nombre,
    required String descripcion,
    required double precio,
    required int stock,
    required int enOferta,
    double? precioOferta,
  }) async {
    try {
      // Para una actualizaciÃ³n limpia de datos, mandamos el JSON plano al endpoint PUT
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) _api.setAuthToken(token);

      final response = await _api.dio.put(
        '/productos/$id',
        data: {
          'id_categoria': idCategoria,
          'nombre': nombre,
          'descripcion': descripcion,
          'precio': precio,
          'stock': stock,
          'en_oferta': enOferta,
          if (precioOferta != null) 'precio_oferta': precioOferta,
        },
        options: dio_file.Options(
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        // Buscamos el producto en nuestra lista local y lo actualizamos para refrescar la UI
        final index = _misProductos.indexWhere((p) => p['id'] == id);
        if (index != -1) {
          _misProductos[index] = response.data['data'];
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// RF03: Eliminar un producto
  Future<bool> deleteProduct(int id) async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) _api.setAuthToken(token);

      final response = await _api.dio.delete(
        '/productos/$id',
        options: dio_file.Options(
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        _misProductos.removeWhere((p) => p['id'] == id);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
