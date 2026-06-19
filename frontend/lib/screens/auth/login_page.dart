import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/products_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _submitted = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin(AppAuthProvider auth) async {
    setState(() {
      _submitted = true;
    });

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Corrige los campos marcados antes de continuar.'),
        ),
      );
      return;
    }

    final success = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Error al iniciar sesión'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final userId = auth.userId;
    final userRole = auth.userRole;

    // ✅ PASO 3: Dispara las peticiones protegidas según el rol
    try {
      if (userRole == 'cliente' && userId != null) {
        final orderProvider = context.read<OrderProvider>();
        await orderProvider.cargarPedidosCliente(userId);
      } else if (userRole == 'comerciante' && userId != null) {
        final productsProvider = context.read<ProductsProvider>();
        await productsProvider.fetchMyProducts();
      }
      // Para repartidor, se cargan pedidos en su screen específica
    } catch (e) {
      debugPrint('Error al cargar datos protegidos después del login: $e');
    }

    // 🚨 VALIDACIÓN CRÍTICA: Verifica que el widget siga montado después de los awaits
    if (!mounted) return;

    Provider.of<CartProvider>(context, listen: false).clearCart();

    // ✅ PASO 4: Navega al Home de forma segura según rol
    final role = userRole?.toLowerCase();
    if (role == 'repartidor') {
      Navigator.of(context).pushNamedAndRemoveUntil('/repartidor', (route) => false);
      return;
    }
    // mantener comportamiento previo para clientes/comerciantes
    Navigator.of(context).pushNamedAndRemoveUntil('/root', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),
                Center(
                  child: Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha:0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delivery_dining, size: 60, color: Colors.deepPurple),
                  ),
                ),
                const SizedBox(height: 30),
                const Center(
                  child: Text(
                    'MDRMarket',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                  ),
                ),
                const Center(
                  child: Text(
                    'Tu marketplace de confianza',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 50),
                const Text(
                  'Bienvenido',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Inicia sesión para continuar',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 30),
                CustomTextField(
                  label: 'Correo Electrónico',
                  controller: _emailController,
                  prefixIcon: const Icon(Icons.email_outlined, color: Colors.deepPurple),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Ingresa tu correo electrónico';
                    }
                    final email = v.trim();
                    if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+").hasMatch(email)) {
                      return 'Ingresa un correo válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: 'Contraseña',
                  controller: _passwordController,
                  isPassword: true,
                  prefixIcon: const Icon(Icons.lock_outline, color: Colors.deepPurple),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Ingresa tu contraseña';
                    }
                    if (v.length < 6) {
                      return 'La contraseña debe tener al menos 6 caracteres';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text('¿Olvidaste tu contraseña?', style: TextStyle(color: Colors.deepPurple)),
                  ),
                ),
                const SizedBox(height: 30),
                Consumer<AppAuthProvider>(
                  builder: (context, auth, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CustomButton(
                        label: 'Entrar',
                        isLoading: auth.isLoading,
                        onPressed: () => _handleLogin(auth),
                      ),
                      if (auth.errorMessage != null && auth.errorMessage!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Text(
                            auth.errorMessage!,
                            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('¿No tienes una cuenta?'),
                    TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())),
                      child: const Text('Regístrate', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
