class Categoria {
  final String id;
  final String nombre;
  final String? descripcion;
  final String? icono;
  final bool activa;
  final int orden;

  Categoria({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.icono,
    this.activa = true,
    this.orden = 0,
  });

  factory Categoria.fromMap(Map<String, dynamic> map, String id) {
    return Categoria(
      id: id,
      nombre: map['nombre']?.toString() ?? map['name']?.toString() ?? '',
      descripcion: map['descripcion']?.toString(),
      icono: map['icono']?.toString(),
      activa: map['activa'] as bool? ?? true,
      orden: map['orden'] as int? ?? int.tryParse(map['orden']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'icono': icono,
      'activa': activa,
      'orden': orden,
    };
  }

  Categoria copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? icono,
    bool? activa,
    int? orden,
  }) {
    return Categoria(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      icono: icono ?? this.icono,
      activa: activa ?? this.activa,
      orden: orden ?? this.orden,
    );
  }
}
