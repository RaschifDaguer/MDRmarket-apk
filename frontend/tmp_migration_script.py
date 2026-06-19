from pathlib import Path

root = Path(__file__).parent

files = {
    'pubspec.yaml': '''name: mdrmarket
description: "A new Flutter project."
publish_to: 'none'

version: 1.0.0+1

environment:
  sdk: ^3.11.5

dependencies:
  flutter:
    sdk: flutter

  cupertino_icons: ^1.0.8

  provider: ^6.1.2
  geolocator: ^14.0.2
  google_maps_flutter: ^2.6.2
  dio: ^5.4.1
  intl: ^0.20.2
  uuid: ^4.0.0
  timeago: ^3.6.0
  shared_preferences: ^2.2.2
  logger: ^2.2.0
  shimmer: ^3.0.0
  cached_network_image: ^3.3.1
  flutter_rating_bar: ^4.0.1
  table_calendar: ^3.1.2

dev_dependencies:
  flutter_test:
    sdk: flutter

  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
''',
    'android/settings.gradle.kts': '''pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
''',
    'android/app/build.gradle.kts': '''plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.mdrmarket"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.example.mdrmarket"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
}
''',
    'lib/main.dart': '''import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'screens/auth/login_page.dart';
import 'screens/auth/register_page.dart';
import 'screens/client/home_page_client.dart';
import 'screens/merchant/home_page_merchant.dart';
import 'screens/delivery/home_page_delivery.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title: 'MDRMarket App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const RootPage(),
        routes: {
          '/login': (_) => const LoginPage(),
          '/register': (_) => const RegisterPage(),
          '/home': (_) => const RootPage(),
        },
      ),
    );
  }
}

class RootPage extends StatelessWidget {
  const RootPage({super.key});

  static bool _debugAutoCreated = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (kDebugMode && !RootPage._debugAutoCreated) {
          RootPage._debugAutoCreated = true;
          Future.microtask(() async {
            try {
              await authProvider.logout();
            } catch (_) {}
            final ok = await authProvider.createTestUserAndLogin(
              email: 'juan@gmail.com',
              password: '12345678',
            );
            if (!ok) {
              final messenger = ScaffoldMessenger.maybeOf(context);
              messenger?.showSnackBar(
                SnackBar(content: Text(authProvider.errorMessage ?? 'Error creando usuario de prueba')),
              );
            }
          });
        }

        if (authProvider.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!authProvider.isAuthenticated) {
          return const LoginPage();
        }

        if (!authProvider.hasProfile) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Perfil no encontrado'),
              backgroundColor: Colors.deepPurple,
            ),
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    authProvider.errorMessage ??
                        'No se encontró el perfil del usuario. Intenta actualizar o volver a iniciar sesión.',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Si tu cuenta fue creada correctamente, revisa que el backend devuelva el perfil en la API de usuario.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 40),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                          ),
                          onPressed: () {
                            authProvider.logout();
                            Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                          },
                          child: const Text('Cerrar sesión y volver a login'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await authProvider.reloadProfile();
                          },
                          child: const Text('Reintentar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        final String? userRole = authProvider.userRole;

        switch (userRole) {
          case 'cliente':
            return const HomePageClient();
          case 'comerciante':
            return const HomePageMerchant();
          case 'repartidor':
            return const HomePageDelivery();
          case 'admin':
            return const Scaffold(
              body: Center(
                child: Text('Panel de Administrador - Por desarrollar'),
              ),
            );
          default:
            return const LoginPage();
        }
      },
    );
  }
}
''',
    'lib/services/firestore_service.dart': '''import 'package:dio/dio.dart';
import '../models/categoria_model.dart';
import '../models/producto_model.dart';
import '../models/pedido_model.dart';
import '../models/detalle_pedido_model.dart';
import '../models/pago_model.dart';
import '../models/historial_estado_modelo.dart';

const String _defaultApiBaseUrl = 'http://10.0.2.2:8000/api';

Map<String, dynamic> _normalizeMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return {};
}

List<Map<String, dynamic>> _normalizeList(dynamic raw) {
  if (raw is List) {
    return raw.map((item) => _normalizeMap(item)).toList();
  }
  return [];
}

class FirestoreService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: _defaultApiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.json,
  ));

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {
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
    final response = await _dio.post('/auth/register', data: {
      'email': email,
      'password': password,
      'rol': rol,
      'telefono': telefono,
      'nombre': nombre,
      if (businessName != null) 'nombreNegocio': businessName,
      if (ruc != null) 'ruc': ruc,
      if (razonSocial != null) 'razonSocial': razonSocial,
      if (placaVehiculo != null) 'placaVehiculo': placaVehiculo,
      if (numeroLicencia != null) 'numeroLicencia': numeroLicencia,
      if (tipoVehiculo != null) 'tipoVehiculo': tipoVehiculo,
    });
    final data = _normalizeMap(response.data);
    return data.containsKey('data') ? _normalizeMap(data['data']) : data;
  }

  Future<Map<String, dynamic>?> obtenerUsuario(String uid) async {
    final response = await _dio.get('/users/$uid');
    final data = _normalizeMap(response.data);
    return data.containsKey('data') ? _normalizeMap(data['data']) : data;
  }

  Future<bool> updateUserProfile(String uid, Map<String, dynamic> data) async {
    final response = await _dio.patch('/users/$uid', data: data);
    return response.statusCode == 200 || response.statusCode == 204;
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
    final response = await _dio.get('/productos', queryParameters: {
      'categoriaId': categoriaId,
      'activo': true,
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Producto.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<List<Producto>> obtenerProductosPorComercio(String comercianteId) async {
    final response = await _dio.get('/productos', queryParameters: {
      'comercianteId': comercianteId,
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Producto.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<List<Producto>> buscarProductos(String query) async {
    final response = await _dio.get('/productos', queryParameters: {
      'search': query,
    });
    final items = _normalizeList(response.data);
    return items
        .map((item) => Producto.fromMap(item, item['id']?.toString() ?? ''))
        .toList();
  }

  Future<void> crearProducto(Producto producto) async {
    await _dio.post('/productos', data: producto.toMap());
  }

  Future<void> actualizarProducto(String id, Map<String, dynamic> data) async {
    await _dio.patch('/productos/$id', data: data);
  }

  Future<void> eliminarProducto(String id) async {
    await _dio.delete('/productos/$id');
  }

  Future<String> crearPedido(Pedido pedido) async {
    final response = await _dio.post('/pedidos', data: pedido.toMap());
    final result = _normalizeMap(response.data);
    return result['id']?.toString() ?? '';
  }

  Future<String> crearPedidoCompleto(
    Pedido pedido,
    List<DetallePedido> detalles,
    Pago pago,
  ) async {
    final response = await _dio.post('/pedidos/completo', data: {
      'pedido': pedido.toMap(),
      'detalles': detalles.map((item) => item.toMap()).toList(),
      'pago': pago.toMap(),
    });
    final result = _normalizeMap(response.data);
    return result['id']?.toString() ?? '';
  }

  Future<void> agregarDetallePedido(String pedidoId, dynamic detalle) async {
    final Map<String, dynamic> payload =
        detalle is DetallePedido ? detalle.toMap() : _normalizeMap(detalle);
    await _dio.post('/pedidos/$pedidoId/detalles', data: payload);
  }

  Future<void> actualizarEstadoPedido(
    String pedidoId,
    String nuevoEstado, {
    String? usuarioId,
    String? usuarioRol,
    String? estadoAnterior,
  }) async {
    final updateData = {
      'estado': nuevoEstado,
      if (usuarioId != null) 'usuarioId': usuarioId,
      if (usuarioRol != null) 'usuarioRol': usuarioRol,
      if (estadoAnterior != null) 'estadoAnterior': estadoAnterior,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    await _dio.patch('/pedidos/$pedidoId', data: updateData);

    if (usuarioId != null && usuarioRol != null && estadoAnterior != null) {
      await _dio.post('/pedidos/$pedidoId/historial_estado', data: {
        'pedidoId': pedidoId,
        'estadoAnterior': estadoAnterior,
        'estadoNuevo': nuevoEstado,
        'usuarioId': usuarioId,
        'usuarioRol': usuarioRol,
        'fecha': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<Pedido?> obtenerPedido(String pedidoId) async {
    final response = await _dio.get('/pedidos/$pedidoId');
    final data = _normalizeMap(response.data);
    return data.isNotEmpty ? Pedido.fromMap(data, data['id']?.toString() ?? pedidoId) : null;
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

  static Stream<List<Map<String, dynamic>>> merchantAuditLogs(String merchantUid) {
    return Stream.value([]);
  }
}
''',
    'lib/services/location_service.dart': '''import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import '../models/ubicacion_model.dart';

const String _locationApiBaseUrl = 'http://10.0.2.2:8000/api';

Map<String, dynamic> _normalizeMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return raw.map((key, value) => MapEntry(key.toString(), value));
  return {};
}

class LocationService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: _locationApiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    responseType: ResponseType.json,
  ));

  Future<bool> requestLocationPermission() async {
    try {
      final permission = await Geolocator.requestPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      print('Error solicitando permisos: $e');
      return false;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<Position?> getCurrentLocation() async {
    try {
      final hasPermission = await requestLocationPermission();
      if (!hasPermission) return null;

      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) return null;

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );
    } catch (e) {
      print('Error obteniendo ubicación: $e');
      return null;
    }
  }

  Future<void> guardarUbicacion({
    required String usuarioId,
    required double latitud,
    required double longitud,
    String? direccion,
    String? referencia,
  }) async {
    try {
      await _dio.post('/ubicaciones', data: {
        'usuarioId': usuarioId,
        'latitud': latitud,
        'longitud': longitud,
        'direccion': direccion,
        'referencia': referencia,
        'fechaActualizacion': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error guardando ubicación: $e');
      rethrow;
    }
  }

  Future<Ubicacion?> obtenerUbicacionUsuario(String usuarioId) async {
    try {
      final response = await _dio.get('/ubicaciones/$usuarioId');
      final data = _normalizeMap(response.data);
      if (data.isEmpty) return null;
      return Ubicacion.fromMap(data, data['id']?.toString() ?? usuarioId);
    } catch (e) {
      print('Error obteniendo ubicación: $e');
      return null;
    }
  }

  Future<double> getDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) async {
    try {
      return Geolocator.distanceBetween(
        startLatitude,
        startLongitude,
        endLatitude,
        endLongitude,
      ) / 1000;
    } catch (e) {
      print('Error calculando distancia: $e');
      return 0.0;
    }
  }

  Stream<Position> getLocationUpdates({
    int distanceFilter = 10,
    int intervalDuration = 5000,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: distanceFilter,
        timeLimit: Duration(milliseconds: intervalDuration),
      ),
    );
  }

  Future<List<String>> obtenerRepartidoresCercanos(
    double latitud,
    double longitud,
    double radiusKm,
  ) async {
    try {
      final response = await _dio.get('/ubicaciones/repartidores', queryParameters: {
        'latitud': latitud,
        'longitud': longitud,
        'radiusKm': radiusKm,
      });
      final items = response.data;
      if (items is List) {
        return items
            .map((item) {
              final data = _normalizeMap(item);
              return data['usuarioId']?.toString() ?? '';
            })
            .where((id) => id.isNotEmpty)
            .toList();
      }
      return [];
    } catch (e) {
      print('Error obteniendo repartidores cercanos: $e');
      return [];
    }
  }

  Future<void> actualizarUbicacionRepartidor({
    required String repartidorId,
    required double latitud,
    required double longitud,
  }) async {
    try {
      await _dio.patch('/repartidores_ubicacion/$repartidorId', data: {
        'repartidorId': repartidorId,
        'latitud': latitud,
        'longitud': longitud,
        'fechaActualizacion': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error actualizando ubicación del repartidor: $e');
      rethrow;
    }
  }

  Future<Map<String, double>?> obtenerUbicacionRepartidor(String repartidorId) async {
    try {
      final response = await _dio.get('/repartidores_ubicacion/$repartidorId');
      final data = _normalizeMap(response.data);
      if (data.isEmpty) return null;
      return {
        'latitud': (data['latitud'] as num?)?.toDouble() ?? 0.0,
        'longitud': (data['longitud'] as num?)?.toDouble() ?? 0.0,
      };
    } catch (e) {
      print('Error obteniendo ubicación del repartidor: $e');
      return null;
    }
  }
}
''',
    'lib/services/notification_service.dart': '''import 'package:logger/logger.dart';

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
''',
    'lib/services/order_service.dart': '''class OrderService {
  static const double comisionPlataforma = 0.08;
  static const double comisionDelivery = 0.30;
  static const double costoEnvioBase = 5.0;

  double calcularCostoEnvio(double distanciaKm) {
    if (distanciaKm <= 2) return costoEnvioBase;
    if (distanciaKm <= 5) return costoEnvioBase + 2.0;
    if (distanciaKm <= 10) return costoEnvioBase + 5.0;
    return costoEnvioBase + (distanciaKm * 0.5);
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
    } catch (e) {
      print('Error calculando tiempo promedio: $e');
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
''',
    'lib/providers/auth_provider.dart': '''import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class AuthProvider with ChangeNotifier {
  final FirestoreService _api = FirestoreService();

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
  String? get userRole => _currentUserData?['rol'];
  bool get isMerchant => userRole == 'comerciante';
  bool get isDelivery => userRole == 'repartidor';
  bool get isClient => userRole == 'cliente';

  AuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    _isLoading = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString('auth_token');
    _userId = prefs.getString('user_id');

    if (_authToken != null && _userId != null) {
      await _loadCurrentUserData(_userId!);
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveAuthData(String token, String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_id', uid);
  }

  Future<void> _clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_id');
  }

  Future<void> _loadCurrentUserData(String uid) async {
    _errorMessage = null;
    try {
      final data = await _api.obtenerUsuario(uid);
      if (data != null && data.isNotEmpty) {
        _currentUserData = data;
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

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _api.login(email, password);
      final token = result?['token']?.toString();
      final uid = result?['userId']?.toString() ?? result?['uid']?.toString();
      final profile = result != null ? Map<String, dynamic>.from(result['user'] ?? result) : null;

      if (token == null || uid == null || profile == null || profile.isEmpty) {
        _errorMessage = 'No se pudo iniciar sesión. Revisa credenciales o configuración del backend.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _authToken = token;
      _userId = uid;
      _currentUserData = profile;
      await _saveAuthData(token, uid);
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
        _errorMessage = 'No se pudo crear la cuenta. Verifica la configuración del backend.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final uid = result['userId']?.toString() ?? result['uid']?.toString();
      final token = result['token']?.toString();
      final profile = result['user'] != null ? Map<String, dynamic>.from(result['user']) : Map<String, dynamic>.from(result);

      _authToken = token;
      _userId = uid;
      _currentUserData = profile;
      if (uid != null && token != null) {
        await _saveAuthData(token, uid);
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
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uid = userId;
      if (uid == null) throw Exception('Usuario no autenticado');

      final data = <String, dynamic>{
        if (nombre != null) 'nombre': nombre,
        if (telefono != null) 'telefono': telefono,
        if (fotoPerfil != null) 'fotoPerfil': fotoPerfil,
        if (direccion != null) 'direccion': direccion,
      };

      if (data.isNotEmpty) {
        final success = await _api.updateUserProfile(uid, data);
        if (!success) throw Exception('No se pudo actualizar el perfil.');
      }

      await _loadCurrentUserData(uid);
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar perfil: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _clearAuthData();
    _authToken = null;
    _userId = null;
    _currentUserData = null;
    notifyListeners();
  }

  String _parseAuthError(dynamic error) {
    if (error is DioException) {
      if (error.response != null) {
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) {
          return 'Credenciales incorrectas o acceso denegado.';
        }
        if (status == 409) {
          return 'El correo electrónico ya está registrado.';
        }
        return error.response?.data.toString() ?? 'Error de autenticación en el servidor.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Error de conexión. Verifica tu red.';
      }
    }

    final message = error.toString();
    if (message.contains('403')) {
      return 'Acceso denegado.';
    }
    if (message.contains('401')) {
      return 'Credenciales incorrectas.';
    }
    return 'Error de autenticación: $message';
  }
}
''',
    'lib/screens/merchant_audit_page.dart': '''import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../utils/model_utils.dart';

class MerchantAuditPage extends StatefulWidget {
  final String merchantUid;

  const MerchantAuditPage({super.key, required this.merchantUid});

  @override
  State<MerchantAuditPage> createState() => _MerchantAuditPageState();
}

class _MerchantAuditPageState extends State<MerchantAuditPage> {
  final TextEditingController _actionController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isSaving = false;

  Future<void> _saveAuditEvent() async {
    if (_actionController.text.isEmpty) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await FirestoreService.addMerchantAudit(
        widget.merchantUid,
        _actionController.text.trim(),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      _actionController.clear();
      _notesController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Evento de auditoría guardado')),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auditoría del comerciante')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _actionController,
              decoration: const InputDecoration(
                labelText: 'Acción auditada',
                hintText: 'Ej. Actualización de inventario',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notas adicionales',
                border: OutlineInputBorder(),
              ),
              minLines: 2,
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveAuditEvent,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar evento de auditoría'),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: FirestoreService.merchantAuditLogs(widget.merchantUid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final logs = snapshot.data ?? [];
                  if (logs.isEmpty) {
                    return const Center(child: Text('No hay registros de auditoría aún.'));
                  }

                  return ListView.separated(
                    itemCount: logs.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final data = logs[index];
                      final action = data['action']?.toString() ?? 'Evento';
                      final notes = data['notes']?.toString() ?? '';
                      final timestamp = parseDate(data['createdAt'] ?? data['timestamp'] ?? data['fecha']);

                      return ListTile(
                        title: Text(action),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (notes.isNotEmpty) Text(notes),
                            if (timestamp != null)
                              Text(
                                'Registrado: ${timestamp.toLocal()}',
                                style: const TextStyle(fontSize: 12),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''',
    'lib/models/categoria_model.dart': '''class Categoria {
  final String id;
  final String nombre;
  final String? descripcion;
  final String? icono;
  final bool activa;
  final int orden;

  Categoria({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.icono,
    this.activa = true,
    this.orden = 0,
  });

  factory Categoria.fromMap(Map<String, dynamic> map, String id) {
    return Categoria(
      id: id,
      nombre: map['nombre']?.toString() ?? map['name']?.toString() ?? '',
      descripcion: map['descripcion']?.toString(),
      icono: map['icono']?.toString(),
      activa: map['activa'] as bool? ?? true,
      orden: map['orden'] as int? ?? int.tryParse(map['orden']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'icono': icono,
      'activa': activa,
      'orden': orden,
    };
  }

  Categoria copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? icono,
    bool? activa,
    int? orden,
  }) {
    return Categoria(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      icono: icono ?? this.icono,
      activa: activa ?? this.activa,
      orden: orden ?? this.orden,
    );
  }
}
''',
    'lib/models/producto_model.dart': '''import '../utils/model_utils.dart';

class Producto {
  final String id;
  final String comercianteId;
  final String categoriaId;
  final String nombre;
  final String? descripcion;
  final double precio;
  final int stock;
  final String? fotoPrincipal;
  final List<String>? fotos;
  final double? rating;
  final int? numeroResenas;
  final bool activo;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  Producto({
    required this.id,
    required this.comercianteId,
    required this.categoriaId,
    required this.nombre,
    this.descripcion,
    required this.precio,
    required this.stock,
    this.fotoPrincipal,
    this.fotos,
    this.rating,
    this.numeroResenas = 0,
    this.activo = true,
    this.fechaCreacion,
    this.fechaActualizacion,
  });

  factory Producto.fromMap(Map<String, dynamic> map, String id) {
    final rawPrecio = map['precio'] ?? map['price'] ?? 0;
    final precio = rawPrecio is num ? rawPrecio.toDouble() : double.tryParse(rawPrecio?.toString() ?? '') ?? 0.0;
    return Producto(
      id: id,
      comercianteId: map['comercianteId']?.toString() ?? map['merchantUid']?.toString() ?? '',
      categoriaId: map['categoriaId']?.toString() ?? map['categoryId']?.toString() ?? '',
      nombre: map['nombre']?.toString() ?? map['name']?.toString() ?? '',
      descripcion: map['descripcion']?.toString() ?? map['description']?.toString(),
      precio: precio,
      stock: map['stock'] as int? ?? int.tryParse(map['stock']?.toString() ?? '') ?? 0,
      fotoPrincipal: map['fotoPrincipal']?.toString() ?? map['imageUrl']?.toString() ?? map['imagenUrl']?.toString(),
      fotos: map['fotos'] != null ? List<String>.from(map['fotos']) : null,
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      numeroResenas: map['numeroResenas'] as int? ?? int.tryParse(map['numeroResenas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? map['available'] as bool? ?? true,
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
      fechaActualizacion: parseDate(map['fechaActualizacion'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'comercianteId': comercianteId,
      'categoriaId': categoriaId,
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'stock': stock,
      'fotoPrincipal': fotoPrincipal,
      'fotos': fotos ?? [],
      'rating': rating ?? 0.0,
      'numeroResenas': numeroResenas ?? 0,
      'activo': activo,
      'fechaCreacion': dateToString(fechaCreacion),
      'fechaActualizacion': dateToString(fechaActualizacion),
    };
  }

  Producto copyWith({
    String? id,
    String? comercianteId,
    String? categoriaId,
    String? nombre,
    String? descripcion,
    double? precio,
    int? stock,
    String? fotoPrincipal,
    List<String>? fotos,
    double? rating,
    int? numeroResenas,
    bool? activo,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
  }) {
    return Producto(
      id: id ?? this.id,
      comercianteId: comercianteId ?? this.comercianteId,
      categoriaId: categoriaId ?? this.categoriaId,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      precio: precio ?? this.precio,
      stock: stock ?? this.stock,
      fotoPrincipal: fotoPrincipal ?? this.fotoPrincipal,
      fotos: fotos ?? this.fotos,
      rating: rating ?? this.rating,
      numeroResenas: numeroResenas ?? this.numeroResenas,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }
}
''',
    'lib/models/user_model.dart': '''import '../utils/model_utils.dart';

enum UserRole { cliente, comerciante, repartidor, admin }

extension UserRoleExtension on UserRole {
  String get value {
    switch (this) {
      case UserRole.cliente:
        return 'cliente';
      case UserRole.comerciante:
        return 'comerciante';
      case UserRole.repartidor:
        return 'repartidor';
      case UserRole.admin:
        return 'admin';
    }
  }

  static UserRole fromString(String value) {
    switch (value) {
      case 'cliente':
        return UserRole.cliente;
      case 'comerciante':
        return UserRole.comerciante;
      case 'repartidor':
        return UserRole.repartidor;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.cliente;
    }
  }
}

enum UserStatus { activo, inactivo, bloqueado, verificando }

extension UserStatusExtension on UserStatus {
  String get value {
    switch (this) {
      case UserStatus.activo:
        return 'activo';
      case UserStatus.inactivo:
        return 'inactivo';
      case UserStatus.bloqueado:
        return 'bloqueado';
      case UserStatus.verificando:
        return 'verificando';
    }
  }

  static UserStatus fromString(String value) {
    switch (value) {
      case 'activo':
        return UserStatus.activo;
      case 'inactivo':
        return UserStatus.inactivo;
      case 'bloqueado':
        return UserStatus.bloqueado;
      case 'verificando':
        return UserStatus.verificando;
      default:
        return UserStatus.inactivo;
    }
  }
}

class Usuario {
  final String uid;
  final String email;
  final String telefono;
  final String? nombre;
  final String? fotoPerfil;
  final UserRole rol;
  final UserStatus estado;
  final DateTime? fechaCreacion;
  final DateTime? ultimoAcceso;

  Usuario({
    required this.uid,
    required this.email,
    required this.telefono,
    this.nombre,
    this.fotoPerfil,
    required this.rol,
    required this.estado,
    this.fechaCreacion,
    this.ultimoAcceso,
  });

  factory Usuario.fromMap(Map<String, dynamic> map, String uid) {
    return Usuario(
      uid: uid,
      email: map['email']?.toString() ?? '',
      telefono: map['telefono']?.toString() ?? '',
      nombre: map['nombre']?.toString(),
      fotoPerfil: map['fotoPerfil']?.toString(),
      rol: UserRoleExtension.fromString(map['rol']?.toString() ?? 'cliente'),
      estado: UserStatusExtension.fromString(map['estado']?.toString() ?? 'verificando'),
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
      ultimoAcceso: parseDate(map['ultimoAcceso'] ?? map['lastAccess']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'telefono': telefono,
      'nombre': nombre,
      'fotoPerfil': fotoPerfil,
      'rol': rol.value,
      'estado': estado.value,
      'fechaCreacion': dateToString(fechaCreacion),
      'ultimoAcceso': dateToString(ultimoAcceso),
    };
  }

  Usuario copyWith({
    String? uid,
    String? email,
    String? telefono,
    String? nombre,
    String? fotoPerfil,
    UserRole? rol,
    UserStatus? estado,
    DateTime? fechaCreacion,
    DateTime? ultimoAcceso,
  }) {
    return Usuario(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      telefono: telefono ?? this.telefono,
      nombre: nombre ?? this.nombre,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      rol: rol ?? this.rol,
      estado: estado ?? this.estado,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      ultimoAcceso: ultimoAcceso ?? this.ultimoAcceso,
    );
  }
}
''',
    'lib/models/calificacion_model.dart': '''import '../utils/model_utils.dart';

class Calificacion {
  final String id;
  final String pedidoId;
  final String clienteId;
  final String productoId;
  final String repartidorId;
  final double calificacion;
  final String comentario;
  final DateTime? fecha;

  Calificacion({
    required this.id,
    required this.pedidoId,
    required this.clienteId,
    required this.productoId,
    required this.repartidorId,
    required this.calificacion,
    required this.comentario,
    this.fecha,
  });

  factory Calificacion.fromMap(Map<String, dynamic> map, String id) {
    return Calificacion(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      clienteId: map['clienteId']?.toString() ?? '',
      productoId: map['productoId']?.toString() ?? '',
      repartidorId: map['repartidorId']?.toString() ?? '',
      calificacion: map['calificacion'] is num ? (map['calificacion'] as num).toDouble() : double.tryParse(map['calificacion']?.toString() ?? '') ?? 0.0,
      comentario: map['comentario']?.toString() ?? '',
      fecha: parseDate(map['fecha'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'clienteId': clienteId,
      'productoId': productoId,
      'repartidorId': repartidorId,
      'calificacion': calificacion,
      'comentario': comentario,
      'fecha': dateToString(fecha),
    };
  }

  Calificacion copyWith({
    String? id,
    String? pedidoId,
    String? clienteId,
    String? productoId,
    String? repartidorId,
    double? calificacion,
    String? comentario,
    DateTime? fecha,
  }) {
    return Calificacion(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      clienteId: clienteId ?? this.clienteId,
      productoId: productoId ?? this.productoId,
      repartidorId: repartidorId ?? this.repartidorId,
      calificacion: calificacion ?? this.calificacion,
      comentario: comentario ?? this.comentario,
      fecha: fecha ?? this.fecha,
    );
  }
}
''',
    'lib/models/comerciante_model.dart': '''import '../utils/model_utils.dart';

enum MerchantVerificationStatus { no_verificado, verificando, verificado, rechazado }

extension MerchantVerificationStatusExtension on MerchantVerificationStatus {
  String get value {
    switch (this) {
      case MerchantVerificationStatus.no_verificado:
        return 'no_verificado';
      case MerchantVerificationStatus.verificando:
        return 'verificando';
      case MerchantVerificationStatus.verificado:
        return 'verificado';
      case MerchantVerificationStatus.rechazado:
        return 'rechazado';
    }
  }

  static MerchantVerificationStatus fromString(String value) {
    switch (value) {
      case 'no_verificado':
        return MerchantVerificationStatus.no_verificado;
      case 'verificando':
        return MerchantVerificationStatus.verificando;
      case 'verificado':
        return MerchantVerificationStatus.verificado;
      case 'rechazado':
        return MerchantVerificationStatus.rechazado;
      default:
        return MerchantVerificationStatus.no_verificado;
    }
  }
}

class Comerciante {
  final String uid;
  final String nombreNegocio;
  final String ruc;
  final String razonSocial;
  final MerchantVerificationStatus verificado;
  final DateTime? fechaVerificacion;
  final String? descripcion;
  final String? fotoPerfil;
  final String? bannerFoto;
  final double? rating;
  final int? totalVentas;
  final bool activo;
  final DateTime? fechaCreacion;

  Comerciante({
    required this.uid,
    required this.nombreNegocio,
    required this.ruc,
    required this.razonSocial,
    required this.verificado,
    this.fechaVerificacion,
    this.descripcion,
    this.fotoPerfil,
    this.bannerFoto,
    this.rating,
    this.totalVentas = 0,
    this.activo = true,
    this.fechaCreacion,
  });

  factory Comerciante.fromMap(Map<String, dynamic> map, String uid) {
    return Comerciante(
      uid: uid,
      nombreNegocio: map['nombreNegocio']?.toString() ?? map['businessName']?.toString() ?? '',
      ruc: map['ruc']?.toString() ?? '',
      razonSocial: map['razonSocial']?.toString() ?? '',
      verificado: MerchantVerificationStatusExtension.fromString(map['verificado']?.toString() ?? 'no_verificado'),
      fechaVerificacion: parseDate(map['fechaVerificacion'] ?? map['verifiedAt']),
      descripcion: map['descripcion']?.toString(),
      fotoPerfil: map['fotoPerfil']?.toString(),
      bannerFoto: map['bannerFoto']?.toString(),
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      totalVentas: map['totalVentas'] as int? ?? int.tryParse(map['totalVentas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? true,
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombreNegocio': nombreNegocio,
      'ruc': ruc,
      'razonSocial': razonSocial,
      'verificado': verificado.value,
      'fechaVerificacion': dateToString(fechaVerificacion),
      'descripcion': descripcion,
      'fotoPerfil': fotoPerfil,
      'bannerFoto': bannerFoto,
      'rating': rating ?? 0.0,
      'totalVentas': totalVentas ?? 0,
      'activo': activo,
      'fechaCreacion': dateToString(fechaCreacion),
    };
  }

  Comerciante copyWith({
    String? uid,
    String? nombreNegocio,
    String? ruc,
    String? razonSocial,
    MerchantVerificationStatus? verificado,
    DateTime? fechaVerificacion,
    String? descripcion,
    String? fotoPerfil,
    String? bannerFoto,
    double? rating,
    int? totalVentas,
    bool? activo,
    DateTime? fechaCreacion,
  }) {
    return Comerciante(
      uid: uid ?? this.uid,
      nombreNegocio: nombreNegocio ?? this.nombreNegocio,
      ruc: ruc ?? this.ruc,
      razonSocial: razonSocial ?? this.razonSocial,
      verificado: verificado ?? this.verificado,
      fechaVerificacion: fechaVerificacion ?? this.fechaVerificacion,
      descripcion: descripcion ?? this.descripcion,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      bannerFoto: bannerFoto ?? this.bannerFoto,
      rating: rating ?? this.rating,
      totalVentas: totalVentas ?? this.totalVentas,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }
}
''',
    'lib/models/detalle_pedido_model.dart': '''class DetallePedido {
  final String id;
  final String pedidoId;
  final String productoId;
  final String productoNombre;
  final double precioUnitario;
  final int cantidad;
  final double subtotal;

  DetallePedido({
    required this.id,
    required this.pedidoId,
    required this.productoId,
    required this.productoNombre,
    required this.precioUnitario,
    required this.cantidad,
    required this.subtotal,
  });

  factory DetallePedido.fromMap(Map<String, dynamic> map, String id) {
    return DetallePedido(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      productoId: map['productoId']?.toString() ?? '',
      productoNombre: map['productoNombre']?.toString() ?? '',
      precioUnitario: map['precioUnitario'] is num ? (map['precioUnitario'] as num).toDouble() : double.tryParse(map['precioUnitario']?.toString() ?? '') ?? 0.0,
      cantidad: map['cantidad'] as int? ?? int.tryParse(map['cantidad']?.toString() ?? '') ?? 1,
      subtotal: map['subtotal'] is num ? (map['subtotal'] as num).toDouble() : double.tryParse(map['subtotal']?.toString() ?? '') ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'productoId': productoId,
      'productoNombre': productoNombre,
      'precioUnitario': precioUnitario,
      'cantidad': cantidad,
      'subtotal': subtotal,
    };
  }

  DetallePedido copyWith({
    String? id,
    String? pedidoId,
    String? productoId,
    String? productoNombre,
    double? precioUnitario,
    int? cantidad,
    double? subtotal,
  }) {
    return DetallePedido(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      productoId: productoId ?? this.productoId,
      productoNombre: productoNombre ?? this.productoNombre,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      cantidad: cantidad ?? this.cantidad,
      subtotal: subtotal ?? this.subtotal,
    );
  }
}
''',
    'lib/models/historial_estado_modelo.dart': '''import '../utils/model_utils.dart';
import 'pedido_model.dart';

class HistorialEstado {
  final String id;
  final String pedidoId;
  final EstadoPedido estadoAnterior;
  final EstadoPedido estadoNuevo;
  final String usuarioId;
  final String usuarioRol;
  final DateTime? fecha;
  final String? razon;
  final String? detalles;

  HistorialEstado({
    required this.id,
    required this.pedidoId,
    required this.estadoAnterior,
    required this.estadoNuevo,
    required this.usuarioId,
    required this.usuarioRol,
    this.fecha,
    this.razon,
    this.detalles,
  });

  factory HistorialEstado.fromMap(Map<String, dynamic> map, String id) {
    return HistorialEstado(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      estadoAnterior: EstadoPedidoExtension.fromString(map['estadoAnterior']?.toString() ?? 'pendiente'),
      estadoNuevo: EstadoPedidoExtension.fromString(map['estadoNuevo']?.toString() ?? 'pendiente'),
      usuarioId: map['usuarioId']?.toString() ?? '',
      usuarioRol: map['usuarioRol']?.toString() ?? '',
      fecha: parseDate(map['fecha'] ?? map['createdAt']),
      razon: map['razon']?.toString(),
      detalles: map['detalles']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'estadoAnterior': estadoAnterior.value,
      'estadoNuevo': estadoNuevo.value,
      'usuarioId': usuarioId,
      'usuarioRol': usuarioRol,
      'fecha': dateToString(fecha),
      'razon': razon,
      'detalles': detalles,
    };
  }

  HistorialEstado copyWith({
    String? id,
    String? pedidoId,
    EstadoPedido? estadoAnterior,
    EstadoPedido? estadoNuevo,
    String? usuarioId,
    String? usuarioRol,
    DateTime? fecha,
    String? razon,
    String? detalles,
  }) {
    return HistorialEstado(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      estadoAnterior: estadoAnterior ?? this.estadoAnterior,
      estadoNuevo: estadoNuevo ?? this.estadoNuevo,
      usuarioId: usuarioId ?? this.usuarioId,
      usuarioRol: usuarioRol ?? this.usuarioRol,
      fecha: fecha ?? this.fecha,
      razon: razon ?? this.razon,
      detalles: detalles ?? this.detalles,
    );
  }
}
''',
    'lib/models/pago_model.dart': '''import '../utils/model_utils.dart';

enum TipoPago { qr, tarjeta, efectivo, billetera_digital }

extension TipoPagoExtension on TipoPago {
  String get value {
    switch (this) {
      case TipoPago.qr:
        return 'qr';
      case TipoPago.tarjeta:
        return 'tarjeta';
      case TipoPago.efectivo:
        return 'efectivo';
      case TipoPago.billetera_digital:
        return 'billetera_digital';
    }
  }

  String get displayName {
    switch (this) {
      case TipoPago.qr:
        return 'Código QR';
      case TipoPago.tarjeta:
        return 'Tarjeta';
      case TipoPago.efectivo:
        return 'Efectivo';
      case TipoPago.billetera_digital:
        return 'Billetera Digital';
    }
  }

  static TipoPago fromString(String value) {
    switch (value) {
      case 'qr':
        return TipoPago.qr;
      case 'tarjeta':
        return TipoPago.tarjeta;
      case 'efectivo':
        return TipoPago.efectivo;
      case 'billetera_digital':
        return TipoPago.billetera_digital;
      default:
        return TipoPago.efectivo;
    }
  }
}

enum EstadoPago { pendiente, completado, fallido, reembolsado }

extension EstadoPagoExtension on EstadoPago {
  String get value {
    switch (this) {
      case EstadoPago.pendiente:
        return 'pendiente';
      case EstadoPago.completado:
        return 'completado';
      case EstadoPago.fallido:
        return 'fallido';
      case EstadoPago.reembolsado:
        return 'reembolsado';
    }
  }

  static EstadoPago fromString(String value) {
    switch (value) {
      case 'pendiente':
        return EstadoPago.pendiente;
      case 'completado':
        return EstadoPago.completado;
      case 'fallido':
        return EstadoPago.fallido;
      case 'reembolsado':
        return EstadoPago.reembolsado;
      default:
        return EstadoPago.pendiente;
    }
  }
}

class Pago {
  final String id;
  final String pedidoId;
  final double monto;
  final TipoPago tipoPago;
  final EstadoPago estado;
  final DateTime? fecha;
  final String? referenciaPago;
  final String? detalles;

  Pago({
    required this.id,
    required this.pedidoId,
    required this.monto,
    required this.tipoPago,
    required this.estado,
    this.fecha,
    this.referenciaPago,
    this.detalles,
  });

  factory Pago.fromMap(Map<String, dynamic> map, String id) {
    return Pago(
      id: id,
      pedidoId: map['pedidoId']?.toString() ?? '',
      monto: map['monto'] is num ? (map['monto'] as num).toDouble() : double.tryParse(map['monto']?.toString() ?? '') ?? 0.0,
      tipoPago: TipoPagoExtension.fromString(map['tipoPago']?.toString() ?? 'efectivo'),
      estado: EstadoPagoExtension.fromString(map['estado']?.toString() ?? 'pendiente'),
      fecha: parseDate(map['fecha'] ?? map['createdAt']),
      referenciaPago: map['referenciaPago']?.toString(),
      detalles: map['detalles']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pedidoId': pedidoId,
      'monto': monto,
      'tipoPago': tipoPago.value,
      'estado': estado.value,
      'fecha': dateToString(fecha),
      'referenciaPago': referenciaPago,
      'detalles': detalles,
    };
  }

  Pago copyWith({
    String? id,
    String? pedidoId,
    double? monto,
    TipoPago? tipoPago,
    EstadoPago? estado,
    DateTime? fecha,
    String? referenciaPago,
    String? detalles,
  }) {
    return Pago(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      monto: monto ?? this.monto,
      tipoPago: tipoPago ?? this.tipoPago,
      estado: estado ?? this.estado,
      fecha: fecha ?? this.fecha,
      referenciaPago: referenciaPago ?? this.referenciaPago,
      detalles: detalles ?? this.detalles,
    );
  }
}
''',
    'lib/models/pedido_model.dart': '''import '../utils/model_utils.dart';

enum EstadoPedido {
  pendiente,
  confirmado,
  preparando,
  listo,
  en_camino,
  entregado,
  cancelado
}

extension EstadoPedidoExtension on EstadoPedido {
  String get value {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'pendiente';
      case EstadoPedido.confirmado:
        return 'confirmado';
      case EstadoPedido.preparando:
        return 'preparando';
      case EstadoPedido.listo:
        return 'listo';
      case EstadoPedido.en_camino:
        return 'en_camino';
      case EstadoPedido.entregado:
        return 'entregado';
      case EstadoPedido.cancelado:
        return 'cancelado';
    }
  }

  String get displayName {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'Pendiente';
      case EstadoPedido.confirmado:
        return 'Confirmado';
      case EstadoPedido.preparando:
        return 'Preparando';
      case EstadoPedido.listo:
        return 'Listo';
      case EstadoPedido.en_camino:
        return 'En camino';
      case EstadoPedido.entregado:
        return 'Entregado';
      case EstadoPedido.cancelado:
        return 'Cancelado';
    }
  }

  static EstadoPedido fromString(String value) {
    switch (value) {
      case 'pendiente':
        return EstadoPedido.pendiente;
      case 'confirmado':
        return EstadoPedido.confirmado;
      case 'preparando':
        return EstadoPedido.preparando;
      case 'listo':
        return EstadoPedido.listo;
      case 'en_camino':
        return EstadoPedido.en_camino;
      case 'entregado':
        return EstadoPedido.entregado;
      case 'cancelado':
        return EstadoPedido.cancelado;
      default:
        return EstadoPedido.pendiente;
    }
  }
}

class Pedido {
  final String id;
  final String clienteId;
  final String comercianteId;
  final String? repartidorId;
  final EstadoPedido estado;
  final double subtotal;
  final double costo_envio;
  final double comisiones;
  final double total;
  final String? notas;
  final DateTime? fechaCreacion;
  final DateTime? fechaConfirmacion;
  final DateTime? fechaEntrega;
  final String? direccionEntrega;
  final double? latitudEntrega;
  final double? longitudEntrega;

  Pedido({
    required this.id,
    required this.clienteId,
    required this.comercianteId,
    this.repartidorId,
    required this.estado,
    required this.subtotal,
    required this.costo_envio,
    required this.comisiones,
    required this.total,
    this.notas,
    this.fechaCreacion,
    this.fechaConfirmacion,
    this.fechaEntrega,
    this.direccionEntrega,
    this.latitudEntrega,
    this.longitudEntrega,
  });

  factory Pedido.fromMap(Map<String, dynamic> map, String id) {
    final subtotalRaw = map['subtotal'] ?? 0;
    final costoRaw = map['costo_envio'] ?? map['costoEnvio'] ?? 0;
    final comisionesRaw = map['comisiones'] ?? 0;
    final totalRaw = map['total'] ?? 0;

    return Pedido(
      id: id,
      clienteId: map['clienteId']?.toString() ?? '',
      comercianteId: map['comercianteId']?.toString() ?? '',
      repartidorId: map['repartidorId']?.toString(),
      estado: EstadoPedidoExtension.fromString(map['estado']?.toString() ?? 'pendiente'),
      subtotal: subtotalRaw is num ? subtotalRaw.toDouble() : double.tryParse(subtotalRaw?.toString() ?? '') ?? 0.0,
      costo_envio: costoRaw is num ? costoRaw.toDouble() : double.tryParse(costoRaw?.toString() ?? '') ?? 0.0,
      comisiones: comisionesRaw is num ? comisionesRaw.toDouble() : double.tryParse(comisionesRaw?.toString() ?? '') ?? 0.0,
      total: totalRaw is num ? totalRaw.toDouble() : double.tryParse(totalRaw?.toString() ?? '') ?? 0.0,
      notas: map['notas']?.toString(),
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
      fechaConfirmacion: parseDate(map['fechaConfirmacion'] ?? map['confirmedAt']),
      fechaEntrega: parseDate(map['fechaEntrega'] ?? map['deliveredAt']),
      direccionEntrega: map['direccionEntrega']?.toString(),
      latitudEntrega: map['latitudEntrega'] is num ? (map['latitudEntrega'] as num).toDouble() : double.tryParse(map['latitudEntrega']?.toString() ?? ''),
      longitudEntrega: map['longitudEntrega'] is num ? (map['longitudEntrega'] as num).toDouble() : double.tryParse(map['longitudEntrega']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clienteId': clienteId,
      'comercianteId': comercianteId,
      'repartidorId': repartidorId,
      'estado': estado.value,
      'subtotal': subtotal,
      'costo_envio': costo_envio,
      'comisiones': comisiones,
      'total': total,
      'notas': notas,
      'fechaCreacion': dateToString(fechaCreacion),
      'fechaConfirmacion': dateToString(fechaConfirmacion),
      'fechaEntrega': dateToString(fechaEntrega),
      'direccionEntrega': direccionEntrega,
      'latitudEntrega': latitudEntrega,
      'longitudEntrega': longitudEntrega,
    };
  }

  Pedido copyWith({
    String? id,
    String? clienteId,
    String? comercianteId,
    String? repartidorId,
    EstadoPedido? estado,
    double? subtotal,
    double? costo_envio,
    double? comisiones,
    double? total,
    String? notas,
    DateTime? fechaCreacion,
    DateTime? fechaConfirmacion,
    DateTime? fechaEntrega,
    String? direccionEntrega,
    double? latitudEntrega,
    double? longitudEntrega,
  }) {
    return Pedido(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      comercianteId: comercianteId ?? this.comercianteId,
      repartidorId: repartidorId ?? this.repartidorId,
      estado: estado ?? this.estado,
      subtotal: subtotal ?? this.subtotal,
      costo_envio: costo_envio ?? this.costo_envio,
      comisiones: comisiones ?? this.comisiones,
      total: total ?? this.total,
      notas: notas ?? this.notas,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaConfirmacion: fechaConfirmacion ?? this.fechaConfirmacion,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
      direccionEntrega: direccionEntrega ?? this.direccionEntrega,
      latitudEntrega: latitudEntrega ?? this.latitudEntrega,
      longitudEntrega: longitudEntrega ?? this.longitudEntrega,
    );
  }
}
''',
    'lib/models/repartidor_model.dart': '''import '../utils/model_utils.dart';

enum VehicleType { moto, bicicleta, auto, a_pie }

extension VehicleTypeExtension on VehicleType {
  String get value {
    switch (this) {
      case VehicleType.moto:
        return 'moto';
      case VehicleType.bicicleta:
        return 'bicicleta';
      case VehicleType.auto:
        return 'auto';
      case VehicleType.a_pie:
        return 'a_pie';
    }
  }

  String get displayName {
    switch (this) {
      case VehicleType.moto:
        return 'Moto';
      case VehicleType.bicicleta:
        return 'Bicicleta';
      case VehicleType.auto:
        return 'Auto';
      case VehicleType.a_pie:
        return 'A pie';
    }
  }

  static VehicleType fromString(String value) {
    switch (value) {
      case 'moto':
        return VehicleType.moto;
      case 'bicicleta':
        return VehicleType.bicicleta;
      case 'auto':
        return VehicleType.auto;
      case 'a_pie':
        return VehicleType.a_pie;
      default:
        return VehicleType.moto;
    }
  }
}

class Repartidor {
  final String uid;
  final bool disponible;
  final bool verificado;
  final VehicleType tipoVehiculo;
  final String? placaVehiculo;
  final String? numeroLicencia;
  final DateTime? fechaVerificacion;
  final double? rating;
  final int? totalEntregas;
  final bool activo;

  Repartidor({
    required this.uid,
    required this.disponible,
    required this.verificado,
    required this.tipoVehiculo,
    this.placaVehiculo,
    this.numeroLicencia,
    this.fechaVerificacion,
    this.rating,
    this.totalEntregas = 0,
    this.activo = true,
  });

  factory Repartidor.fromMap(Map<String, dynamic> map, String uid) {
    return Repartidor(
      uid: uid,
      disponible: map['disponible'] as bool? ?? false,
      verificado: map['verificado'] as bool? ?? false,
      tipoVehiculo: VehicleTypeExtension.fromString(map['tipoVehiculo']?.toString() ?? 'moto'),
      placaVehiculo: map['placaVehiculo']?.toString(),
      numeroLicencia: map['numeroLicencia']?.toString(),
      fechaVerificacion: parseDate(map['fechaVerificacion'] ?? map['verifiedAt']),
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      totalEntregas: map['totalEntregas'] as int? ?? int.tryParse(map['totalEntregas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'disponible': disponible,
      'verificado': verificado,
      'tipoVehiculo': tipoVehiculo.value,
      'placaVehiculo': placaVehiculo,
      'numeroLicencia': numeroLicencia,
      'fechaVerificacion': dateToString(fechaVerificacion),
      'rating': rating ?? 0.0,
      'totalEntregas': totalEntregas ?? 0,
      'activo': activo,
    };
  }

  Repartidor copyWith({
    String? uid,
    bool? disponible,
    bool? verificado,
    VehicleType? tipoVehiculo,
    String? placaVehiculo,
    String? numeroLicencia,
    DateTime? fechaVerificacion,
    double? rating,
    int? totalEntregas,
    bool? activo,
  }) {
    return Repartidor(
      uid: uid ?? this.uid,
      disponible: disponible ?? this.disponible,
      verificado: verificado ?? this.verificado,
      tipoVehiculo: tipoVehiculo ?? this.tipoVehiculo,
      placaVehiculo: placaVehiculo ?? this.placaVehiculo,
      numeroLicencia: numeroLicencia ?? this.numeroLicencia,
      fechaVerificacion: fechaVerificacion ?? this.fechaVerificacion,
      rating: rating ?? this.rating,
      totalEntregas: totalEntregas ?? this.totalEntregas,
      activo: activo ?? this.activo,
    );
  }
}
''',
    'lib/models/ubicacion_model.dart': '''import '../utils/model_utils.dart';

class Ubicacion {
  final String id;
  final String usuarioId;
  final double latitud;
  final double longitud;
  final String? direccion;
  final String? referencia;
  final DateTime? fechaActualizacion;

  Ubicacion({
    required this.id,
    required this.usuarioId,
    required this.latitud,
    required this.longitud,
    this.direccion,
    this.referencia,
    this.fechaActualizacion,
  });

  factory Ubicacion.fromMap(Map<String, dynamic> map, String id) {
    final lat = map['latitud'] is num ? (map['latitud'] as num).toDouble() : double.tryParse(map['latitud']?.toString() ?? '') ?? 0.0;
    final lon = map['longitud'] is num ? (map['longitud'] as num).toDouble() : double.tryParse(map['longitud']?.toString() ?? '') ?? 0.0;
    return Ubicacion(
      id: id,
      usuarioId: map['usuarioId']?.toString() ?? '',
      latitud: lat,
      longitud: lon,
      direccion: map['direccion']?.toString(),
      referencia: map['referencia']?.toString(),
      fechaActualizacion: parseDate(map['fechaActualizacion'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'usuarioId': usuarioId,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
      'referencia': referencia,
      'fechaActualizacion': dateToString(fechaActualizacion),
    };
  }

  Ubicacion copyWith({
    String? id,
    String? usuarioId,
    double? latitud,
    double? longitud,
    String? direccion,
    String? referencia,
    DateTime? fechaActualizacion,
  }) {
    return Ubicacion(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
      referencia: referencia ?? this.referencia,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }
}
''',
}

for relative_path, content in files.items():
    path = root / relative_path
    path.write_text(content, encoding='utf-8')
    print(f'Updated {path}')
''