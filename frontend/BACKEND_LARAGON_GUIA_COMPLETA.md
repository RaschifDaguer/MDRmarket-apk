# 🚀 GUÍA COMPLETA: Instalar Backend PHP en Laragon

## 📋 PASOS PASO A PASO

### **PASO 1: Crear la carpeta en Laragon**

1. Abre `C:\laragon\www\`
2. Crea una carpeta llamada: `mdrmarket_api`
3. Tu ruta completa debe ser: `C:\laragon\www\mdrmarket_api\`

---

### **PASO 2: Ejecutar el Script SQL**

1. Abre **phpMyAdmin** (http://localhost/phpmyadmin)
2. Ve a la pestaña **SQL**
3. **Copia TODO** el contenido del archivo: `backend_laragon_CREATE_DATABASE.sql`
4. **Pégalo** en phpMyAdmin y haz clic en **"Ejecutar"**
5. Deberías ver: `✓ BD creada exitosamente`

**Importante**: Verifica que la BD `mdrmarket` tenga estas tablas:
- usuarios
- comerciantes
- repartidores
- categorias
- productos
- pedidos
- detalles_pedidos
- pagos
- calificaciones
- historial_estados
- ubicaciones

---

### **PASO 3: Copiar archivos PHP a Laragon**

En la carpeta `C:\laragon\www\mdrmarket_api\` copia los siguientes archivos:

#### **Estructura de carpetas:**
```
mdrmarket_api/
├── config/
│   └── Database.php
├── controllers/
│   ├── AuthController.php
│   ├── ProductoController.php
│   ├── CategoriaController.php
│   ├── PedidoController.php
│   └── PagoController.php
├── models/
│   └── BaseModel.php
├── .htaccess
├── index.php
└── README.md
```

---

### **PASO 4: Verificar que funciona**

1. Abre Laragon y verifica que Apache ✓ y MySQL ✓ estén activados
2. En el navegador ve a:
   ```
   http://localhost/mdrmarket_api/api/test
   ```

Deberías ver:
```json
{
  "success": true,
  "message": "Conexión exitosa a la BD mdrmarket",
  "timestamp": "2024-05-22T10:30:45"
}
```

---

### **PASO 5: Probar Login (datos de ejemplo)**

En Postman o similar, haz una solicitud **POST** a:
```
http://localhost/mdrmarket_api/api/auth/login
```

Con JSON:
```json
{
  "email": "admin@mdrmarket.com",
  "password": "admin123"
}
```

Deberías recibir respuesta exitosa con los datos del admin.

---

## 🔗 Endpoints Disponibles

### Autenticación
- **POST** `/api/auth/login` - Login
- **POST** `/api/auth/register` - Registro
- **POST** `/api/auth/logout` - Logout

### Productos
- **GET** `/api/productos` - Listar todos
- **GET** `/api/productos/:id` - Obtener uno
- **GET** `/api/productos/comerciante/:id` - Productos de un comerciante
- **POST** `/api/productos` - Crear (solo comerciantes)
- **PUT** `/api/productos/:id` - Actualizar
- **DELETE** `/api/productos/:id` - Eliminar

### Categorías
- **GET** `/api/categorias` - Listar todas
- **GET** `/api/categorias/:id` - Obtener una

### Pedidos
- **GET** `/api/pedidos` - Listar mis pedidos
- **POST** `/api/pedidos` - Crear pedido
- **GET** `/api/pedidos/:id` - Obtener detalle
- **PUT** `/api/pedidos/:id` - Actualizar estado

### Test
- **GET** `/api/test` - Verificar conexión

---

## 🚨 Troubleshooting

| Problema | Solución |
|----------|----------|
| `404 Not Found` | Verifica que Apache esté corriendo en Laragon |
| `Connection refused` | Laragon no está activado, abre Laragon |
| `Database not found` | No ejecutaste el script SQL en phpMyAdmin |
| `Access denied` | Usuario `root` sin permisos, verifica contraseña vacía |
| `CORS error` | Ya está habilitado en los headers PHP |

---

## 📱 Conectar Flutter

En `lib/services/firestore_service.dart`:

**Para emulador Android:**
```dart
const String _defaultApiBaseUrl = 'http://10.0.2.2/mdrmarket_api/api';
```

**Para dispositivo físico (reemplaza con tu IP):**
```dart
const String _defaultApiBaseUrl = 'http://192.168.1.100/mdrmarket_api/api';
```

Luego ejecuta:
```bash
flutter pub get
flutter run
```

---

## 📞 Soporte

Si tienes problemas:
1. Verifica Laragon esté corriendo
2. Asegúrate de tener PHP 7.4+ (Laragon viene con PHP 8.x)
3. Verifica que MySQL esté activo
4. Revisa los logs en `C:\laragon\data\` si MySQL falla
5. Prueba manualmente desde el navegador: `http://localhost/mdrmarket_api/api/test`

---

✅ **Listo para comenzar!** El backend y Flutter están conectados.
