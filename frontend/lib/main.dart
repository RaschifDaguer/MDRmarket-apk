import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'screens/auth/login_page.dart';
import 'screens/client/home_page_client.dart';
import 'screens/delivery/home_page_delivery.dart';
import 'screens/merchant/home_page_merchant.dart';
import 'screens/merchant/merchant_products_page.dart';
import 'screens/merchant/publicar_producto_page.dart';
import 'screens/checkout_page.dart';
import 'screens/repartidor_panel_page.dart';
import 'screens/repartidor/repartidor_home.dart';
import 'screens/reportes_comerciante_page.dart';
import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/products_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/notification_provider.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // 🌐 CONFIGURACIÓN POR DEFECTO PARA TU ENTORNO LOCAL EN CHROME
  // El backend está corriendo en el puerto 8000, así que debemos usarlo aquí.
  const String backendUrl = 'https://mdrmarket-docker-production.up.railway.app/api';
  ApiService().setBaseUrl(backendUrl);
  debugPrint('🚀 ApiService inicializado apuntando a: $backendUrl');
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppAuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MDRMarket App',
      debugShowCheckedModeBanner: false,
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        fontFamily: 'Roboto', // Asegurar que usa Roboto como familia base
      ),
      routes: {
        '/merchant-products': (context) => const MerchantProductsPage(),
        '/merchant-home': (context) => const HomePageMerchant(),
        '/publicar-producto': (context) => const PublicarProductoPage(),
        '/checkout': (context) => const CheckoutPage(),
        '/repartidor-panel': (context) => const RepartidorPanelPage(),
        '/reportes-comerciante': (context) => const ReportesComerciantePage(),
        '/cliente-home': (context) => const HomePageClient(),
        '/repartidor-home': (context) => const HomePageDelivery(),
        '/repartidor': (context) => const RepartidorHomeScreen(),
        '/root': (context) => const RootPage(),
        '/login': (context) => const LoginPage(),
      },
      home: const RootPage(),
    );
  }
}

class RootPage extends StatelessWidget {
  const RootPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppAuthProvider>(
      builder: (context, auth, _) {
        // Mostrar loading mientras se inicializa
        if (auth.isLoading && !auth.isAuthenticated) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Si está autenticado, mostrar home dinámico según rol
        if (auth.isAuthenticated) {
          final String rol = auth.currentUserData?['rol']?.toString().toLowerCase() ?? 'cliente';
          if (rol == 'repartidor') {
            return const HomePageDelivery();
          }
          if (rol == 'comerciante') {
            return const HomePageMerchant();
          }
          return const HomePageClient();
        }

        // Si no está autenticado, mostrar login
        return const LoginPage();
      },
    );
  }
}
