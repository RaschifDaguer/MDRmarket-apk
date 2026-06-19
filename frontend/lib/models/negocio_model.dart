import 'producto_model.dart';

class NegocioModel {
  final String uid;
  final String nombreNegocio;
  final String? descripcion;
  final String? direccion;
  final String? fotoPerfil;
  final String? bannerFoto;
  final double? rating;
  final int? totalVentas;
  final bool activo;
  final DateTime? fechaCreacion;
  final List<int> categoriasIds;
  final List<Producto> productos;

  NegocioModel({
    required this.uid,
    required this.nombreNegocio,
    this.descripcion,
    this.direccion,
    this.fotoPerfil,
    this.bannerFoto,
    this.rating,
    this.totalVentas,
    this.activo = true,
    this.fechaCreacion,
    this.categoriasIds = const [],
    this.productos = const [],
  });

  factory NegocioModel.fromJson(Map json) {
    final productosRaw = json['productos'] as List? ?? json['products'] as List?;
    final productosLista = productosRaw != null
        ? productosRaw
            .whereType<Map>()
            .map((p) => Producto.fromMap(Map<String, dynamic>.from(p), p['id']?.toString() ?? p['uid']?.toString() ?? ''))
            .where((producto) => producto.id.isNotEmpty)
            .toList()
        : <Producto>[];

    final categoriasRaw = json['categoriasIds'] ?? json['categorias_ids'] ?? json['categoriaIds'] ?? json['categories'] ?? [];
    final categoriasIds = <int>[];
    if (categoriasRaw is List) {
      for (final item in categoriasRaw) {
        final parsed = item is int ? item : int.tryParse(item?.toString() ?? '');
        if (parsed != null) categoriasIds.add(parsed);
      }
    } else if (categoriasRaw is String && categoriasRaw.isNotEmpty) {
      categoriasRaw.split(',').forEach((item) {
        final parsed = int.tryParse(item.trim());
        if (parsed != null) categoriasIds.add(parsed);
      });
    }

    return NegocioModel(
      uid: json['uid']?.toString() ?? json['id']?.toString() ?? '',
      nombreNegocio: json['nombreNegocio']?.toString() ?? json['nombre_negocio']?.toString() ?? json['businessName']?.toString() ?? json['name']?.toString() ?? 'Negocio sin nombre',
      descripcion: json['descripcion']?.toString() ?? json['description']?.toString() ?? 'Sin descripción',
      direccion: json['direccion']?.toString() ?? json['address']?.toString() ?? 'Dirección no disponible',
      fotoPerfil: json['fotoPerfil']?.toString() ?? json['foto_perfil']?.toString() ?? json['photo']?.toString() ?? '',
      bannerFoto: json['bannerFoto']?.toString() ?? json['banner_foto']?.toString() ?? json['bannerPhoto']?.toString() ?? '',
      rating: (json['rating'] ?? 0.0) is num
          ? (json['rating'] as num).toDouble()
          : double.tryParse(json['rating']?.toString() ?? '0.0') ?? 0.0,
      totalVentas: json['totalVentas'] as int? ?? int.tryParse(json['totalVentas']?.toString() ?? '') ?? 0,
      activo: json['activo'] as bool? ?? true,
      fechaCreacion: json['fechaCreacion'] != null
          ? DateTime.tryParse(json['fechaCreacion'].toString())
          : json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      categoriasIds: categoriasIds,
      productos: productosLista,
    );
  }

  factory NegocioModel.fromMap(Map<String, dynamic> map, String uid) {
    final categoriasRaw = map['categorias_ids'] ?? map['categoriaIds'] ?? map['categoriasIds'] ?? map['categories'];
    final categoriasIds = <int>[];

    if (categoriasRaw is List) {
      for (final item in categoriasRaw) {
        final parsed = item is int ? item : int.tryParse(item?.toString() ?? '');
        if (parsed != null) categoriasIds.add(parsed);
      }
    } else if (categoriasRaw is String && categoriasRaw.isNotEmpty) {
      categoriasRaw.split(',').forEach((item) {
        final parsed = int.tryParse(item.trim());
        if (parsed != null) categoriasIds.add(parsed);
      });
    }

    final productosRaw = map['productos'] ?? map['products'];
    final productos = <Producto>[];
    if (productosRaw is List) {
      for (final item in productosRaw) {
        if (item is Map<String, dynamic>) {
          final id = item['id']?.toString() ?? item['uid']?.toString() ?? '';
          if (id.isNotEmpty) {
            productos.add(Producto.fromMap(item, id));
          }
        }
      }
    }

    return NegocioModel(
      uid: uid,
      nombreNegocio: map['nombreNegocio']?.toString() ?? map['businessName']?.toString() ?? map['name']?.toString() ?? '',
      descripcion: map['descripcion']?.toString() ?? map['description']?.toString(),
      direccion: map['direccion']?.toString() ?? map['address']?.toString(),
      fotoPerfil: map['fotoPerfil']?.toString() ?? map['photo']?.toString(),
      bannerFoto: map['bannerFoto']?.toString() ?? map['bannerPhoto']?.toString(),
      rating: map['rating'] is num ? (map['rating'] as num).toDouble() : double.tryParse(map['rating']?.toString() ?? ''),
      totalVentas: map['totalVentas'] as int? ?? int.tryParse(map['totalVentas']?.toString() ?? '') ?? 0,
      activo: map['activo'] as bool? ?? true,
      fechaCreacion: map['fechaCreacion'] != null ? DateTime.tryParse(map['fechaCreacion'].toString()) : null,
      categoriasIds: categoriasIds,
      productos: productos,
    );
  }

  NegocioModel copyWith({
    String? uid,
    String? nombreNegocio,
    String? descripcion,
    String? direccion,
    String? fotoPerfil,
    String? bannerFoto,
    double? rating,
    int? totalVentas,
    bool? activo,
    DateTime? fechaCreacion,
    List<int>? categoriasIds,
    List<Producto>? productos,
  }) {
    return NegocioModel(
      uid: uid ?? this.uid,
      nombreNegocio: nombreNegocio ?? this.nombreNegocio,
      descripcion: descripcion ?? this.descripcion,
      direccion: direccion ?? this.direccion,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      bannerFoto: bannerFoto ?? this.bannerFoto,
      rating: rating ?? this.rating,
      totalVentas: totalVentas ?? this.totalVentas,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      categoriasIds: categoriasIds ?? this.categoriasIds,
      productos: productos ?? this.productos,
    );
  }
}
