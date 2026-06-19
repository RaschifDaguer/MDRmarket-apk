# 🔗 Guía de Conexión: Flutter + Backend Laravel

## 📍 Estado Actual

### Backend Laravel (Laragon)
- **Ruta**: `C:\Raschif\laragon\www\mdrmarket_api`
- **Servidor**: `php artisan serve --host=0.0.0.0 --port=8000`
- **Base de datos**: `mdrmarket`
- **Auth**: Laravel Sanctum (Bearer Token)
- **CORS**: Configurado para aceptar cualquier origen

### Frontend Flutter
- **Ruta**: `C:\Raschif\laragon\www\mdrmarket_api\proyecto materias ing. sis,soft,prep,proy,sistemas mov\mdrmarket`
- **Deployment**: Web (`http://127.0.0.1:8000`) y Android (`http://10.0.2.2:8000`)

---

## 🚀 Configuración de Endpoints

### URLs Base (Actualizado en `lib/services/firestore_service.dart`)
```dart
// Web
http://127.0.0.1:8000/api

// Android Emulador
http://10.0.2.2:8000/api

// Dispositivo Físico (ajusta con tu IP)
http://192.168.1.9:8000/api
```

---

## 🔐 Autenticación

### Login
**Endpoint**: `POST /api/login`

**Request**:
```json
{
  "email": "usuario@mail.com",
  "password": "password123"
}
```

**Response** (Éxito 200):
```json
{
  "token": "1|abcdef...",
  "rol": "cliente",
  "user": {
    "id": 1,
    "name": "Juan",
    "email": "usuario@mail.com",
    "telefono": "999999999"
  }
}
```

---

### Registro
**Endpoint**: `POST /api/register`

**Request**:
```json
{
  "name": "Juan Pérez",
  "email": "juan@mail.com",
  "password": "password123",
  "password_confirmation": "password123",
  "rol": "cliente",
  "nombre": "Juan",
  "telefono": "999999999",
  "direccion": null
}
```

**Response** (Éxito 201):
```json
{
  "token": "1|abcdef...",
  "rol": "cliente",
  "user": {
    "id": 1,
    "name": "Juan",
    "email": "juan@mail.com",
    "telefono": "999999999",
    "cliente": { ... }
  }
}
```

**Roles válidos**: `cliente`, `comerciante`, `repartidor`

---

## 📦 Categorías y Productos

### Listar Categorías
**Endpoint**: `GET /api/categorias`

**Response**:
```json
[
  {
    "id": 1,
    "nombre": "Restaurantes",
    "descripcion": "Comidas y delivery"
  },
  ...
]
```

### Listar Productos
**Endpoint**: `GET /api/productos`

**Query Parameters**:
- `id_categoria`: Filtrar por categoría
- `buscar`: Buscar por nombre

**Response**:
```json
[
  {
    "id": 1,
    "nombre": "Hamburguesa",
    "precio": 25.50,
    "id_comerciante": 2,
    "id_categoria": 1
  },
  ...
]
```

---

## 🛒 Pedidos

### Crear Pedido
**Endpoint**: `POST /api/pedidos` (requiere token Bearer)

**Request**:
```json
{
  "id_cliente": 1,
  "id_comerciante": 2,
  "estado": "pendiente",
  "items": [
    {
      "id_producto": 1,
      "cantidad": 2,
      "precio": 25.50,
      "subtotal": 51.00
    }
  ]
}
```

### Cambiar Estado Pedido
**Endpoint**: `PUT /api/pedidos/{id}/estado` (requiere token Bearer)

**Request**:
```json
{
  "estado": "confirmado"
}
```

---

## 📤 Upload de Imágenes

### Subir Archivo
**Endpoint**: `POST /api/upload` (requiere token Bearer)

**Request**: `multipart/form-data`
- `archivo`: archivo binario
- `modelo`: "Producto" o "Usuario"
- `modelo_id`: ID del recurso

**Response**:
```json
{
  "id": 1,
  "nombre_original": "foto.jpg",
  "nombre_servidor": "abc123.jpg",
  "ruta": "/storage/uploads/productos/abc123.jpg",
  "url": "http://127.0.0.1:8000/storage/uploads/productos/abc123.jpg"
}
```

---

## 🔑 Headers Requeridos

Todas las rutas protegidas necesitan el header:
```
Authorization: Bearer <token>
```

El interceptor en `api_service.dart` lo agrega automáticamente desde `flutter_secure_storage`.

---

## ✅ Pasos para Probar

### 1. Verificar Backend
```bash
cd C:\Raschif\laragon\www\mdrmarket_api
php artisan serve --host=0.0.0.0 --port=8000
```

### 2. Verificar Base de Datos
- Abre phpMyAdmin: `http://localhost/phpmyadmin`
- Base de datos: `mdrmarket`
- Tablas: `Usuario`, `Cliente`, `Comerciante`, `Repartidor`, `Producto`, `Pedido`, `PedidoItem`, etc.

### 3. Ejecutar Flutter (Web)
```bash
cd "C:\Raschif\laragon\www\mdrmarket_api\proyecto materias ing. sis,soft,prep,proy,sistemas mov\mdrmarket"
flutter run -d chrome
```

### 4. Ejecutar Flutter (Android)
```bash
flutter run -d emulator-5554
```

---

## 🐛 Troubleshooting

| Problema | Solución |
|----------|----------|
| `Connection refused` | Verifica que Laravel está corriendo: `php artisan serve --host=0.0.0.0 --port=8000` |
| `CORS error` | Verifica que `config/cors.php` permite `['*']` |
| `404 Not Found` | Revisa que los endpoints en `firestore_service.dart` sean correctos (sin `/auth/`) |
| `401 Unauthorized` | Verifica que el token se está guardando en `flutter_secure_storage` |
| `Validation error en registro` | Asegúrate que `password_confirmation == password` |

---

## 📝 Estructura de Base de Datos (Laravel)

Las tablas principales son:
- `Usuario`: Base para autenticación
- `Cliente`, `Comerciante`, `Repartidor`: Herencia de `Usuario` con PK compartida
- `Categoria`: Categorías de productos
- `Producto`: Productos de comerciantes
- `Pedido`: Órdenes
- `PedidoItem`: Líneas de pedido
- `Archivo`: Almacenamiento de uploads

---

## 🎯 Próximos Pasos

1. ✅ Verificar que el login funciona
2. ✅ Verificar que el registro funciona
3. ✅ Cargar lista de categorías
4. ✅ Cargar lista de productos
5. ⏳ Crear y listar pedidos
6. ⏳ Upload de imágenes

---

**Ruta Original (cuando esté lista)**: `C:\Raschif\5to semestre\`
