import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/pedido_model.dart';
import '../../services/directions_service.dart';
import '../../services/location_service.dart';

class OrderTrackingPage extends StatefulWidget {
  final Pedido pedido;

  const OrderTrackingPage({super.key, required this.pedido});

  @override
  State<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  final LocationService _locationService = LocationService();
  final DirectionsService _directionsService = DirectionsService();

  bool _isLoading = true;
  String? _errorMessage;
  LatLng? _driverLocation;
  LatLng? _destinationLocation;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initializeTracking);
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initializeTracking() async {
    if (widget.pedido.latitudEntrega == null || widget.pedido.longitudEntrega == null) {
      setState(() {
        _errorMessage = 'Este pedido no tiene coordenadas de entrega disponibles.';
        _isLoading = false;
      });
      return;
    }

    if (widget.pedido.repartidorId == null || widget.pedido.repartidorId!.isEmpty) {
      setState(() {
        _errorMessage = 'El pedido aún no tiene repartidor asignado.';
        _isLoading = false;
      });
      return;
    }

    _destinationLocation = LatLng(widget.pedido.latitudEntrega!, widget.pedido.longitudEntrega!);

    try {
      final repartidorUbicacion = await _locationService.obtenerUbicacionRepartidor(widget.pedido.repartidorId!);
      if (repartidorUbicacion == null) {
        setState(() {
          _errorMessage = 'No se pudo obtener la ubicación del repartidor aún.';
          _isLoading = false;
        });
        return;
      }

      _driverLocation = LatLng(repartidorUbicacion['latitud']!, repartidorUbicacion['longitud']!);
      await _updateMapContent();
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al cargar la ruta: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateMapContent() async {
    if (_driverLocation == null || _destinationLocation == null) return;

    final markers = {
      Marker(
        markerId: const MarkerId('driver'),
        position: _driverLocation!,
        infoWindow: const InfoWindow(title: 'Repartidor', snippet: 'Posición actual'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
      Marker(
        markerId: const MarkerId('destination'),
        position: _destinationLocation!,
        infoWindow: const InfoWindow(title: 'Destino', snippet: 'Dirección de entrega'),
      ),
    };

    try {
      final routePoints = await _directionsService.fetchRoute(
        origin: _driverLocation!,
        destination: _destinationLocation!,
      );

      setState(() {
        _markers = markers;
        _polylines = {
          Polyline(
            polylineId: const PolylineId('route'),
            width: 5,
            color: Colors.deepPurple,
            points: routePoints,
          ),
        };
      });
    } catch (e) {
      setState(() {
        _markers = markers;
        _polylines = {};
        _errorMessage = 'No se pudo calcular la ruta: $e';
      });
    }
  }

  void _moveCameraToBounds() {
    if (_mapController == null || _driverLocation == null || _destinationLocation == null) return;
    final bounds = LatLngBounds(
      southwest: LatLng(
        _driverLocation!.latitude < _destinationLocation!.latitude ? _driverLocation!.latitude : _destinationLocation!.latitude,
        _driverLocation!.longitude < _destinationLocation!.longitude ? _driverLocation!.longitude : _destinationLocation!.longitude,
      ),
      northeast: LatLng(
        _driverLocation!.latitude > _destinationLocation!.latitude ? _driverLocation!.latitude : _destinationLocation!.latitude,
        _driverLocation!.longitude > _destinationLocation!.longitude ? _driverLocation!.longitude : _destinationLocation!.longitude,
      ),
    );
    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rastreo de Pedido'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });
                  _initializeTracking();
                },
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_driverLocation == null || _destinationLocation == null) {
      return const Center(
        child: Text('No hay datos de seguimiento disponibles.'),
      );
    }

    return Column(
      children: [
        Expanded(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: _driverLocation!, zoom: 14),
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: false,
            zoomControlsEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
              _moveCameraToBounds();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pedido ${widget.pedido.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Estado: ${widget.pedido.estado.displayName}'),
              const SizedBox(height: 8),
              Text('Destino: ${widget.pedido.direccionEntrega ?? 'Sin dirección'}'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  setState(() => _isLoading = true);
                  await _initializeTracking();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar ubicación'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
