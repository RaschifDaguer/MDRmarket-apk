# MDRMarket - Sistema de Delivery Completo en Flutter

Una aplicación móvil completa de delivery desarrollada con Flutter y arquitectura Enterprise-grade. Sistema multi-rol para clientes, comerciantes, repartidores y administradores.

## 📱 Características Principales

### 👥 Para Clientes
- 🛍️ Explorar tiendas y productos
- 🛒 Carrito de compras inteligente
- 💳 Pago con múltiples métodos
- 📍 Entrega con rastreo en tiempo real
- ⭐ Sistema de calificaciones
- 📋 Historial de pedidos
- 🔔 Notificaciones push

### 🏪 Para Comerciantes
- 📊 Dashboard con estadísticas
- 📦 Gestión de productos (CRUD)
- 📲 Gestión de pedidos en tiempo real
- 💰 Seguimiento de ingresos
- 📈 Análisis de ventas
- 🔐 Sistema de auditoría

### 🚚 Para Repartidores
- 📦 Lista de entregas asignadas
- 🗺️ Rastreo GPS en tiempo real
- 📍 Actualización de ubicación en vivo
- ✅ Confirmación de entrega
- 💰 Gestión de comisiones
- ⭐ Sistema de calificaciones

### 🔧 Para Administradores
- 👨‍💼 Gestión de usuarios
- 📋 Auditoría completa
- 📊 Reportes y estadísticas
- 💳 Gestión de pagos
- 🛡️ Control de seguridad

## 🏗️ Arquitectura

```
lib/
├── main.dart                          # Punto de entrada
├── models/                            # Modelos de datos
│   ├── user_model.dart
│   ├── producto_model.dart
│   ├── pedido_model.dart
│   ├── comerciante_model.dart
│   └── ...
├── services/                          # Servicios de negocio
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   ├── location_service.dart
│   ├── order_service.dart
│   └── notification_service.dart
├── providers/                         # State Management (Provider)
│   ├── auth_provider.dart
│   ├── product_provider.dart
│   ├── cart_provider.dart
│   └── order_provider.dart
├── screens/                           # Pantallas por rol
│   ├── auth/
│   │   ├── login_page.dart
│   │   └── register_page.dart
│   ├── client/
│   │   ├── home_page_client.dart
│   │   ├── products_list_page.dart
│   │   ├── cart_page.dart
│   │   ├── orders_page.dart
│   │   └── profile_page.dart
│   ├── merchant/
│   │   ├── home_page_merchant.dart
│   │   ├── products_management_page.dart
│   │   ├── orders_management_page.dart
│   │   └── merchant_profile_page.dart
│   └── delivery/
│       ├── home_page_delivery.dart
│       ├── delivery_orders_page.dart
│       ├── delivery_tracking_page.dart
│       └── delivery_profile_page.dart
└── widgets/                           # Widgets reutilizables
    ├── product_card.dart
    ├── order_card.dart
    ├── merchant_card.dart
    ├── custom_button.dart
    └── custom_textfield.dart
```

## 🛠️ Tecnologías Utilizadas

### Framework & Lenguaje
- **Flutter** - Framework UI multiplataforma
- **Dart** - Lenguaje de programación

### Backend & Base de Datos
- **REST API** - Backend Laravel/Laragon + MySQL
- **Dio** - Cliente HTTP para llamadas a la API
- **Shared Preferences** - Persistencia local de sesión

### Librerías Principales
```yaml
dio: ^6.1.0
provider: ^6.1.0
geolocator: ^9.0.2
google_maps_flutter: ^2.5.0
intl: ^0.19.0
uuid: ^4.0.0
shared_preferences: ^2.0.15
logger: ^1.1.0
```

## 🚀 Instalación y Configuración

### Requisitos Previos
- Flutter SDK (3.0 o superior)
- Dart SDK (3.0 o superior)
- Android Studio o Xcode
- Backend REST API Laravel/Laragon en ejecución

### Pasos de Instalación

1. **Clonar el repositorio**
```bash
git clone https://github.com/tu-usuario/mdrmarket.git
cd mdrmarket
```

2. **Instalar dependencias**
```bash
flutter pub get
```

3. **Configurar el backend**
```bash
# Asegúrate de que Laragon esté ejecutando el servidor API Laravel/MySQL
# Configura la URL base en lib/services/firestore_service.dart si es necesario
```

4. **Ejecutar la aplicación**
```bash
flutter run
```

## 🔐 Configuración de Seguridad

### Backend y variables de entorno
Esta app ahora usa una API REST conectada a MySQL. Ajusta la configuración del backend en tu servidor Laravel/Laragon y mantén las credenciales seguras en el servidor.

Si necesitas variables de entorno locales, agrégalas en un archivo `.env` protegido para tu backend, no en el cliente Flutter.

## 📊 Modelos de Datos

### Usuario
```dart
class Usuario {
  String uid;
  String email;
  String nombre;
  String telefono;
  UserRole rol; // cliente, comerciante, repartidor, admin
  UserStatus estado;
  String? fotoPerfil;
  DateTime fechaCreacion;
}
```

### Pedido
```dart
class Pedido {
  String id;
  String clienteId;
  String comercianteId;
  String? repartidorId;
  EstadoPedido estado;
  double subtotal;
  double costoEnvio;
  double comisiones;
  double total;
  String direccionEntrega;
  DateTime fechaCreacion;
}
```

### Producto
```dart
class Producto {
  String id;
  String comercianteId;
  String categoriaId;
  String nombre;
  String? descripcion;
  double precio;
  int stock;
  double? rating;
  String? fotoPrincipal;
  bool activo;
}
```

## 💰 Sistema de Comisiones

- **Plataforma**: 8% del subtotal de productos
- **Delivery**: 30% del costo de envío
- **Repartidor**: 70% del costo de envío

## 📍 Características de Ubicación

- GPS en tiempo real para repartidores
- Cálculo automático de distancia y costo de envío
- Búsqueda de repartidores cercanos
- Rastreo de pedido en vivo

## 🔔 Sistema de Notificaciones

- Notificación de nuevo pedido (comerciante)
- Cambio de estado de pedido (cliente)
- Asignación de repartidor
- Llegada de repartidor (cliente)
- Notificaciones personalizadas

## 📝 Auditoría

Registro completo de:
- Login/Logout de usuarios
- Creación/actualización de productos
- Cambios de estado de pedidos
- Pagos realizados
- Acciones de administrador

## 🧪 Testing

```bash
# Unit tests
flutter test

# Integration tests
flutter test integration_test/
```

## 📦 Build y Distribución

### Android
```bash
flutter build apk --release
# o
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Por favor:
1. Fork el proyecto
2. Crea una rama para tu feature
3. Commit tus cambios
4. Push a la rama
5. Abre un Pull Request

## 📄 Licencia

Este proyecto está bajo licencia MIT. Ver `LICENSE` para más detalles.

## 👨‍💻 Autor

Desarrollado como proyecto integral de sistemas de información.

## 📧 Contacto

Para preguntas o sugerencias, contactar a través de GitHub Issues.

## 🗺️ Roadmap

- [ ] Integración con Google Maps
- [ ] Chat en tiempo real
- [ ] Procesamiento de pagos (Stripe)
- [ ] Análisis avanzados
- [ ] App web (Flutter Web)
- [ ] Aplicación de administración
- [ ] Integración SMS
- [ ] Multi-idioma

## 🎯 Próximas Mejoras

1. **Optimizaciones**
   - Caching inteligente
   - Sincronización offline
   - Compresión de imágenes

2. **Características**
   - Chat en vivo
   - Promotions y cupones
   - Programas de lealtad
   - Favoritos y wishlist

3. **Performance**
   - Lazy loading
   - Pagination
   - Índices Firestore optimizados

---

**Estado**: En desarrollo activo
**Última actualización**: 2024
