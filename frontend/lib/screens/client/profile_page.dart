import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/network_image_with_fallback.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late TextEditingController _nombreCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _telefonoCtrl;
  late AppAuthProvider _authProvider;
  bool _editando = false;

  @override
  void initState() {
    super.initState();
    _nombreCtrl   = TextEditingController();
    _emailCtrl    = TextEditingController();
    _telefonoCtrl = TextEditingController();
    Future.microtask(() {
      if (!mounted) return;
      _authProvider = context.read<AppAuthProvider>();
      _cargar();
      _authProvider.addListener(_onChanged);
    });
  }

  void _onChanged() { if (mounted) _cargar(); }

  void _cargar() {
    final data = context.read<AppAuthProvider>().currentUserData;
    if (data == null) return;
    setState(() {
      _nombreCtrl.text   = data['nombre']   ?? '';
      _emailCtrl.text    = data['email']    ?? '';
      _telefonoCtrl.text = data['telefono'] ?? '';
    });
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onChanged);
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Mi Perfil',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: const Color(0xFF6A1B9A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<AppAuthProvider>(
        builder: (context, auth, _) {
          final data = auth.currentUserData;
          if (data == null) {
            return const Center(child: CircularProgressIndicator(
                color: Color(0xFF6A1B9A)));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _header(data),
              const SizedBox(height: 16),
              if (!_editando) _infoSection(),
              if (_editando)  _editSection(auth),
              const SizedBox(height: 16),
              if (auth.userRole == 'cliente') _upgradeSection(auth),
              const SizedBox(height: 16),
              _acciones(auth),
            ]),
          );
        },
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _header(Map<String, dynamic> data) {
    final nombre = data['nombre'] ?? 'Usuario';
    final email  = data['email']  ?? '';
    final foto   = data['fotoPerfil'];
    final rol    = (data['rol'] ?? 'cliente').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: [
        ClipOval(
          child: Container(
            width: 80, height: 80,
            color: Colors.white.withValues(alpha: 0.15),
            child: foto != null
                ? NetworkImageWithFallback(
                    imageUrl: foto, width: 80, height: 80, fit: BoxFit.cover,
                    errorWidget: const Icon(Icons.person_rounded,
                        size: 45, color: Colors.white))
                : const Icon(Icons.person_rounded,
                    size: 45, color: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        Text(nombre,
            style: const TextStyle(color: Colors.white, fontSize: 20,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(email,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13)),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(rol.toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ── Info (solo lectura) ───────────────────────────────────────────────────

  Widget _infoSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15)],
      ),
      child: Column(children: [
        _infoTile(Icons.person_rounded,  'Nombre Completo', _nombreCtrl.text),
        _div(),
        _infoTile(Icons.email_rounded,   'Correo Electrónico', _emailCtrl.text),
        _div(),
        _infoTile(Icons.phone_rounded,   'Teléfono', _telefonoCtrl.text),
      ]),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    final display = value.isEmpty ? 'No registrado' : value;
    final empty   = value.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF3E5F5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF6A1B9A), size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey[500], fontSize: 11,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(display,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
                  color: empty ? Colors.grey[400] : Colors.grey[800],
                  fontStyle: empty ? FontStyle.italic : FontStyle.normal,
                )),
          ],
        )),
      ]),
    );
  }

  Widget _div() => Divider(height: 1, indent: 70, color: Colors.grey[200]);

  // ── Edición ───────────────────────────────────────────────────────────────

  Widget _editSection(AppAuthProvider auth) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15)],
      ),
      child: Column(children: [
        CustomTextField(label: 'Nombre Completo', controller: _nombreCtrl,
            prefixIcon: const Icon(Icons.person_outline)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Correo Electrónico', controller: _emailCtrl,
            readOnly: true, prefixIcon: const Icon(Icons.email_outlined)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Teléfono', controller: _telefonoCtrl,
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: () => setState(() { _editando = false; _cargar(); }),
            child: const Text('Cancelar'),
          )),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6A1B9A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => _guardar(auth),
            child: const Text('Guardar'),
          )),
        ]),
      ]),
    );
  }

  // ── Upgrade ───────────────────────────────────────────────────────────────

  Widget _upgradeSection(AppAuthProvider auth) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade700, Colors.deepPurple.shade400],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('¿Quieres ganar dinero?',
            style: TextStyle(color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Regístrate como vendedor o repartidor y empieza a trabajar con nosotros.',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: ElevatedButton(
            onPressed: () => _showUpgradeDialog(auth, UserRole.comerciante),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: Colors.deepPurple),
            child: const Text('Ser Vendedor'),
          )),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton(
            onPressed: () => _showUpgradeDialog(auth, UserRole.repartidor),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: Colors.deepPurple),
            child: const Text('Ser Repartidor'),
          )),
        ]),
      ]),
    );
  }

  // ── Acciones ──────────────────────────────────────────────────────────────

  Widget _acciones(AppAuthProvider auth) {
    return Column(children: [
      if (!_editando)
        CustomButton(
          label: 'Editar Perfil',
          onPressed: () => setState(() => _editando = true),
        ),
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: () => _showLogoutDialog(auth),
        icon: const Icon(Icons.logout, color: Colors.red),
        label: const Text('Cerrar Sesión',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      ),
    ]);
  }

  Future<void> _guardar(AppAuthProvider auth) async {
    final success = await auth.updateProfile(
      nombre:   _nombreCtrl.text.trim(),
      telefono: _telefonoCtrl.text.trim(),
    );
    if (!mounted) return;
    if (success) setState(() => _editando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? 'Perfil actualizado' :
          auth.errorMessage ?? 'Error al actualizar'),
      backgroundColor: success ? Colors.green : Colors.red,
    ));
  }

  void _showLogoutDialog(AppAuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que quieres salir?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              auth.logout(context);
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
            },
            child: const Text('Salir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showUpgradeDialog(AppAuthProvider auth, UserRole role) {
    final businessNameCtrl = TextEditingController();
    final rucCtrl          = TextEditingController();
    final placaCtrl        = TextEditingController();
    final licenciaCtrl     = TextEditingController();
    String tipoVehiculo    = 'moto';
    final formKey          = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(role == UserRole.comerciante
              ? 'Registrar Tienda' : 'Registrarse como Repartidor'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (role == UserRole.comerciante) ...[
                  CustomTextField(label: 'Nombre del Negocio',
                      controller: businessNameCtrl),
                  const SizedBox(height: 15),
                  CustomTextField(label: 'RUC / NIT del negocio',
                      controller: rucCtrl),
                ] else ...[
                  DropdownButtonFormField<String>(
                    initialValue: tipoVehiculo,
                    decoration: InputDecoration(
                      labelText: 'Tipo de Vehículo',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: ['moto', 'bicicleta', 'auto', 'camion']
                        .map((t) => DropdownMenuItem(
                            value: t, child: Text(t.toUpperCase())))
                        .toList(),
                    onChanged: (val) =>
                        setDialogState(() => tipoVehiculo = val!),
                  ),
                  const SizedBox(height: 15),
                  CustomTextField(label: 'Placa', controller: placaCtrl),
                  const SizedBox(height: 15),
                  CustomTextField(label: 'Licencia', controller: licenciaCtrl),
                ],
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final success = await auth.upgradeAccount(
                    nuevoRol: role,
                    businessName: businessNameCtrl.text,
                    ruc: rucCtrl.text,
                    placaVehiculo: placaCtrl.text,
                    numeroLicencia: licenciaCtrl.text,
                    tipoVehiculo: tipoVehiculo,
                  );
                  if (success && mounted) {
                    navigator.pop();
                    messenger.showSnackBar(const SnackBar(
                      content: Text('Solicitud enviada. Tu cuenta será verificada.'),
                    ));
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
              child: const Text('Enviar Solicitud',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
