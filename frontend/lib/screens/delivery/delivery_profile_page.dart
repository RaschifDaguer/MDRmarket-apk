import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/network_image_with_fallback.dart';
import '../../services/api_service.dart';

class DeliveryProfilePage extends StatefulWidget {
  const DeliveryProfilePage({super.key});

  @override
  State<DeliveryProfilePage> createState() => _DeliveryProfilePageState();
}

class _DeliveryProfilePageState extends State<DeliveryProfilePage> {
  late TextEditingController _nombreCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _telefonoCtrl;
  late TextEditingController _placaCtrl;
  String _tipoVehiculo = 'moto';
  bool _editando = false;

  late AppAuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _nombreCtrl   = TextEditingController();
    _emailCtrl    = TextEditingController();
    _telefonoCtrl = TextEditingController();
    _placaCtrl    = TextEditingController();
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
      _placaCtrl.text    = data['placa'] ?? data['placaVehiculo'] ?? '';
      _tipoVehiculo      = data['tipoVehiculo']?.toString() ?? data['tipo']?.toString() ?? 'moto';
    });
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onChanged);
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    _placaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Mi Perfil',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<AppAuthProvider>(
        builder: (context, auth, _) {
          final data = auth.currentUserData;
          if (data == null) {
            return const Center(child: CircularProgressIndicator(
                color: Color(0xFF1A237E)));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _header(data),
              const SizedBox(height: 16),
              _statsRow(data),
              const SizedBox(height: 16),
              if (!_editando) _infoSection(data),
              if (_editando)  _editSection(auth),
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
    final nombre = data['nombre'] ?? 'Repartidor';
    final email  = data['email']  ?? '';
    final foto   = data['fotoPerfil'];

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
        ClipOval(
          child: Container(
            width: 80, height: 80,
            color: Colors.white.withValues(alpha: 0.15),
            child: foto != null
                ? NetworkImageWithFallback(
                    imageUrl: foto, width: 80, height: 80, fit: BoxFit.cover,
                    errorWidget: const Icon(Icons.delivery_dining_rounded,
                        size: 45, color: Colors.white))
                : const Icon(Icons.delivery_dining_rounded,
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
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_vehicleIcon(_tipoVehiculo), color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text('Repartidor · ${_tipoVehiculo.toUpperCase()}',
                style: const TextStyle(color: Colors.white, fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  // ── Stats ─────────────────────────────────────────────────────────────────

  Widget _statsRow(Map<String, dynamic> data) {
    final rating = (data['rating_promedio'] ?? data['ratingPromedio'] ?? 0).toString();
    final total  = (data['total_calificaciones'] ?? data['totalCalificaciones'] ?? 0).toString();

    return Row(children: [
      Expanded(child: _statCard(Icons.star_rounded, 'Rating', rating,
          const Color(0xFFFFF8E1), const Color(0xFFF57F17))),
      const SizedBox(width: 10),
      Expanded(child: _statCard(Icons.reviews_rounded, 'Calificaciones', total,
          const Color(0xFFE8F5E9), const Color(0xFF2E7D32))),
      const SizedBox(width: 10),
      Expanded(child: _statCard(_vehicleIcon(_tipoVehiculo), 'Vehículo',
          _tipoVehiculo.toUpperCase(),
          const Color(0xFFE8EAF6), const Color(0xFF1A237E))),
    ]);
  }

  Widget _statCard(IconData icon, String label, String value,
      Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8)],
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: fg, size: 20),
        ),
        const SizedBox(height: 8),
        Text(value,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: fg)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(color: Colors.grey[500], fontSize: 10)),
      ]),
    );
  }

  // ── Info (solo lectura) ───────────────────────────────────────────────────

  Widget _infoSection(Map<String, dynamic> data) {
    final placa = data['placa'] ?? data['placaVehiculo'] ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15)],
      ),
      child: Column(children: [
        _infoTile(Icons.person_rounded,      'Nombre Completo', _nombreCtrl.text),
        _div(),
        _infoTile(Icons.email_rounded,       'Correo Electrónico', _emailCtrl.text),
        _div(),
        _infoTile(Icons.phone_rounded,       'Teléfono', _telefonoCtrl.text),
        _div(),
        _infoTile(_vehicleIcon(_tipoVehiculo), 'Tipo de Vehículo',
            _tipoVehiculo.toUpperCase()),
        _div(),
        _infoTile(Icons.confirmation_number_rounded, 'Placa', placa),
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
        CustomTextField(label: 'Nombre Completo', controller: _nombreCtrl,
            prefixIcon: const Icon(Icons.person_outline)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Correo Electrónico', controller: _emailCtrl,
            readOnly: true, prefixIcon: const Icon(Icons.email_outlined)),
        const SizedBox(height: 15),
        CustomTextField(label: 'Teléfono', controller: _telefonoCtrl,
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined)),
        const SizedBox(height: 15),
        DropdownButtonFormField<String>(
          initialValue: _tipoVehiculo,
          decoration: InputDecoration(
            labelText: 'Tipo de Vehículo',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: Icon(_vehicleIcon(_tipoVehiculo)),
          ),
          items: ['moto', 'bicicleta', 'auto', 'camion']
              .map((t) => DropdownMenuItem(value: t, child: Text(t.toUpperCase())))
              .toList(),
          onChanged: (val) { if (val != null) setState(() => _tipoVehiculo = val); },
        ),
        const SizedBox(height: 15),
        CustomTextField(label: 'Placa del Vehículo', controller: _placaCtrl,
            prefixIcon: const Icon(Icons.confirmation_number_outlined)),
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
      if (!_editando) ...[
        CustomButton(
          label: 'Editar Perfil',
          onPressed: () => setState(() => _editando = true),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showComentarios(auth),
            icon: const Icon(Icons.rate_review_rounded, size: 18),
            label: const Text('Ver comentarios de clientes'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF1A237E),
              side: const BorderSide(color: Color(0xFF1A237E)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: () => _showLogoutDialog(auth),
        icon: const Icon(Icons.logout, color: Colors.red),
        label: const Text('Cerrar Sesión',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      ),
    ]);
  }

  void _showComentarios(AppAuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (ctx, scrollCtrl) => FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchComentarios(auth.userId),
          builder: (_, snap) {
            return Column(children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Comentarios de Clientes',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 20),
              if (snap.connectionState == ConnectionState.waiting)
                const Expanded(child: Center(child: CircularProgressIndicator(
                    color: Color(0xFF1A237E))))
              else if (!snap.hasData || snap.data!.isEmpty)
                Expanded(child: Center(child: Column(
                    mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[300]),
                  const SizedBox(height: 10),
                  Text('Sin comentarios aún',
                      style: TextStyle(color: Colors.grey[500])),
                ])))
              else
                Expanded(child: ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) {
                    final c = snap.data![i];
                    final estrellas = (c['estrellas_repartidor'] ?? c['estrellas_producto'] ?? 0) as int;
                    final comentario = c['comentario']?.toString() ?? '';
                    final nombre = c['nombre_usuario']?.toString() ?? 'Cliente';
                    final fecha = c['created_at']?.toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6)],
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          CircleAvatar(radius: 14,
                            backgroundColor: const Color(0xFFE8EAF6),
                            child: Text(nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                                style: const TextStyle(color: Color(0xFF1A237E),
                                    fontWeight: FontWeight.bold, fontSize: 12))),
                          const SizedBox(width: 8),
                          Expanded(child: Text(nombre,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                          ...List.generate(5, (s) => Icon(
                            s < estrellas ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: Colors.amber, size: 14)),
                        ]),
                        if (comentario.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(comentario, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                        ],
                        if (fecha != null) ...[
                          const SizedBox(height: 6),
                          Text(_formatFecha(fecha),
                              style: TextStyle(color: Colors.grey[400], fontSize: 10)),
                        ],
                      ]),
                    );
                  },
                )),
            ]);
          },
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchComentarios(String? userId) async {
    if (userId == null) return [];
    try {
      final res = await ApiService().dio.get('/calificaciones/producto',
          queryParameters: {'repartidor_id': userId});
      final data = res.data;
      if (data is Map && data['data'] is List) {
        return (data['data'] as List).cast<Map<String, dynamic>>();
      }
      if (data is List) return data.cast<Map<String, dynamic>>();
      return [];
    } catch (_) {
      return [];
    }
  }

  String _formatFecha(String raw) {
    try {
      final f = DateTime.parse(raw).toLocal();
      final diff = DateTime.now().difference(f);
      if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
      if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
      if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
      return '${f.day}/${f.month}/${f.year}';
    } catch (_) {
      return raw;
    }
  }

  Future<void> _guardar(AppAuthProvider auth) async {
    final success = await auth.updateProfile(
      nombre:       _nombreCtrl.text.trim(),
      telefono:     _telefonoCtrl.text.trim(),
      tipoVehiculo: _tipoVehiculo,
      placa:        _placaCtrl.text.trim(),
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
        content: const Text('¿Deseas desconectarte del sistema?'),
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

  IconData _vehicleIcon(String tipo) {
    switch (tipo) {
      case 'bicicleta': return Icons.pedal_bike_rounded;
      case 'auto':      return Icons.directions_car_rounded;
      case 'camion':    return Icons.local_shipping_rounded;
      default:          return Icons.two_wheeler_rounded;
    }
  }
}
