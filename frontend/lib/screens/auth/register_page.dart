import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _passwordController = TextEditingController();

  // Campos para comerciante
  final _negocioController = TextEditingController();
  final _rucController = TextEditingController();
  final _razonSocialController = TextEditingController();

  // Campos para repartidor
  final _placaController = TextEditingController();
  final _licenciaController = TextEditingController();
  String _tipoVehiculo = 'moto';

  UserRole _selectedRole = UserRole.cliente;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _passwordController.dispose();
    _negocioController.dispose();
    _rucController.dispose();
    _razonSocialController.dispose();
    _placaController.dispose();
    _licenciaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Crea tu cuenta',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Únete a la red de MDRMarket hoy mismo',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 30),

                const Text(
                  '¿Cómo quieres unirte?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildRoleChip('Cliente', UserRole.cliente),
                    const SizedBox(width: 8),
                    _buildRoleChip('Vendedor', UserRole.comerciante),
                    const SizedBox(width: 8),
                    _buildRoleChip('Repartidor', UserRole.repartidor),
                  ],
                ),
                const SizedBox(height: 30),

                CustomTextField(
                  label: 'Nombre Completo',
                  controller: _nombreController,
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: Colors.deepPurple,
                  ),
                  validator: (v) =>
                      v!.isEmpty ? 'El nombre es obligatorio' : null,
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: 'Correo Electrónico',
                  controller: _emailController,
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: Colors.deepPurple,
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v!.isEmpty ? 'Ingresa un correo' : null,
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: 'Teléfono',
                  controller: _telefonoController,
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: Colors.deepPurple,
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (v) => v!.isEmpty ? 'Ingresa tu teléfono' : null,
                ),

                if (_selectedRole == UserRole.comerciante) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 20),
                  const Text(
                    'Datos del Negocio',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 15),
                  CustomTextField(
                    label: 'Nombre del Negocio',
                    controller: _negocioController,
                    prefixIcon: const Icon(
                      Icons.store_outlined,
                      color: Colors.deepPurple,
                    ),
                    validator: (v) =>
                        _selectedRole == UserRole.comerciante && v!.isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'RUC / NIT del negocio',
                    controller: _rucController,
                    prefixIcon: const Icon(
                      Icons.badge_outlined,
                      color: Colors.deepPurple,
                    ),
                    validator: (v) =>
                        _selectedRole == UserRole.comerciante && v!.isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                ],

                if (_selectedRole == UserRole.repartidor) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 20),
                  const Text(
                    'Datos del Vehículo',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    initialValue: _tipoVehiculo,
                    decoration: InputDecoration(
                      labelText: 'Tipo de Vehículo',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(
                        Icons.directions_bike,
                        color: Colors.deepPurple,
                      ),
                    ),
                    items: ['moto', 'bicicleta', 'auto', 'camion']
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _tipoVehiculo = val!),
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'Placa del Vehículo',
                    controller: _placaController,
                    prefixIcon: const Icon(
                      Icons.credit_card,
                      color: Colors.deepPurple,
                    ),
                    validator: (v) =>
                        _selectedRole == UserRole.repartidor &&
                            v!.isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'Número de Licencia',
                    controller: _licenciaController,
                    prefixIcon: const Icon(
                      Icons.assignment_ind,
                      color: Colors.deepPurple,
                    ),
                    validator: (v) =>
                        _selectedRole == UserRole.repartidor &&
                            v!.isEmpty
                        ? 'Campo requerido'
                        : null,
                  ),
                ],

                const SizedBox(height: 20),
                CustomTextField(
                  label: 'Contraseña',
                  controller: _passwordController,
                  isPassword: true,
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Colors.deepPurple,
                  ),
                  validator: (v) =>
                      v!.length < 6 ? 'Mínimo 6 caracteres' : null,
                ),
                const SizedBox(height: 40),

                Consumer<AppAuthProvider>(
                  builder: (context, auth, _) => CustomButton(
                    label: 'Crear Cuenta',
                    isLoading: auth.isLoading,
                    onPressed: () async {
                      if (_formKey.currentState!.validate()) {
                        final navigator = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        final success = await auth.register(
                          email: _emailController.text,
                          password: _passwordController.text,
                          rol: _selectedRole,
                          telefono: _telefonoController.text,
                          nombre: _nombreController.text,
                          businessName: _negocioController.text,
                          ruc: _rucController.text,
                          razonSocial: _razonSocialController.text,
                          placaVehiculo: _placaController.text,
                          numeroLicencia: _licenciaController.text,
                          tipoVehiculo: _tipoVehiculo,
                        );
                        if (!mounted) return;
                        if (success) {
                          navigator.pop();
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Cuenta creada con éxito'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } else {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(auth.errorMessage ?? 'Error'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleChip(String label, UserRole role) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.deepPurple : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.deepPurple : Colors.transparent,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
