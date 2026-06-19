import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../screens/client/delivery_rating_page.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  TrackingPage v4 — Lógica reestructurada desde cero.
//
//  NUEVA LÓGICA:
//  1. Obtiene la polyline de la ruta REAL (Routes API) UNA sola vez → visual
//  2. Pollea el BACKEND cada 4s (GET /pedidos/{id}/seguimiento-gps)
//     → recibe: posición actual del rider, estado, ETA, origen, destino
//  3. El frontend SOLO muestra lo que el backend dice — no simula nada local
//  4. Si el backend no responde, usa fallback local como último recurso
//
//  UI: Stack con mapa fullscreen + panel flotante DraggableScrollableSheet
// ═══════════════════════════════════════════════════════════════════════════

class TrackingPage extends StatefulWidget {
  final String  pedidoId;
  final LatLng? comercioUbicacion;
  final LatLng? clienteUbicacion;
  final String  rol;
  final String  estadoPedido;
  final bool    esVistaVendedor;

  const TrackingPage({
    super.key,
    required this.pedidoId,
    this.comercioUbicacion,
    this.clienteUbicacion,
    this.rol             = 'Cliente',
    this.estadoPedido    = 'En Camino',
    this.esVistaVendedor = false,
  });

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {

  static const _apiKey = 'AIzaSyCNUsAhExPgVUyS_onGyhOW-VxS-gXC5Ss';

  // Mapa
  GoogleMapController? _mapCtrl;
  Set<Marker>   _markers   = {};
  Set<Polyline> _polylines = {};
  late LatLng _center;
  bool _cameraFitted = false;

  // Datos del backend
  LatLng _origen      = const LatLng(-17.7761, -63.1952);
  LatLng _destino     = const LatLng(-17.7963, -63.1672);
  LatLng _riderPos    = const LatLng(-17.7761, -63.1952);
  String _estado      = 'pendiente';
  String _estadoLabel = 'Preparando...';
  int    _estadoPaso  = 0;
  String _eta         = '--';
  String _repartidorNombre = 'Repartidor';
  String? _repartidorTel;
  String _repartidorTipo = 'moto';
  bool _delivered  = false;
  bool _ratingDone = false;

  // Polling
  Timer? _pollTimer;
  bool _firstPollDone = false;

  // Panel — ValueNotifier para NO rebuild del mapa
  final _panelN = ValueNotifier<_PData>(_PData.initial());

  @override
  void initState() {
    super.initState();
    _center = widget.comercioUbicacion ?? _origen;
    _markers = _mkMarkers();
    _polylines = _mkFallbackPoly();
    _boot();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _panelN.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  LÓGICA NUEVA: Boot → fetch route visual → poll backend
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _boot() async {
    // 1. Primera consulta al backend para obtener origen/destino reales
    await _pollBackend();
    // 2. Fetch ruta visual (polyline por calles) — UNA sola vez
    await _fetchRoutePolyline();
    // 3. Iniciar polling periódico
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollBackend());
  }

  /// Consulta GET /pedidos/{id}/seguimiento-gps y actualiza TODO desde el backend
  Future<void> _pollBackend() async {
    final id = widget.pedidoId;
    if (id.isEmpty || id == 'pedido_desconocido') {
      if (!_firstPollDone) _useFallback();
      return;
    }

    try {
      final res = await ApiService().dio.get('/pedidos/$id/seguimiento-gps');
      final data = res.data;
      if (data == null || data['status'] != 'success' || !mounted) return;

      // Extraer coords
      final origenData  = data['origen']  as Map<String, dynamic>?;
      final destinoData = data['destino'] as Map<String, dynamic>?;
      final riderData   = data['repartidor_ubicacion'] as Map<String, dynamic>?;
      final repartidor  = data['repartidor'] as Map<String, dynamic>?;

      if (origenData != null) {
        final lat = (origenData['lat'] as num?)?.toDouble();
        final lng = (origenData['lng'] as num?)?.toDouble();
        if (lat != null && lng != null && lat.abs() > 0.001) _origen = LatLng(lat, lng);
      }

      if (destinoData != null) {
        final lat = (destinoData['lat'] as num?)?.toDouble();
        final lng = (destinoData['lng'] as num?)?.toDouble();
        if (lat != null && lng != null && lat.abs() > 0.001) _destino = LatLng(lat, lng);
      }

      if (riderData != null) {
        final lat = (riderData['lat'] as num?)?.toDouble();
        final lng = (riderData['lng'] as num?)?.toDouble();
        if (lat != null && lng != null && lat.abs() > 0.001) _riderPos = LatLng(lat, lng);
        _repartidorNombre = riderData['nombre']?.toString() ?? 'Repartidor';
        _repartidorTel    = riderData['telefono']?.toString();
        _repartidorTipo   = riderData['tipo']?.toString() ?? _repartidorTipo;
      }

      if (repartidor != null) {
        _repartidorNombre = repartidor['nombre']?.toString() ?? _repartidorNombre;
        _repartidorTel    = repartidor['telefono']?.toString() ?? _repartidorTel;
        _repartidorTipo   = repartidor['tipo']?.toString() ?? _repartidorTipo;
      }

      _estado      = data['estado']?.toString() ?? 'pendiente';
      _estadoLabel = data['estado_label']?.toString() ?? _estado;
      _estadoPaso  = (data['estado_paso'] as num?)?.toInt() ?? 0;
      _eta         = data['eta']?.toString() ?? '--';
      _delivered   = _estadoPaso >= 5;

      final progreso   = (data['progreso'] as num?)?.toInt() ?? 0;
      final distKm     = (data['distancia_km'] as num?)?.toDouble() ?? 0;
      final velocidad  = (data['velocidad_kmh'] as num?)?.toInt() ?? 0;

      // Actualizar UI
      setState(() => _markers = _mkMarkers());
      _panelN.value = _PData(
        label: _estadoLabel, eta: _eta, paso: _estadoPaso,
        delivered: _delivered, nombre: _repartidorNombre, tel: _repartidorTel,
        progreso: progreso, distKm: distKm, velocidad: velocidad,
        tipoVehiculo: _repartidorTipo,
      );

      if (!_firstPollDone) {
        _firstPollDone = true;
        if (!_cameraFitted) _fitCamera([_origen, _riderPos, _destino]);
      }

      if (_delivered) {
        _pollTimer?.cancel();
        if (mounted) {
          context.read<NotificationProvider>().notificarEntrega(widget.pedidoId);
        }
        _goToRating();
      }
    } catch (e) {
      debugPrint('[Tracking] pollBackend: $e');
      if (!_firstPollDone) _useFallback();
    }
  }

  void _useFallback() {
    _firstPollDone = true;
    if (widget.comercioUbicacion != null) _origen = widget.comercioUbicacion!;
    if (widget.clienteUbicacion != null)  _destino = widget.clienteUbicacion!;
    _riderPos = _origen;
    setState(() => _markers = _mkMarkers());
    _panelN.value = _PData(
      label: 'En camino', eta: '~15 min', paso: 1,
      delivered: false, nombre: 'Repartidor', tel: null,
    );
  }

  /// Fetch polyline visual desde Routes API — UNA sola vez
  Future<void> _fetchRoutePolyline() async {
    try {
      const url  = 'https://routes.googleapis.com/directions/v2:computeRoutes';
      const mask = 'routes.polyline.encodedPolyline';

      final res = await http.post(Uri.parse(url), headers: {
        'Content-Type':     'application/json',
        'X-Goog-Api-Key':   _apiKey,
        'X-Goog-FieldMask': mask,
      }, body: jsonEncode({
        'origin':      {'location': {'latLng': {'latitude': _origen.latitude, 'longitude': _origen.longitude}}},
        'destination': {'location': {'latLng': {'latitude': _destino.latitude, 'longitude': _destino.longitude}}},
        'travelMode': 'TWO_WHEELER',
      }));

      if (!mounted || res.statusCode != 200) return;
      final data   = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) return;
      final enc = routes[0]['polyline']?['encodedPolyline'] as String?;
      if (enc == null || enc.isEmpty) return;

      final pts = _decodePoly(enc);
      if (!mounted) return;
      setState(() {
        _polylines = {
          Polyline(polylineId: const PolylineId('route'),
              color: const Color(0xFF667EEA), width: 5, points: pts),
        };
      });
      _fitCamera(pts);
    } catch (e) {
      debugPrint('[Tracking] fetchRoutePolyline: $e');
    }
  }

  void _goToRating() {
    if (_ratingDone || widget.esVistaVendedor) return;
    _ratingDone = true;
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => DeliveryRatingPage(
          pedidoId: widget.pedidoId,
          repartidorNombre: _repartidorNombre,
        ),
      ));
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  Helpers de mapa
  // ═══════════════════════════════════════════════════════════════════════════

  static IconData _vehicleIcon(String tipo) {
    switch (tipo) {
      case 'bicicleta': return Icons.pedal_bike_rounded;
      case 'auto':      return Icons.directions_car_rounded;
      case 'camion':    return Icons.local_shipping_rounded;
      default:          return Icons.two_wheeler_rounded;
    }
  }

  double _vehicleHue() {
    switch (_repartidorTipo) {
      case 'bicicleta': return BitmapDescriptor.hueGreen;
      case 'auto':      return BitmapDescriptor.hueViolet;
      case 'camion':    return BitmapDescriptor.hueYellow;
      default:          return BitmapDescriptor.hueAzure; // moto
    }
  }

  Set<Marker> _mkMarkers() => {
    Marker(markerId: const MarkerId('rider'), position: _riderPos,
        icon: BitmapDescriptor.defaultMarkerWithHue(_vehicleHue()),
        infoWindow: InfoWindow(title: '$_repartidorNombre (${_repartidorTipo.toUpperCase()})')),
    Marker(markerId: const MarkerId('origen'), position: _origen,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        infoWindow: const InfoWindow(title: 'Comercio')),
    Marker(markerId: const MarkerId('destino'), position: _destino,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Tu dirección')),
  };

  Set<Polyline> _mkFallbackPoly() => {
    Polyline(polylineId: const PolylineId('fallback'), color: Colors.blue.shade400,
        width: 3, points: [_origen, _destino],
        patterns: [PatternItem.dash(10), PatternItem.gap(8)]),
  };

  void _fitCamera(List<LatLng> pts) {
    if (_cameraFitted || _mapCtrl == null || pts.isEmpty) return;
    _cameraFitted = true;
    var minLat = pts.first.latitude, maxLat = minLat;
    var minLng = pts.first.longitude, maxLng = minLng;
    for (final p in pts) {
      if (p.latitude  < minLat) minLat = p.latitude;
      if (p.latitude  > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    final c = LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
    final d = math.max((maxLat - minLat).abs(), (maxLng - minLng).abs());
    final z = d > 0 ? (math.log(360.0 / d) / math.ln2 - 0.5).clamp(10.0, 16.0) : 14.0;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted || _mapCtrl == null) return;
      _mapCtrl!.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(target: c, zoom: z)));
    });
  }

  List<LatLng> _decodePoly(String enc) {
    final out = <LatLng>[];
    int i = 0, lat = 0, lng = 0;
    while (i < enc.length) {
      int b, s = 0, r = 0;
      do { b = enc.codeUnitAt(i++) - 63; r |= (b & 0x1F) << s; s += 5; } while (b >= 0x20);
      lat += (r & 1) != 0 ? ~(r >> 1) : r >> 1;
      s = 0; r = 0;
      do { b = enc.codeUnitAt(i++) - 63; r |= (b & 0x1F) << s; s += 5; } while (b >= 0x20);
      lng += (r & 1) != 0 ? ~(r >> 1) : r >> 1;
      out.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return out;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  BUILD — UI idéntica, lógica nueva
  // ═══════════════════════════════════════════════════════════════════════════

  static const _mapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#212121"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#212121"}]},
    {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#2c2c2c"}]},
    {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#373737"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3c3c3c"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#000000"}]},
    {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#181818"}]}
  ]''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        // ── MAPA fullscreen ──
        Positioned.fill(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: _center, zoom: 13.5),
            onMapCreated: (c) => _mapCtrl = c,
            markers:   _markers,
            polylines: _polylines,
            style: _mapStyle,
            myLocationEnabled: false, zoomControlsEnabled: false,
            mapToolbarEnabled: false, compassEnabled: false,
            rotateGesturesEnabled: false, tiltGesturesEnabled: false,
          ),
        ),

        // ── Back button ──
        Positioned(
          top: MediaQuery.of(context).padding.top + 8, left: 12,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xE01A1A2E), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
            ),
          ),
        ),

        // ── Zoom controls ──
        Positioned(
          right: 12, top: MediaQuery.of(context).size.height * 0.35,
          child: Column(children: [
            _zoomBtn(Icons.add, () => _mapCtrl?.animateCamera(CameraUpdate.zoomIn())),
            const SizedBox(height: 6),
            _zoomBtn(Icons.remove, () => _mapCtrl?.animateCamera(CameraUpdate.zoomOut())),
          ]),
        ),

        // ── PANEL FLOTANTE ──
        DraggableScrollableSheet(
          initialChildSize: 0.42, minChildSize: 0.15, maxChildSize: 0.65,
          builder: (_, sc) => Container(
            decoration: const BoxDecoration(
              color: Color(0xF51A1A2E),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: ValueListenableBuilder<_PData>(
              valueListenable: _panelN,
              builder: (_, pd, __) => ListView(
                controller: sc,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),

                  const Text('Delivery Tracking',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  // Driver
                  _panel(Row(children: [
                    Container(width: 36, height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF667EEA), Color(0xFF764BA2)]),
                        borderRadius: BorderRadius.circular(18)),
                      child: Icon(_vehicleIcon(pd.tipoVehiculo), color: Colors.white, size: 18)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(pd.nombre, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      Text('${pd.tipoVehiculo.toUpperCase()} · ETA: ${pd.eta}', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                    ])),
                    if (pd.tel != null) ...[
                      IconButton(icon: const Icon(Icons.phone, color: Color(0xFF00E676), size: 18),
                          onPressed: () => launchUrl(Uri.parse('tel:${pd.tel}'))),
                      IconButton(icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF667EEA), size: 18),
                          onPressed: () => launchUrl(Uri.parse('https://wa.me/${pd.tel}'),
                              mode: LaunchMode.externalApplication)),
                    ],
                  ])),
                  const SizedBox(height: 8),

                  // Status
                  _panel(Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle,
                        color: pd.delivered ? const Color(0xFF00E676) : const Color(0xFFFFA500))),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(pd.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      Text(pd.delivered ? '¡Tu pedido fue entregado!' : 'Actualizando en tiempo real...',
                          style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                    ])),
                  ])),
                  const SizedBox(height: 8),

                  // Info grid
                  Row(children: [
                    _infoCard('Distancia', '${pd.distKm.toStringAsFixed(1)} km'),
                    const SizedBox(width: 6),
                    _infoCard('ETA', pd.eta),
                    const SizedBox(width: 6),
                    _infoCard('Velocidad', '${pd.velocidad} km/h'),
                    const SizedBox(width: 6),
                    _infoCard('Progreso', '${pd.progreso}%'),
                  ]),
                  const SizedBox(height: 8),

                  // Progress bar
                  ClipRRect(borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: (pd.progreso / 100).clamp(0.0, 1.0),
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF667EEA)),
                      minHeight: 4)),
                  const SizedBox(height: 12),

                  // Steps
                  ..._buildSteps(pd.paso),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _zoomBtn(IconData icon, VoidCallback onTap) => GestureDetector(onTap: onTap,
    child: Container(padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0xE01A1A2E), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: Colors.white, size: 18)));

  Widget _panel(Widget child) => Container(padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
    child: child);

  Widget _infoCard(String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8)),
      child: Column(children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 9, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    ),
  );

  List<Widget> _buildSteps(int current) {
    const steps = [
      ('Pendiente',                Icons.schedule),
      ('Confirmado',               Icons.check_circle_outline),
      ('Preparando',               Icons.restaurant),
      ('Listo para recoger',       Icons.inventory_2),
      ('En camino',                Icons.delivery_dining),
      ('Entregado',                Icons.home_rounded),
    ];
    final w = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      final done = current > i;
      final active = current == i;
      w.add(Row(children: [
        Container(width: 22, height: 22,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: done ? const Color(0xFF00E676) : active ? const Color(0xFFFFA500) : Colors.white10),
          child: Icon(done ? Icons.check : steps[i].$2, size: 12,
              color: (done || active) ? Colors.white : Colors.grey[600])),
        const SizedBox(width: 10),
        Text(steps[i].$1, style: TextStyle(fontSize: 12,
            color: (done || active) ? Colors.white : Colors.grey[600])),
      ]));
      if (i < steps.length - 1) w.add(Padding(padding: const EdgeInsets.only(left: 10),
        child: Container(width: 2, height: 14, color: done ? const Color(0xFF00E676) : Colors.white10)));
    }
    return w;
  }
}

class _PData {
  final String label, eta, nombre, tipoVehiculo;
  final String? tel;
  final int paso, progreso, velocidad;
  final double distKm;
  final bool delivered;
  const _PData({required this.label, required this.eta, required this.paso,
      required this.delivered, required this.nombre, this.tel,
      this.progreso = 0, this.distKm = 0, this.velocidad = 0,
      this.tipoVehiculo = 'moto'});
  factory _PData.initial() => const _PData(
      label: 'Conectando...', eta: '--', paso: 0, delivered: false, nombre: 'Repartidor');
}
