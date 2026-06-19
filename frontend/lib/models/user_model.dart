import '../utils/model_utils.dart';

enum UserRole { cliente, comerciante, repartidor, admin }

extension UserRoleExtension on UserRole {
  String get value {
    switch (this) {
      case UserRole.cliente:
        return 'cliente';
      case UserRole.comerciante:
        return 'comerciante';
      case UserRole.repartidor:
        return 'repartidor';
      case UserRole.admin:
        return 'admin';
    }
  }

  static UserRole fromString(String value) {
    switch (value) {
      case 'cliente':
        return UserRole.cliente;
      case 'comerciante':
        return UserRole.comerciante;
      case 'repartidor':
        return UserRole.repartidor;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.cliente;
    }
  }
}

enum UserStatus { activo, inactivo, bloqueado, verificando }

extension UserStatusExtension on UserStatus {
  String get value {
    switch (this) {
      case UserStatus.activo:
        return 'activo';
      case UserStatus.inactivo:
        return 'inactivo';
      case UserStatus.bloqueado:
        return 'bloqueado';
      case UserStatus.verificando:
        return 'verificando';
    }
  }

  static UserStatus fromString(String value) {
    switch (value) {
      case 'activo':
        return UserStatus.activo;
      case 'inactivo':
        return UserStatus.inactivo;
      case 'bloqueado':
        return UserStatus.bloqueado;
      case 'verificando':
        return UserStatus.verificando;
      default:
        return UserStatus.inactivo;
    }
  }
}

class Usuario {
  final String uid;
  final String email;
  final String telefono;
  final String? nombre;
  final String? fotoPerfil;
  final UserRole rol;
  final UserStatus estado;
  final DateTime? fechaCreacion;
  final DateTime? ultimoAcceso;

  Usuario({
    required this.uid,
    required this.email,
    required this.telefono,
    this.nombre,
    this.fotoPerfil,
    required this.rol,
    required this.estado,
    this.fechaCreacion,
    this.ultimoAcceso,
  });

  factory Usuario.fromMap(Map<String, dynamic> map, String uid) {
    return Usuario(
      uid: uid,
      email: map['email']?.toString() ?? '',
      telefono: map['telefono']?.toString() ?? '',
      nombre: map['nombre']?.toString(),
      fotoPerfil: map['fotoPerfil']?.toString(),
      rol: UserRoleExtension.fromString(map['rol']?.toString() ?? 'cliente'),
      estado: UserStatusExtension.fromString(map['estado']?.toString() ?? 'verificando'),
      fechaCreacion: parseDate(map['fechaCreacion'] ?? map['createdAt']),
      ultimoAcceso: parseDate(map['ultimoAcceso'] ?? map['lastAccess']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'telefono': telefono,
      'nombre': nombre,
      'fotoPerfil': fotoPerfil,
      'rol': rol.value,
      'estado': estado.value,
      'fechaCreacion': dateToString(fechaCreacion),
      'ultimoAcceso': dateToString(ultimoAcceso),
    };
  }

  Usuario copyWith({
    String? uid,
    String? email,
    String? telefono,
    String? nombre,
    String? fotoPerfil,
    UserRole? rol,
    UserStatus? estado,
    DateTime? fechaCreacion,
    DateTime? ultimoAcceso,
  }) {
    return Usuario(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      telefono: telefono ?? this.telefono,
      nombre: nombre ?? this.nombre,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      rol: rol ?? this.rol,
      estado: estado ?? this.estado,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      ultimoAcceso: ultimoAcceso ?? this.ultimoAcceso,
    );
  }
}
