import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../services/api_service.dart';

class MerchantProfilePage extends StatefulWidget {
  const MerchantProfilePage({super.key});

  @override
  State<MerchantProfilePage> createState() => _MerchantProfilePageState();
}

class _MerchantProfilePageState extends State<MerchantProfilePage> {
  final _apiService = ApiService();

  late TextEditingController _negocioCtrl;
  late TextEditingController _rucCtrl;
  late TextEditingController _razonSocialCtrl;
  late TextEditingController _descripcionCtrl;
  late TextEditingController _telefonoCtrl;
  late TextEditingController _direccionCtrl;

  Map<String, dynamic>? _datos;
  bool _editando = false;

  @override
  void initState() {
    super.initState();
    _negocioCtrl     = TextEditingController();
    _rucCtrl         = TextEditingController();
    _razonSocialCtrl = TextEditingController();
    _descripcionCtrl = TextEditingController();
    _telefonoCtrl    = TextEditingController();
    _direccionCtrl   = TextEditingController();
    Future.microtask(() => _cargar());
  }

  Future<void> _cargar() async {
    final auth = context.read<AppAuthProvider>();
    if (auth.userId == null) return;
    final c = await _apiService.obtenerComerciante(auth.userId!);
    if (c == null || !mounted) return;
    final userData = auth.currentUserData ?? {};
    setState(() {
      _datos = {...c, 'email': userData['email'] ?? c['email'] ?? ''};
      _negocioCtrl.text     = c['nombreNegocio'] ?? c['nombre'] ?? '';
      _rucCtrl.text         = c['ruc'] ?? '';
      _razonSocialCtrl.text = c['razonSocial'] ?? '';
      _descripcionCtrl.text = c['descripcion'] ?? '';
      _telefonoCtrl.text    = c['telefono'] ?? userData['telefono'] ?? '';
      _direccionCtrl.text   = c['direccion'] ?? '';
    });
  }

  @override
  void dispose() {
    _negocioCtrl.dispose();
    _rucCtrl.dispose();
    _razonSocialCtrl.dispose();
    _descripcionCtrl.dispose();
    _telefonoCtrl.dispose();
    _direccionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Mi Negocio',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<AppAuthProvider>(
        builder: (context, auth, _) {
          if (_datos == null) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF1A237E)));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _header(),
              const SizedBox(height: 16),
              if (!_editando) _infoSection(),
              if (_editando) _editSection(auth),
              const SizedBox(height: 16),
              _acciones(auth),
            ]),
          );
        },
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _header() {
    final nombre = _datos?['nombreNegocio'] ?? _datos?['nombre'] ?? 'Mi Negocio';
    final email  = _datos?['email'] ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF283593)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.white.withValues(alpha: 0.15),
          child: const Icon(Icons.storefront_rounded, size: 45, color: Colors.white),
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
          child: const Text('Comerciante',
              style: TextStyle(color: Colors.white, fontSize: 11,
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
        _infoTile(Icons.store_rounded,       'Nombre Comercial', _negocioCtrl.text),
        _div(),
        _infoTile(Icons.badge_rounded,       'RUC / NIT',        _rucCtrl.text),
        _div(),
        _infoTile(Icons.business_rounded,    'Razón Social',     _razonSocialCtrl.text),
        _div(),
        _infoTile(Icons.phone_rounded,       'Teléfono',         _telefonoCtrl.text),
        _div(),
        _infoTile(Icons.location_on_rounded, 'Dirección',        _direccionCtrl.text),
        _div(),
        _infoTile(Icons.description_rounded, 'Descripción',      _descripcionCtrl.text),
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
            color: const Color(0xFFE8EAF6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF1A237E), size: 20),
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
        CustomTextField(label: 'Nombre Comercial', controller: _negocioCtrl,
            prefixIcon: const Icon(Icons.store)),
        const SizedBox(height: 15),
        CustomTextField(label: 'RUC / NIT', controller: _rucCtrl,
            prefixIcon: const Icon(Icons.badge)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Razón Social', controller: _razonSocialCtrl,
            prefixIcon: const Icon(Icons.business)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Teléfono', controller: _telefonoCtrl,
            prefixIcon: const Icon(Icons.phone),
            keyboardType: TextInputType.phone),
        const SizedBox(height: 15),
        CustomTextField(label: 'Dirección', controller: _direccionCtrl,
            prefixIcon: const Icon(Icons.location_on)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Descripción', controller: _descripcionCtrl,
            prefixIcon: const Icon(Icons.description), maxLines: 3),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: () => setState(() { _editando = false; _cargar(); }),
            child: const Text('Cancelar'),
          )),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A237E),
              foregroundColor: Colors.white,
            ),
            onPressed: () => _guardar(auth),
            child: const Text('Guardar'),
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
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (auth.userId == null) return;
      await _apiService.actualizarComercianteDetalles(auth.userId!, {
        'nombreNegocio': _negocioCtrl.text,
        'ruc':           _rucCtrl.text,
        'razonSocial':   _razonSocialCtrl.text,
        'descripcion':   _descripcionCtrl.text,
        'telefono':      _telefonoCtrl.text,
        'direccion':     _direccionCtrl.text,
      });
      if (mounted) {
        setState(() => _editando = false);
        _cargar();
        messenger.showSnackBar(const SnackBar(
            content: Text('Datos actualizados'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _showLogoutDialog(AppAuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que deseas cerrar sesión?'),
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
}
