import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'location_service.dart';
import 'directions_service.dart';
import 'order_service.dart';

class ShippingCostResult {
  final double cost;
  final double distanceKm;
  final String distanceText;
  final String durationText;
  final String distanceCategory;
  final bool googleMapsRoute;
  final String message;

  ShippingCostResult({
    required this.cost,
    required this.distanceKm,
    required this.distanceText,
    required this.durationText,
    required this.distanceCategory,
    required this.googleMapsRoute,
    required this.message,
  });
}

class ShippingCostService {
  final LocationService _locationService;
  final DirectionsService _directionsService;
  final OrderService _orderService;

  ShippingCostService({
    LocationService? locationService,
    DirectionsService? directionsService,
    OrderService? orderService,
  })  : _locationService = locationService ?? LocationService(),
        _directionsService = directionsService ?? DirectionsService(),
        _orderService = orderService ?? OrderService();

  Future<ShippingCostResult> calcularCostoEnvio({
    required String comercianteId,
    required double destinoLatitud,
    required double destinoLongitud,
  }) async {
    final ubicacionComerciante = await _locationService.obtenerUbicacionUsuario(comercianteId);
    if (ubicacionComerciante == null) {
      return ShippingCostResult(
        cost: OrderService.costoEnvioBase,
        distanceKm: 0.0,
        distanceText: 'N/A',
        durationText: 'N/A',
        distanceCategory: _orderService.obtenerCategoriaViaje(0.0),
        googleMapsRoute: false,
        message: 'No se encontró la ubicación del comercio. Se aplica costo base de envío.',
      );
    }

    final origin = LatLng(ubicacionComerciante.latitud, ubicacionComerciante.longitud);
    try {
      final routeInfo = await _directionsService.fetchRouteInfo(
        origin: origin,
        destination: LatLng(destinoLatitud, destinoLongitud),
        includePolyline: false,
      );
      final cost = _orderService.calcularCostoEnvio(routeInfo.distanceKm);
      final category = _orderService.obtenerCategoriaViaje(routeInfo.distanceKm);
      return ShippingCostResult(
        cost: cost,
        distanceKm: routeInfo.distanceKm,
        distanceText: routeInfo.distanceText,
        durationText: routeInfo.durationText,
        distanceCategory: category,
        googleMapsRoute: true,
        message: 'Costo calculado según ruta de Google Maps.',
      );
    } catch (error) {
      final distanceKm = await _locationService.getDistance(
        origin.latitude,
        origin.longitude,
        destinoLatitud,
        destinoLongitud,
      );
      final cost = _orderService.calcularCostoEnvio(distanceKm);
      final category = _orderService.obtenerCategoriaViaje(distanceKm);
      return ShippingCostResult(
        cost: cost,
        distanceKm: distanceKm,
        distanceText: '${distanceKm.toStringAsFixed(2)} km',
        durationText: 'N/A',
        distanceCategory: category,
        googleMapsRoute: false,
        message: 'No se pudo calcular la ruta de Google Maps. Se usó distancia directa.',
      );
    }
  }
}
