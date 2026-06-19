# ⚡ Instalación Rápida: Backend PHP + Flutter + MySQL

## 🎯 5 PASOS PARA TENER TODO FUNCIONANDO

### **PASO 1️⃣: Crear carpeta en Laragon**
```
C:\laragon\www\mdrmarket_api\
```

---

### **PASO 2️⃣: Copiar el archivo PHP**

1. Abre: `laragon_index.php` (en tu proyecto Flutter)
2. Copia **TODO** el contenido
3. Pégalo en: `C:\laragon\www\mdrmarket_api\index.php`
4. Guarda

---

### **PASO 3️⃣: Crear la BD con el SQL**

1. Abre **phpMyAdmin**: http://localhost/phpmyadmin
2. Ve a pestaña **SQL**
3. Abre: `backend_laragon_CREATE_DATABASE.sql` (en tu proyecto)
4. Copia **TODO** el contenido
5. Pégalo en phpMyAdmin
6. Clic en **"Ejecutar"**

✅ Deberías ver: `BD creada exitosamente`

---

### **PASO 4️⃣: Verificar que funciona**

1. Abre **Laragon** y activa Apache ✓ + MySQL ✓
2. Ve a tu navegador:
   ```
   http://localhost/mdrmarket_api/api/test
   ```

✅ Deberías ver respuesta JSON con datos de conexión

---

### **PASO 5️⃣: Conectar Flutter**

En tu archivo: `lib/services/firestore_service.dart`

Busca la línea:
```dart
const String _defaultApiBaseUrl = 'http://10.0.2.2:8000/api';
```

Reemplázala por:
```dart
const String _defaultApiBaseUrl = 'http://10.0.2.2/mdrmarket_api/api';
```

Luego ejecuta:
```bash
flutter pub get
flutter run
```

---

## 🧪 Probar el API

### Test básico (GET)
```
http://localhost/mdrmarket_api/api/test
```

### Login (POST con Postman)
```
POST http://localhost/mdrmarket_api/api/auth/login
Content-Type: application/json

{
  "email": "admin@mdrmarket.com",
  "password": "admin123"
}
```

### Listar productos (GET)
```
http://localhost/mdrmarket_api/api/productos
```

### Listar categorías (GET)
```
http://localhost/mdrmarket_api/api/categorias
```

---

## 📋 Usuarios de prueba incluidos

| Email | Contraseña | Rol |
|-------|-----------|-----|
| admin@mdrmarket.com | admin123 | admin |

---

## ✅ Si todo funciona:

- ✓ Backend PHP corriendo en `http://localhost/mdrmarket_api/`
- ✓ BD MySQL `mdrmarket` con todas las tablas
- ✓ Flutter conectando con Dio
- ✓ Login y CRUD de productos funcionando

---

## 🚨 Si algo falla

| Problema | Solución |
|----------|----------|
| `404 Not Found` | Verifica que copiaste `index.php` en la carpeta correcta |
| `Connection refused` | Abre Laragon y activa Apache + MySQL |
| `Database error` | Ejecuta el SQL en phpMyAdmin nuevamente |
| `Flutter no conecta` | Verifica URL en `firestore_service.dart` |

---

## 🎉 ¡Listo!

Tu backend PHP está integrado con Flutter. Los datos se almacenan en MySQL y puedes hacer CRUD completo.

Para ampliar el API, edita `index.php` y añade más rutas según necesites.
