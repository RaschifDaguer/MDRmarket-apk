import '../utils/model_utils.dart';

class Producto {
  final String id;
  final String comercianteId;
  final String categoriaId;
  final String nombre;
  final String? descripcion;
  final double precio;
  final bool enOferta;
  final double? precioOferta;
  final int stock;
  final String? fotoPrincipal;
  final List<String>? fotos;
  final double? rating;
  final int? numeroResenas;
  final bool activo;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  Producto({
    required this.id,
    required this.comercianteId,
    required this.categoriaId,
    required this.nombre,
    this.descripcion,
    required this.precio,
    this.enOferta = false,
    this.precioOferta,
    required this.stock,
    this.fotoPrincipal,
    this.fotos,
    this.rating,
    this.numeroResenas = 0,
    this.activo = true,
    this.fechaCreacion,
    this.fechaActualizacion,
  });

  factory Producto.fromMap(Map<String, dynamic> map, String id) {
    final rawPrecio = map['precio'] ?? map['price'] ?? 0;
    final precio = rawPrecio is num ? rawPrecio.toDouble() : double.tryParse(rawPrecio?.toString() ?? '') ?? 0.0;

    final imageList = map['imagenes'] is List
        ? List<Map<String, dynamic>>.from((map['imagenes'] as List).map(
            (item) => item is Map<String, dynamic> ? item : Map<String, dynamic>.from(item),
          ))
        : null;

    final imageUrls = imageList
        ?.map((img) => img['url']?.toString())
        .where((url) => url != null && url.isNotEmpty)
        .cast<String>()
        .toList();

    String? fotoPrincipal = map['fotoPrincipal']?.toString() ?? map['imageUrl']?.toString() ?? map['imagenUrl']?.toString();
    final idImagenPrincipal = map['id_imagen_principal'];

    if ((fotoPrincipal == null || fotoPrincipal.isEmpty) && imageList != null && imageList.isNotEmpty) {
      final principalImage = imageList.firstWhere(
        (img) {
          if (img['principal'] == true) return true;
          if (idImagenPrincipal != null && img['id'] != null) {
            return img['id'].toString() == idImagenPrincipal.toString();
          }
          return false;
        },
        orElse: () => imageList.first,
      );
      fotoPrincipal = principalImage['url']?.toString();
    }

    return Producto(
      id: id,
      comercianteId: map['comercianteId']?.toString() ??
        map['id_comerciante']?.toString() ??
        map['comerciante_id']?.toString() ??
        map['merchantUid']?.toString() ??
        '',
      categoriaId: map['categoriaId']?.toString() ??
        map['id_categoria']?.toString() ??
        map['categoria_id']?.toString() ??
        map['categoryId']?.toString() ??
        '',
      nombre: map['nombre']?.toString() ?? map['name']?.toString() ?? '',
      descripcion: map['descripcion']?.toString() ?? map['description']?.toString(),
      precio: precio,
      enOferta: map['en_oferta'] == true || map['en_oferta'] == 1 ||
                map['enOferta'] == true || map['enOferta'] == 1,
      precioOferta: () {
        final v = map['precio_oferta'] ?? map['precioOferta'];
        if (v == null) return null;
        if (v is num) return v.toDouble();
        return double.tryParse(v.toString());
      }(),
      stock: map['stock'] as int? ?? int.tryParse(map['stock']?.toString() ?? '') ?? 0,
      fotoPrincipal: fotoPrincipal,
      fotos: imageUrls,
      rating: () {
        // Backend may send 'rating_producto' (string decimal "4.0") or 'rating'
        final v = map['rating_producto'] ?? map['rating'] ?? map['rating_general'];
        if (v == null) return null;
        if (v is num) return v.toDouble();
        return double.tryParse(v.toString());
      }(),
      numeroResenas: () {
        // Backend may send 'numero_resenas' (withCount) or 'numeroResenas'
        final v = map['numero_resenas'] ?? map['numeroResenas'] ??
            map['calificaciones_count'] ?? map['numero_calificaciones'];
        if (v is int) return v;
        return int.tryParse(v?.toString() ?? '') ?? 0;
      }(),
      activo: map['activo'] as bool? ?? map['available'] as bool? ?? true,
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
      fechaActualizacion: parseDate(map['fechaActualizacion'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'comercianteId': comercianteId,
      'categoriaId': categoriaId,
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'en_oferta': enOferta,
      'precio_oferta': precioOferta,
      'stock': stock,
      'fotoPrincipal': fotoPrincipal,
      'fotos': fotos ?? [],
      'rating': rating ?? 0.0,
      'numeroResenas': numeroResenas ?? 0,
      'activo': activo,
      'fechaCreacion': dateToString(fechaCreacion),
      'fechaActualizacion': dateToString(fechaActualizacion),
    };
  }

  Producto copyWith({
    String? id,
    String? comercianteId,
    String? categoriaId,
    String? nombre,
    String? descripcion,
    double? precio,
    bool? enOferta,
    double? precioOferta,
    int? stock,
    String? fotoPrincipal,
    List<String>? fotos,
    double? rating,
    int? numeroResenas,
    bool? activo,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
  }) {
    return Producto(
      id: id ?? this.id,
      comercianteId: comercianteId ?? this.comercianteId,
      categoriaId: categoriaId ?? this.categoriaId,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      precio: precio ?? this.precio,
      enOferta: enOferta ?? this.enOferta,
      precioOferta: precioOferta ?? this.precioOferta,
      stock: stock ?? this.stock,
      fotoPrincipal: fotoPrincipal ?? this.fotoPrincipal,
      fotos: fotos ?? this.fotos,
      rating: rating ?? this.rating,
      numeroResenas: numeroResenas ?? this.numeroResenas,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }
}
