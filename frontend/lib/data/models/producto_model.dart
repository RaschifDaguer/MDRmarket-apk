class ProductoModel {
  final int id;
  final int idComerciante;
  final int idCategoria;
  final String nombre;
  final double precio;
  final int stock;
  final String? urlImagen;

  ProductoModel({
    required this.id,
    required this.idComerciante,
    required this.idCategoria,
    required this.nombre,
    required this.precio,
    required this.stock,
    this.urlImagen,
  });

  factory ProductoModel.fromJson(Map<String, dynamic> json) {
    String? imagenPath;
    if (json['imagen_principal'] != null) {
      imagenPath = json['imagen_principal']['ruta']?.toString();
    }
    if (imagenPath == null && json['imagenPrincipal'] != null) {
      imagenPath = json['imagenPrincipal']['ruta']?.toString();
    }
    if (imagenPath == null && json['fotoPrincipal'] != null) {
      imagenPath = json['fotoPrincipal']?.toString();
    }

    return ProductoModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      idComerciante: int.tryParse(json['id_comerciante']?.toString() ?? '') ?? 0,
      idCategoria: int.tryParse(json['id_categoria']?.toString() ?? '') ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      precio: double.tryParse(json['precio']?.toString() ?? '') ?? 0.0,
      stock: int.tryParse(json['stock']?.toString() ?? '') ?? 0,
      urlImagen: imagenPath,
    );
  }
}
