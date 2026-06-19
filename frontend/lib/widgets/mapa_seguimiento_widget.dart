import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapaSeguimientoWidget extends StatefulWidget {
  final String rolContexto;
  final String estadoPedido;
  final LatLng? comercioUbicacionOverride;
  final LatLng? clienteUbicacionOverride;
  final String? pedidoId;
  final bool allowSelection;
  final ValueChanged<LatLng>? onLocationSelected;

  const MapaSeguimientoWidget({
    super.key,
    required this.rolContexto,
    this.estadoPedido = 'Pendiente',
    this.comercioUbicacionOverride,
    this.clienteUbicacionOverride,
    this.pedidoId,
    this.allowSelection = false,
    this.onLocationSelected,
  });

  @override
  State<MapaSeguimientoWidget> createState() => _MapaSeguimientoWidgetState();
}

class _MapaSeguimientoWidgetState extends State<MapaSeguimientoWidget> {
  static const _defaultCenter = LatLng(-17.7833, -63.1833);
  GoogleMapController? _mapCtrl;
  LatLng _center = _defaultCenter;
  Set<Marker> _markers = {};
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final ok = await Geolocator.isLocationServiceEnabled();
      if (ok) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm != LocationPermission.denied && perm != LocationPermission.deniedForever) {
          final pos = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 5));
          _center = LatLng(pos.latitude, pos.longitude);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return SizedBox(
      height: 200,
      child: GoogleMap(
        initialCameraPosition: CameraPosition(target: _center, zoom: 14),
        onMapCreated: (c) => _mapCtrl = c,
        markers: _markers,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        zoomControlsEnabled: true,
        mapToolbarEnabled: false,
        compassEnabled: false,
        gestureRecognizers: widget.allowSelection
            ? <Factory<OneSequenceGestureRecognizer>>{
                Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
              }
            : <Factory<OneSequenceGestureRecognizer>>{},
        onTap: widget.allowSelection
            ? (latLng) {
                setState(() {
                  _markers = {
                    Marker(
                      markerId: const MarkerId('selected'),
                      position: latLng,
                      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                      infoWindow: const InfoWindow(title: 'Ubicación de entrega'),
                    ),
                  };
                });
                widget.onLocationSelected?.call(latLng);
              }
            : null,
      ),
    );
  }
}

class EagerGestureRecognizer extends VerticalDragGestureRecognizer {
  @override
  void rejectGesture(int pointer) {
    acceptGesture(pointer);
  }
}
