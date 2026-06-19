# 📱 Guía de Instalación: Dio + MySQL con Laragon

## ✅ Paso 1: Verificar que Dio esté instalado

Ya tienes Dio en `pubspec.yaml`:
```yaml
dio: ^5.4.1
```

Ejecuta en la terminal de Flutter:
```bash
flutter pub get
```

---

## 📂 Paso 2: Crear la carpeta en Laragon

1. **Abre el explorador de archivos** y ve a:
   ```
   C:\laragon\www\
   ```

2. **Crea una carpeta nueva** llamada `mdrmarket_api`

3. **Copia el archivo** `backend_setup_laragon.php` en:
   ```
   C:\laragon\www\mdrmarket_api\index.php
   ```

4. **Abre Laragon** y asegúrate que Apache y MySQL estén activados (verás un ✓ verde)

---

## 🔗 Paso 3: Probar la conexión

1. Abre tu navegador y ve a:
   ```
   http://localhost/mdrmarket_api/api/test
   ```

   Deberías ver:
   ```json
   {
     "success": true,
     "message": "Conexión exitosa a la base de datos mdrmarket",
     "database": "mdrmarket"
   }
   ```

2. Si ves un error, verifica:
   - ✓ Laragon está corriendo (Apache + MySQL)
   - ✓ La base de datos `mdrmarket` existe en phpMyAdmin
   - ✓ El usuario `root` tiene acceso (sin contraseña)

---

## 📱 Paso 4: Actualizar Flutter para conectarse desde el dispositivo/emulador

### Para **Emulador Android**:
- La URL ya está bien: `http://10.0.2.2:8000/api`
- Pero cambiaremos a: `http://10.0.2.2:80/mdrmarket_api/api`

### Para **Dispositivo físico**:
- Necesitas la **IP de tu PC** (ej: `192.168.x.x`)
- Reemplaza `http://10.0.2.2` por tu IP

---

## 🔧 Paso 5: Actualizar el servicio en Flutter

Ya hay un servicio en `lib/services/firestore_service.dart`.
Necesitas actualizar la URL base según tu entorno:

**Para emulador:**
```dart
const String _defaultApiBaseUrl = 'http://10.0.2.2/mdrmarket_api/api';
```

**Para dispositivo físico:**
```dart
const String _defaultApiBaseUrl = 'http://TU_IP_LOCAL:80/mdrmarket_api/api';
```

Ejemplo con IP real:
```dart
const String _defaultApiBaseUrl = 'http://192.168.1.100:80/mdrmarket_api/api';
```

---

## 🚀 Paso 6: Ejecutar la app

```bash
flutter run
```

Si todo está bien, la app se conectará exitosamente a MySQL a través de Laragon.

---

## 🐛 Troubleshooting

| Problema | Solución |
|----------|----------|
| `Connection refused` | Verifica que Laragon esté corriendo |
| `Database not found` | Crea la base de datos `mdrmarket` en phpMyAdmin |
| `Access denied for user 'root'` | Verifica contraseña MySQL en Laragon (por defecto vacía) |
| `CORS error` | Ya está habilitado en el PHP, pero revisa las headers |

---

## 📋 Estructura de carpetas Laragon

```
C:\laragon\
├── www/
│   └── mdrmarket_api/
│       └── index.php (← copia tu archivo aquí)
├── mysql/
└── apache/
```

---

¿Ya completaste los pasos? Cuéntame en qué punto estás y te ayudo.
