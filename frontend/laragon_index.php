<?php
/**
 * ============================================
 * MDRMarket API - Backend PHP para Laragon
 * ============================================
 * 
 * INSTRUCCIONES:
 * 1. Copia este archivo a: C:\laragon\www\mdrmarket_api\index.php
 * 2. Ejecuta el SQL: backend_laragon_CREATE_DATABASE.sql en phpMyAdmin
 * 3. Abre: http://localhost/mdrmarket_api/api/test
 * 
 * Base de datos: mdrmarket (root, sin contraseña)
 */

// ============================================
// CONFIGURACIÓN INICIAL
// ============================================

// Habilitar CORS
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS, PATCH');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
header('Content-Type: application/json; charset=utf-8');

// Manejar preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// Configuración de error reporting
error_reporting(E_ALL);
ini_set('display_errors', 0);
ini_set('log_errors', 1);

// Crear un archivo para logs
$logFile = __DIR__ . '/api.log';

// ============================================
// CONEXIÓN A LA BASE DE DATOS
// ============================================

class Database {
    private static $connection = null;
    
    public static function connect() {
        if (self::$connection === null) {
            try {
                self::$connection = new mysqli(
                    'localhost',
                    'root',
                    '',
                    'mdrmarket'
                );
                
                if (self::$connection->connect_error) {
                    throw new Exception('Error de conexión: ' . self::$connection->connect_error);
                }
                
                self::$connection->set_charset('utf8mb4');
            } catch (Exception $e) {
                self::handleError($e->getMessage(), 500);
            }
        }
        return self::$connection;
    }
    
    public static function query($sql) {
        $conn = self::connect();
        $result = $conn->query($sql);
        
        if ($conn->error) {
            throw new Exception('Error SQL: ' . $conn->error);
        }
        
        return $result;
    }
    
    public static function execute($sql, $params = []) {
        $conn = self::connect();
        $stmt = $conn->prepare($sql);
        
        if (!$stmt) {
            throw new Exception('Error al preparar: ' . $conn->error);
        }
        
        if (!empty($params)) {
            $types = '';
            foreach ($params as $param) {
                if (is_int($param)) $types .= 'i';
                elseif (is_float($param)) $types .= 'd';
                else $types .= 's';
            }
            $stmt->bind_param($types, ...$params);
        }
        
        $stmt->execute();
        return $stmt;
    }
    
    public static function handleError($message, $code = 400) {
        http_response_code($code);
        echo json_encode([
            'success' => false,
            'error' => $message,
            'timestamp' => date('c')
        ]);
        exit();
    }
}

// ============================================
// FUNCIONES AUXILIARES
// ============================================

function generateId() {
    return substr(str_shuffle('0123456789abcdef'), 0, 36);
}

function hashPassword($password) {
    return password_hash($password, PASSWORD_BCRYPT);
}

function verifyPassword($password, $hash) {
    return password_verify($password, $hash);
}

function getInput() {
    $input = json_decode(file_get_contents('php://input'), true);
    return $input ?? [];
}

function sendResponse($data, $code = 200) {
    http_response_code($code);
    echo json_encode([
        'success' => true,
        'data' => $data,
        'timestamp' => date('c')
    ]);
    exit();
}

function sendError($message, $code = 400) {
    Database::handleError($message, $code);
}

// ============================================
// ENRUTAMIENTO
// ============================================

$method = $_SERVER['REQUEST_METHOD'];
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$path = str_replace('/mdrmarket_api', '', $path);

// Remover /api del inicio
if (strpos($path, '/api') === 0) {
    $path = substr($path, 4);
}

// Remover trailing slash
$path = rtrim($path, '/');

// Separar ruta en segmentos
$segments = array_filter(explode('/', $path));
$segments = array_values($segments);

// ============================================
// RUTAS: TEST
// ============================================

if ($path === '' || $path === '/') {
    sendResponse([
        'message' => 'API MDRMarket activa',
        'version' => '1.0.0',
        'endpoints' => [
            'test' => 'GET /api/test',
            'login' => 'POST /api/auth/login',
            'registro' => 'POST /api/auth/register',
            'productos' => 'GET /api/productos',
            'categorias' => 'GET /api/categorias',
            'pedidos' => 'GET /api/pedidos'
        ]
    ]);
}

if ($path === '/test') {
    sendResponse([
        'message' => 'Conexión exitosa a la BD mdrmarket',
        'database' => 'mdrmarket',
        'user' => 'root'
    ]);
}

// ============================================
// RUTAS: AUTENTICACIÓN
// ============================================

if ($segments[0] === 'auth' && $segments[1] === 'login' && $method === 'POST') {
    $input = getInput();
    $email = $input['email'] ?? null;
    $password = $input['password'] ?? null;
    
    if (!$email || !$password) {
        sendError('Email y contraseña requeridos', 400);
    }
    
    try {
        $result = Database::query(
            "SELECT id, email, nombre, telefono, foto_perfil, rol, estado, fecha_creacion 
             FROM usuarios WHERE email = '{$email}' LIMIT 1"
        );
        
        if ($result->num_rows === 0) {
            sendError('Usuario no encontrado', 404);
        }
        
        $user = $result->fetch_assoc();
        
        // Obtener contraseña hasheada
        $pwResult = Database::query("SELECT contraseña FROM usuarios WHERE id = '{$user['id']}'");
        $pwData = $pwResult->fetch_assoc();
        
        if (!verifyPassword($password, $pwData['contraseña'])) {
            sendError('Contraseña incorrecta', 401);
        }
        
        // Actualizar último acceso
        Database::query("UPDATE usuarios SET ultimo_acceso = NOW() WHERE id = '{$user['id']}'");
        
        // Si es comerciante, incluir datos
        if ($user['rol'] === 'comerciante') {
            $comResult = Database::query("SELECT * FROM comerciantes WHERE usuario_id = '{$user['id']}'");
            if ($comResult->num_rows > 0) {
                $user['comerciante'] = $comResult->fetch_assoc();
            }
        }
        
        // Si es repartidor, incluir datos
        if ($user['rol'] === 'repartidor') {
            $repResult = Database::query("SELECT * FROM repartidores WHERE usuario_id = '{$user['id']}'");
            if ($repResult->num_rows > 0) {
                $user['repartidor'] = $repResult->fetch_assoc();
            }
        }
        
        sendResponse($user);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

if ($segments[0] === 'auth' && $segments[1] === 'register' && $method === 'POST') {
    $input = getInput();
    $email = $input['email'] ?? null;
    $password = $input['password'] ?? null;
    $rol = $input['rol'] ?? 'cliente';
    $nombre = $input['nombre'] ?? null;
    $telefono = $input['telefono'] ?? null;
    
    if (!$email || !$password || !$nombre) {
        sendError('Email, contraseña y nombre requeridos', 400);
    }
    
    if (!in_array($rol, ['cliente', 'comerciante', 'repartidor'])) {
        sendError('Rol inválido', 400);
    }
    
    try {
        // Verificar si existe
        $check = Database::query("SELECT id FROM usuarios WHERE email = '{$email}'");
        if ($check->num_rows > 0) {
            sendError('Email ya registrado', 409);
        }
        
        $userId = generateId();
        $hashedPassword = hashPassword($password);
        
        $insertSql = "INSERT INTO usuarios 
            (id, email, contraseña, nombre, telefono, rol, estado) 
            VALUES 
            ('{$userId}', '{$email}', '{$hashedPassword}', '{$nombre}', '{$telefono}', '{$rol}', 'activo')";
        
        Database::query($insertSql);
        
        // Si es comerciante, crear registro
        if ($rol === 'comerciante') {
            $comId = generateId();
            $nombreNegocio = $input['nombre_negocio'] ?? $nombre;
            $ruc = $input['ruc'] ?? '';
            $razonSocial = $input['razon_social'] ?? '';
            
            Database::query(
                "INSERT INTO comerciantes 
                (id, usuario_id, nombre_negocio, ruc, razon_social, verificado) 
                VALUES ('{$comId}', '{$userId}', '{$nombreNegocio}', '{$ruc}', '{$razonSocial}', 'no_verificado')"
            );
        }
        
        // Si es repartidor, crear registro
        if ($rol === 'repartidor') {
            $repId = generateId();
            Database::query(
                "INSERT INTO repartidores 
                (id, usuario_id, disponible, verificado) 
                VALUES ('{$repId}', '{$userId}', 0, 0)"
            );
        }
        
        sendResponse([
            'id' => $userId,
            'email' => $email,
            'nombre' => $nombre,
            'rol' => $rol,
            'mensaje' => 'Registro exitoso'
        ], 201);
        
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// ============================================
// RUTAS: CATEGORIAS
// ============================================

if ($segments[0] === 'categorias' && $method === 'GET') {
    try {
        $result = Database::query(
            "SELECT id, nombre, descripcion, icono, orden FROM categorias 
             WHERE activa = 1 ORDER BY orden ASC"
        );
        
        $categorias = [];
        while ($row = $result->fetch_assoc()) {
            $categorias[] = $row;
        }
        
        sendResponse($categorias);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// ============================================
// RUTAS: PRODUCTOS
// ============================================

if ($segments[0] === 'productos' && $method === 'GET') {
    try {
        $sql = "SELECT p.id, p.comerciante_id, p.categoria_id, p.nombre, p.descripcion, 
                       p.precio, p.stock, p.foto_principal, p.fotos, p.rating, 
                       p.numero_resenas, p.activo, p.fecha_creacion,
                       c.nombre_negocio
                FROM productos p
                LEFT JOIN comerciantes c ON p.comerciante_id = c.id
                WHERE p.activo = 1";
        
        // Filtros opcionales
        if (isset($_GET['categoria_id'])) {
            $catId = $_GET['categoria_id'];
            $sql .= " AND p.categoria_id = '{$catId}'";
        }
        
        if (isset($_GET['comerciante_id'])) {
            $comId = $_GET['comerciante_id'];
            $sql .= " AND p.comerciante_id = '{$comId}'";
        }
        
        $sql .= " ORDER BY p.fecha_creacion DESC";
        
        $result = Database::query($sql);
        
        $productos = [];
        while ($row = $result->fetch_assoc()) {
            if ($row['fotos']) {
                $row['fotos'] = json_decode($row['fotos'], true);
            }
            $productos[] = $row;
        }
        
        sendResponse($productos);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// Obtener un producto específico
if (count($segments) === 2 && $segments[0] === 'productos' && $method === 'GET') {
    try {
        $productId = $segments[1];
        $result = Database::query(
            "SELECT * FROM productos WHERE id = '{$productId}' AND activo = 1"
        );
        
        if ($result->num_rows === 0) {
            sendError('Producto no encontrado', 404);
        }
        
        $producto = $result->fetch_assoc();
        if ($producto['fotos']) {
            $producto['fotos'] = json_decode($producto['fotos'], true);
        }
        
        sendResponse($producto);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// ============================================
// RUTAS: PEDIDOS
// ============================================

if ($segments[0] === 'pedidos' && $method === 'GET') {
    try {
        // Simulamos que el cliente_id viene del token (en producción usar JWT)
        $clienteId = $_GET['cliente_id'] ?? $_GET['user_id'] ?? null;
        
        if (!$clienteId) {
            sendError('Falta cliente_id', 400);
        }
        
        $result = Database::query(
            "SELECT p.*, c.nombre_negocio 
             FROM pedidos p
             LEFT JOIN comerciantes c ON p.comerciante_id = c.id
             WHERE p.cliente_id = '{$clienteId}'
             ORDER BY p.fecha_creacion DESC"
        );
        
        $pedidos = [];
        while ($row = $result->fetch_assoc()) {
            $pedidos[] = $row;
        }
        
        sendResponse($pedidos);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// Crear pedido
if ($segments[0] === 'pedidos' && $method === 'POST') {
    try {
        $input = getInput();
        $clienteId = $input['cliente_id'] ?? null;
        $comercianteId = $input['comerciante_id'] ?? null;
        $items = $input['items'] ?? [];
        $subtotal = $input['subtotal'] ?? 0;
        $costoEnvio = $input['costo_envio'] ?? 0;
        $comisiones = ($subtotal * 0.08); // 8% de comisión
        $total = $subtotal + $costoEnvio;
        $direccion = $input['direccion_entrega'] ?? $input['direccionEntrega'] ?? '';
        $latitudEntrega = $input['latitud_entrega'] ?? $input['latitudEntrega'] ?? null;
        $longitudEntrega = $input['longitud_entrega'] ?? $input['longitudEntrega'] ?? null;
        
        if (!$clienteId || !$comercianteId || empty($items)) {
            sendError('Datos incompletos', 400);
        }
        
        $pedidoId = generateId();
        
        // Insertar pedido
        Database::query(
            "INSERT INTO pedidos 
            (id, cliente_id, comerciante_id, estado, subtotal, costo_envio, comisiones, total, direccion_entrega, latitud_entrega, longitud_entrega) 
            VALUES ('{$pedidoId}', '{$clienteId}', '{$comercianteId}', 'pendiente', $subtotal, $costoEnvio, $comisiones, $total, '{$direccion}', " . ($latitudEntrega !== null ? $latitudEntrega : 'NULL') . ", " . ($longitudEntrega !== null ? $longitudEntrega : 'NULL') . ")"
        );
        
        // Insertar detalles
        foreach ($items as $item) {
            $detalleId = generateId();
            $productoId = $item['producto_id'] ?? '';
            $nombre = $item['producto_nombre'] ?? '';
            $precio = $item['precio_unitario'] ?? 0;
            $cantidad = $item['cantidad'] ?? 1;
            $subtotalItem = $precio * $cantidad;
            
            Database::query(
                "INSERT INTO detalles_pedidos 
                (id, pedido_id, producto_id, producto_nombre, precio_unitario, cantidad, subtotal) 
                VALUES ('{$detalleId}', '{$pedidoId}', '{$productoId}', '{$nombre}', $precio, $cantidad, $subtotalItem)"
            );
            
            // Reducir stock
            Database::query("UPDATE productos SET stock = stock - $cantidad WHERE id = '{$productoId}'");
        }
        
        // Insertar pago (pendiente)
        $pagoId = generateId();
        Database::query(
            "INSERT INTO pagos 
            (id, pedido_id, monto, tipo_pago, estado) 
            VALUES ('{$pagoId}', '{$pedidoId}', $total, 'efectivo', 'pendiente')"
        );
        
        sendResponse([
            'pedido_id' => $pedidoId,
            'estado' => 'pendiente',
            'total' => $total,
            'mensaje' => 'Pedido creado exitosamente'
        ], 201);
        
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// Obtener un pedido específico
if (count($segments) === 2 && $segments[0] === 'pedidos' && $method === 'GET') {
    try {
        $pedidoId = $segments[1];
        $result = Database::query("SELECT * FROM pedidos WHERE id = '{$pedidoId}'");
        
        if ($result->num_rows === 0) {
            sendError('Pedido no encontrado', 404);
        }
        
        $pedido = $result->fetch_assoc();
        
        // Obtener detalles
        $detallesResult = Database::query("SELECT * FROM detalles_pedidos WHERE pedido_id = '{$pedidoId}'");
        $detalles = [];
        while ($detalle = $detallesResult->fetch_assoc()) {
            $detalles[] = $detalle;
        }
        
        $pedido['detalles'] = $detalles;
        
        sendResponse($pedido);
    } catch (Exception $e) {
        sendError($e->getMessage(), 500);
    }
}

// ============================================
// RUTAS NO ENCONTRADAS
// ============================================

sendError('Ruta no encontrada: ' . $path, 404);
?>
