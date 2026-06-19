# MDRMarket Backend API (PHP) — Laragon

Instrucciones rápidas para poner el backend en Laragon y consumirlo desde Flutter.

1) Colocar la carpeta
- Sitúa `mdrmarket/backend_api` dentro de la carpeta `www` de Laragon (ya está así).

2) Base de datos
- Ejecuta el script `backend_laragon_CREATE_DATABASE.sql` en MySQL para crear la BD `mdrmarket`.

3) Configuración MySQL
- `backend_api/config/Database.php` ya usa `mdrmarket`, usuario `root` y contraseña vacía (Laragon por defecto).

4) Virtual host / URL
- Puedes acceder por: `http://localhost/mdrmarket_api/` si expones `backend_api/public` como carpeta pública o creas un virtual host apuntando a `.../mdrmarket/backend_api/public`.

5) Rewrite (Apache)
- Se añadió `.htaccess` en `backend_api/public` para reenviar todas las rutas a `index.php`.

6) Rutas principales
- `GET /mdrmarket_api/` -> estado API
- `GET /mdrmarket_api/api/test` -> prueba DB
- `POST /mdrmarket_api/api/auth/login` -> login (JSON: email, password)
- `POST /mdrmarket_api/api/auth/register` -> registro (JSON: email, password, nombre, rol)
- `GET /mdrmarket_api/api/categorias` -> listar categorías
- `GET /mdrmarket_api/api/categorias/{id}` -> obtener categoría
- `GET /mdrmarket_api/api/productos` -> listar productos (filtros: `?categoria_id=...&comerciante_id=...`)
- `GET /mdrmarket_api/api/productos/{id}` -> obtener producto

7) Consumo desde Flutter (ejemplo rápido)
Use `http` package and realice peticiones JSON. Ejemplo:

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

final base = 'http://localhost/mdrmarket_api';

Future<void> test() async {
  final r = await http.get(Uri.parse('$base/api/test'));
  print(jsonDecode(r.body));
}
```

8) Notas
- Asegúrate de que Apache está corriendo y que `mod_rewrite` y `mod_headers` están habilitados en Laragon.
- Si usas un host virtual (p.ej. `mdrmarket.local`), actualiza `$base` en `public/index.php` o configura `RewriteBase`.

9) Importación SQL sin `mysql.exe`
- Si no tienes acceso al cliente `mysql.exe`, puedes usar el importador PHP en la raíz del proyecto:
  - `http://localhost/mdrmarket/import_database.php`
  - Este script creará la base de datos `mdrmarket` si no existe y luego ejecutará `backend_laragon_CREATE_DATABASE.sql`.
- Alternativa con phpMyAdmin:
  1. Abre `http://localhost/phpmyadmin`
  2. Crea la base de datos `mdrmarket` (si aún no existe)
  3. Selecciona `mdrmarket` en la lista de bases de datos
  4. Ve a la pestaña `Importar`
  5. Selecciona `backend_laragon_CREATE_DATABASE.sql`
  6. Ejecuta el import

10) Confirmación en phpMyAdmin
- Laragon y phpMyAdmin usan el mismo servidor MySQL: si importas la base `mdrmarket`, phpMyAdmin la verá automáticamente.
- El backend PHP en `backend_api/config/Database.php` ya está configurado para conectarse a `localhost`, usuario `root`, contraseña vacía y base `mdrmarket`.

# MDRMarket API (Laravel-free PHP)

Instalación rápida (Laragon):

1. Copia la carpeta `backend_api` a `C:\laragon\www\mdrmarket_api\`
2. Ejecuta `backend_laragon_CREATE_DATABASE.sql` en phpMyAdmin para crear la BD
3. Abre Laragon y activa Apache + MySQL
4. Accede a: http://localhost/mdrmarket_api/api/test

Endpoints principales:
- GET /api/test
- POST /api/auth/login
- POST /api/auth/register
- GET /api/categorias
- GET /api/productos

Notas:
- Ajusta credenciales en `config/Database.php` si tu MySQL usa contraseña
- Para producción, usa HTTPS y JWT para autenticación
