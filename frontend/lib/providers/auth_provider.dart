import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import 'cart_provider.dart';

class AppAuthProvider with ChangeNotifier {
  final ApiService _api = ApiService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Map<String, dynamic>? _currentUserData;
  bool _isLoading = false;
  String? _errorMessage;
  String? _authToken;
  String? _userId;

  Map<String, dynamic>? get currentUserData => _currentUserData;
  Map<String, dynamic>? get currentUser => _currentUserData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _authToken != null && _userId != null;
  bool get hasProfile => _currentUserData != null;
  String? get userId => _userId;
  String? get userRole {
    final data = _currentUserData;
    if (data == null) return null;
    return data['rol']?.toString() ?? data['user']?['rol']?.toString();
  }

  String? get userProfile => userRole;
  String? get token => _authToken;
  bool get isMerchant => userRole == 'comerciante';
  bool get isDelivery => userRole == 'repartidor';
  bool get isClient => userRole == 'cliente';

  AppAuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    _isLoading = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    _authToken = await _secureStorage.read(key: 'auth_token');
    _userId = prefs.getString('user_id');
    // Si hay un token guardado, configÃºralo en el ApiService
    if (_authToken != null) {
      _api.setAuthToken(_authToken!);
    }
    final storedProfile = prefs.getString('user_profile');

    // Si hay un perfil almacenado localmente, Ãºsalo como fallback inmediato
    if (storedProfile != null) {
      try {
        _currentUserData = Map<String, dynamic>.from(jsonDecode(storedProfile));
      } catch (_) {
        _currentUserData = null;
      }
    }

    // Si tenemos token y userId, pedir al backend el perfil actual para validar el token
    // y obtener el rol actualizado desde el servidor (evita confiar solo en datos locales).
    if (_authToken != null && _userId != null) {
      try {
        await _loadCurrentUserData(_userId!);
      } catch (_) {
        // Si falla la recarga (token invÃ¡lido/expirado), limpiar credenciales.
        await _clearAuthData();
        _authToken = null;
        _userId = null;
        _currentUserData = null;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveAuthData(String token, String uid, Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await _secureStorage.write(key: 'auth_token', value: token);
    await prefs.setString('user_id', uid);
    await prefs.setString('user_profile', jsonEncode(profile));
  }

  Future<void> _clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await _secureStorage.delete(key: 'auth_token');
    await prefs.remove('user_id');
    await prefs.remove('user_profile');
  }

  Future<void> _loadCurrentUserData(String uid) async {
    _errorMessage = null;
    try {
      final data = await _api.obtenerUsuario(uid);
      if (data != null && data.isNotEmpty) {
        // Normaliza los datos del usuario extrayendo relaciones anidadas
        _currentUserData = _normalizeUserProfile(data);
      } else {
        _currentUserData = null;
        _errorMessage = 'Perfil de usuario no encontrado.';
      }
    } catch (e) {
      _currentUserData = null;
      _errorMessage = 'Error al cargar perfil: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reloadProfile() async {
    if (_userId == null) return;
    await _loadCurrentUserData(_userId!);
  }

  Future<bool> tryAutoLogin() async {
    await _initializeAuth();
    return isAuthenticated;
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _api.login(email, password);
      
      // DEBUG: Loguea la respuesta completa
      
      final token = result?['access_token']?.toString() ?? result?['token']?.toString();
      final uid = result?['user']?['id']?.toString() ??
          result?['userId']?.toString() ??
          result?['uid']?.toString();
      
      // Normaliza los datos del usuario extrayendo relaciones anidadas
      final profile = _normalizeUserProfile(result);


      if (token == null || uid == null || profile.isEmpty) {
        _errorMessage = 'No se pudo iniciar sesiÃ³n. Token: $token, UID: $uid, Profile empty: ${profile.isEmpty}';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _authToken = token;
      _userId = uid;
      // 1) PRIMERO: configurar token en ApiService para que cualquier llamada
      //    que se dispare por la actualizaciÃ³n del provider incluya Authorization
      _api.setAuthToken(token);
      // 2) SEGUNDO: actualizar datos del usuario en el provider
      _currentUserData = profile;
      _isLoading = false;
      notifyListeners();
      // Persist credentials in background to avoid Web storage race conditions
      _saveAuthData(token, uid, profile).catchError((e) {});
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Normaliza los datos del usuario extrayendo relaciones anidadas
  /// El backend devuelve: { access_token, user: { id, email, cliente: {...}, comerciante: {...} } }
  /// Esta funciÃ³n extrae los datos del cliente/comerciante/repartidor al nivel raÃ­z
  Map<String, dynamic> _normalizeUserProfile(Map<String, dynamic>? profile) {
    if (profile == null) return {};

    final normalized = Map<String, dynamic>.from(profile);

    // Si hay un objeto 'user' anidado (respuesta de login), extraer sus datos
    if (profile['user'] is Map) {
      final user = Map<String, dynamic>.from(profile['user'] as Map);
      normalized.addAll(user);
    }

    // Extraer datos de cliente/comerciante/repartidor al nivel raíz
    // Pueden estar dentro de 'user' (ya copiado arriba) o directamente en profile
    void extractRole(String key) {
      if (normalized[key] is Map) {
        final roleData = Map<String, dynamic>.from(normalized[key] as Map);
        // Mapear snake_case a camelCase para campos comunes
        if (roleData.containsKey('razon_social')) {
          roleData['razonSocial'] = roleData['razon_social'];
        }
        if (roleData.containsKey('foto_perfil_url')) {
          roleData['fotoPerfil'] = roleData['foto_perfil_url'];
        }
        if (roleData.containsKey('rating_promedio')) {
          roleData['ratingPromedio'] = roleData['rating_promedio'];
        }
        if (roleData.containsKey('total_calificaciones')) {
          roleData['totalCalificaciones'] = roleData['total_calificaciones'];
        }
        if (roleData.containsKey('tipo') && !roleData.containsKey('tipoVehiculo')) {
          roleData['tipoVehiculo'] = roleData['tipo'];
        }
        if (roleData.containsKey('placa') && !roleData.containsKey('placaVehiculo')) {
          roleData['placaVehiculo'] = roleData['placa'];
        }
        normalized.addAll(roleData);
      }
    }

    extractRole('cliente');
    extractRole('comerciante');
    extractRole('repartidor');

    // Asegurar campo 'nombre' desde 'name' si no existe
    if (!normalized.containsKey('nombre') && normalized.containsKey('name')) {
      normalized['nombre'] = normalized['name'];
    }

    // Asegurar 'id'
    if (!normalized.containsKey('id') && profile.containsKey('user') &&
        (profile['user'] as Map?)?.containsKey('id') == true) {
      normalized['id'] = profile['user']['id'];
    }

    // Detectar rol
    if (!normalized.containsKey('rol')) {
      if (normalized['repartidor'] is Map) {
        normalized['rol'] = 'repartidor';
      } else if (normalized['comerciante'] is Map) {
        normalized['rol'] = 'comerciante';
      } else {
        normalized['rol'] = 'cliente';
      }
    }

    return normalized;
  }

  Future<bool> register({
    required String email,
    required String password,
    required UserRole rol,
    required String telefono,
    String? nombre,
    String? businessName,
    String? ruc,
    String? razonSocial,
    String? placaVehiculo,
    String? numeroLicencia,
    String? tipoVehiculo,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profileName = nombre ?? businessName ?? email.split('@')[0];
      final result = await _api.register(
        email: email,
        password: password,
        rol: rol.value,
        telefono: telefono,
        nombre: profileName,
        businessName: businessName,
        ruc: ruc,
        razonSocial: razonSocial,
        placaVehiculo: placaVehiculo,
        numeroLicencia: numeroLicencia,
        tipoVehiculo: tipoVehiculo,
      );

      if (result == null || result.isEmpty) {
        _errorMessage = 'No se pudo crear la cuenta. Verifica la configuraciÃ³n del backend.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final token = result['access_token']?.toString() ?? result['token']?.toString();
      final uid = result['user']?['id']?.toString() ??
          result['userId']?.toString() ??
          result['uid']?.toString();
      
      // Normaliza los datos del usuario
      final profile = _normalizeUserProfile(result);

      _authToken = token;
      _userId = uid;
      // 1) PRIMERO: configurar token en ApiService
      if (token != null) {
        _api.setAuthToken(token);
      }
      // 2) SEGUNDO: actualizar perfil en provider
      _currentUserData = profile;
      if (uid != null && token != null) {
        // Persist in background so UI updates immediately (fixes Web timing issues)
        _saveAuthData(token, uid, profile).catchError((e) {});
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> upgradeAccount({
    required UserRole nuevoRol,
    String? businessName,
    String? ruc,
    String? razonSocial,
    String? placaVehiculo,
    String? numeroLicencia,
    String? tipoVehiculo,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uid = userId;
      if (uid == null) throw Exception('Usuario no autenticado');

      final data = <String, dynamic>{
        'rol': nuevoRol.value,
        'estado': 'verificando',
        if (businessName != null) 'nombreNegocio': businessName,
        if (ruc != null) 'ruc': ruc,
        if (razonSocial != null) 'razonSocial': razonSocial,
        if (placaVehiculo != null) 'placaVehiculo': placaVehiculo,
        if (numeroLicencia != null) 'numeroLicencia': numeroLicencia,
        if (tipoVehiculo != null) 'tipoVehiculo': tipoVehiculo,
      };

      final success = await _api.upgradeAccount(uid, data);
      if (!success) {
        _errorMessage = 'No se pudo actualizar el rol del usuario.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      await _loadCurrentUserData(uid);
      return true;
    } catch (e) {
      _errorMessage = 'Error en upgrade: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createTestUserAndLogin({
    required String email,
    required String password,
    UserRole rol = UserRole.cliente,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loggedIn = await login(email: email, password: password);
      if (loggedIn) {
        return true;
      }

      final registered = await register(
        email: email,
        password: password,
        rol: rol,
        telefono: '',
        nombre: email.split('@')[0],
      );
      if (!registered) {
        return false;
      }
      return await login(email: email, password: password);
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    String? nombre,
    String? telefono,
    String? fotoPerfil,
    String? direccion,
    String? tipoVehiculo,
    String? placa,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uid = userId;
      if (uid == null) throw Exception('Usuario no autenticado');

      // Obtener datos actuales para preservar los que no se modifican
      final currentData = _currentUserData ?? {};
      final currentEmail = currentData['email'] ?? '';
      final currentNombre = currentData['nombre'] ?? '';
      final currentTelefono = currentData['telefono'] ?? '';
      final currentDireccion = currentData['direccion'] ?? '';

      // Armar el payload con TODOS los campos (nuevos + preservados)
      // para evitar que Laravel ignore lo que falta
      final data = <String, dynamic>{
        // Campos para tabla 'users'
        'name': nombre ?? currentNombre,
        'email': currentEmail,
        
        // Campos para tabla 'clientes' (lo que Laravel espera con isset)
        'nombre': nombre ?? currentNombre,
        'telefono': telefono ?? currentTelefono,
        'direccion': direccion ?? currentDireccion,
        
        // Campos opcionales
        if (fotoPerfil != null) 'fotoPerfil': fotoPerfil,
        if (tipoVehiculo != null) 'tipo': tipoVehiculo,
        if (placa != null) 'placa': placa,
      };

      final result = await _api.updateUserProfile(uid, data);
      if (result == null || result.isEmpty) {
        throw Exception('No se pudo actualizar el perfil.');
      }
      
      _currentUserData = _normalizeUserProfile(result);
      await _saveAuthData(_authToken ?? '', uid, _currentUserData!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar perfil: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout(BuildContext context) async {
    try {
      Provider.of<CartProvider>(context, listen: false).clearCart();
    } catch (_) {
      // Si el CartProvider no estÃ¡ disponible, seguimos con el logout normal.
    }

    await _clearAuthData();
    _authToken = null;
    _userId = null;
    _currentUserData = null;
    _api.clearAuthToken();
    notifyListeners();
  }

  String _parseAuthError(dynamic error) {
    if (error is DioException) {
      if (error.response != null) {
        final status = error.response?.statusCode;
        final data = error.response?.data;

        if (data is Map<String, dynamic>) {
          if (data.containsKey('message') && data['message'] is String) {
            final message = data['message'] as String;
            if (status == 401 || status == 403) {
              return message.isNotEmpty ? message : 'Usuario o contraseÃ±a incorrectos.';
            }
            return message;
          }

          if (data.containsKey('errors') && data['errors'] is Map<String, dynamic>) {
            final errors = Map<String, dynamic>.from(data['errors']);
            final flattened = errors.values
                .expand((value) => value is List ? value.map((item) => item.toString()) : [value.toString()])
                .join(' ');
            if (flattened.isNotEmpty) {
              return flattened;
            }
          }
        }

        if (status == 401) {
          return 'Usuario o contraseÃ±a incorrectos.';
        }
        if (status == 403) {
          return 'Acceso denegado. Revisa tus credenciales';
        }
        if (status == 404) {
          return 'Usuario no encontrado.';
        }
        if (status == 422) {
          return 'Datos invÃ¡lidos. Revisa el email y la contraseÃ±a.';
        }

        if (data != null) {
          return data.toString();
        }
        return 'Error de autenticaciÃ³n en el servidor.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Error de conexiÃ³n. Verifica tu red.';
      }
    }

    final message = error.toString();
    if (message.contains('403')) {
      return 'Acceso denegado.';
    }
    if (message.contains('401')) {
      return 'Usuario o contraseÃ±a incorrectos.';
    }
    return 'Error de autenticaciÃ³n: $message';
  }
}
