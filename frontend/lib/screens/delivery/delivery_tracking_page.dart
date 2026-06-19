import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../models/pedido_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/directions_service.dart';
import '../../services/location_service.dart';

class DeliveryTrackingPage extends StatefulWidget {
  const DeliveryTrackingPage({super.key});

  @override
  State<DeliveryTrackingPage> createState() => _DeliveryTrackingPageState();
}

class _DeliveryTrackingPageState extends State<DeliveryTrackingPage> {
  final LocationService _locationService = LocationService();
  final DirectionsService _directionsService = DirectionsService();

  bool _isLoading = true;
  String? _errorMessage;
  Pedido? _activeOrder;
  LatLng? _driverLocation;
  LatLng? _destinationLocation;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  GoogleMapController? _mapController;
  StreamSubscription<Position>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initializeTracking);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initializeTracking() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = context.read<AppAuthProvider>();
      final orderProvider = context.read<OrderProvider>();

      if (authProvider.userId != null) {
        await orderProvider.cargarPedidosRepartidor(authProvider.userId!);
      }

      final activeOrders = orderProvider.pedidosRepartidor.where(
        (pedido) => pedido.estado == EstadoPedido.listo || pedido.estado == EstadoPedido.en_camino,
      );

      if (activeOrders.isEmpty) {
        setState(() {
          _errorMessage = 'No hay entregas activas para rastrear en este momento.';
          _isLoading = false;
        });
        return;
      }

      _activeOrder = activeOrders.first;

      if (_activeOrder!.latitudEntrega == null || _activeOrder!.longitudEntrega == null) {
        setState(() {
          _errorMessage = 'La entrega no tiene coordenadas de destino disponibles.';
          _isLoading = false;
        });
        return;
      }

      _destinationLocation = LatLng(
        _activeOrder!.latitudEntrega!,
        _activeOrder!.longitudEntrega!,
      );

      final currentLocation = await _locationService.getCurrentLocation();
      if (currentLocation == null) {
        setState(() {
          _errorMessage = 'No se pudo obtener la ubicación actual. Verifica los permisos.';
          _isLoading = false;
        });
        return;
      }

      _driverLocation = LatLng(currentLocation.latitude, currentLocation.longitude);
      await _locationService.actualizarUbicacionRepartidor(
        repartidorId: authProvider.userId!,
        latitud: currentLocation.latitude,
        longitud: currentLocation.longitude,
      );

      await _updateRoute();
      _subscribeLocationUpdates(authProvider.userId!);
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al cargar el rastreo: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _subscribeLocationUpdates(String repartidorId) async {
    _positionSubscription?.cancel();
    _positionSubscription = _locationService
        .getLocationUpdates(distanceFilter: 20, intervalDuration: 5000)
        .listen((position) async {
      if (!mounted) return;
      final currentLocation = LatLng(position.latitude, position.longitude);
      setState(() {
        _driverLocation = currentLocation;
      });

      await _locationService.actualizarUbicacionRepartidor(
        repartidorId: repartidorId,
        latitud: position.latitude,
        longitud: position.longitude,
      );

      await _updateMarkers();
    }, onError: (error) {
      debugPrint('Error en actualización de ubicación: $error');
    });
  }

  Future<void> _updateRoute() async {
    if (_driverLocation == null || _destinationLocation == null) return;
    await _updateMarkers();

    try {
      final routePoints = await _directionsService.fetchRoute(
        origin: _driverLocation!,
        destination: _destinationLocation!,
      );

      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('delivery_route'),
            color: Colors.deepPurple,
            width: 5,
            points: routePoints,
          ),
        };
      });
      _moveCameraToBounds();
    } catch (e) {
      setState(() {
        _errorMessage = 'No se pudo obtener la ruta: $e';
      });
    }
  }

  Future<void> _updateMarkers() async {
    if (_driverLocation == null || _destinationLocation == null) return;

    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('driver'),
          position: _driverLocation!,
          infoWindow: const InfoWindow(title: 'Repartidor', snippet: 'Tu ubicación actual'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
        Marker(
          markerId: const MarkerId('destination'),
          position: _destinationLocation!,
          infoWindow: InfoWindow(title: 'Destino', snippet: _activeOrder?.direccionEntrega ?? ''),
        ),
      };
    });
  }

  void _moveCameraToBounds() {
    if (_mapController == null || _driverLocation == null || _destinationLocation == null) return;

    final southwest = LatLng(
      _driverLocation!.latitude < _destinationLocation!.latitude
          ? _driverLocation!.latitude
          : _destinationLocation!.latitude,
      _driverLocation!.longitude < _destinationLocation!.longitude
          ? _driverLocation!.longitude
          : _destinationLocation!.longitude,
    );
    final northeast = LatLng(
      _driverLocation!.latitude > _destinationLocation!.latitude
          ? _driverLocation!.latitude
          : _destinationLocation!.latitude,
      _driverLocation!.longitude > _destinationLocation!.longitude
          ? _driverLocation!.longitude
          : _destinationLocation!.longitude,
    );

    final bounds = LatLngBounds(southwest: southwest, northeast: northeast);
    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 64));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rastreo en Vivo'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _initializeTracking,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_driverLocation == null || _destinationLocation == null || _activeOrder == null) {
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
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
              _moveCameraToBounds();
            },
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pedido: ${_activeOrder!.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Estado: ${_activeOrder!.estado.displayName}'),
              const SizedBox(height: 8),
              Text('Destino: ${_activeOrder!.direccionEntrega ?? 'Sin dirección especificada'}'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _initializeTracking,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar rastreo'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
