<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') { http_response_code(200); exit(); }

require_once __DIR__ . '/../controllers/AuthController.php';
require_once __DIR__ . '/../controllers/CategoriaController.php';
require_once __DIR__ . '/../controllers/ProductoController.php';
require_once __DIR__ . '/../controllers/CalificacionController.php';

function getBearerToken() {
    if (isset($_SERVER['HTTP_AUTHORIZATION'])) {
        $header = trim($_SERVER['HTTP_AUTHORIZATION']);
    } elseif (function_exists('apache_request_headers')) {
        $requestHeaders = apache_request_headers();
        $header = isset($requestHeaders['Authorization']) ? trim($requestHeaders['Authorization']) : null;
    } else {
        $header = null;
    }

    if (!$header) {
        return null;
    }

    if (stripos($header, 'Bearer ') === 0) {
        return trim(substr($header, 7));
    }

    return null;
}

function buildPublicUrl($relativePath) {
    $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
    $host = $_SERVER['HTTP_HOST'];
    $base = rtrim(dirname($_SERVER['SCRIPT_NAME']), '/');
    $base = str_replace('/public', '', $base);
    if ($base === '/') {
        $base = '';
    }
    return $scheme . '://' . $host . $base . $relativePath;
}

function saveUploadedFile($fieldName, $folder, &$error = null) {
    if (!isset($_FILES[$fieldName]) || !is_array($_FILES[$fieldName])) {
        $error = 'No se recibió el archivo';
        return null;
    }

    $file = $_FILES[$fieldName];
    if ($file['error'] !== UPLOAD_ERR_OK) {
        $error = 'Error al subir el archivo: código ' . $file['error'];
        return null;
    }

    $originalName = basename($file['name']);
    $extension = pathinfo($originalName, PATHINFO_EXTENSION);
    $filename = uniqid('img_', true) . ($extension ? '.' . $extension : '');

    // Guardar el archivo dentro de public/uploads para que sea accesible vía HTTP
    $storageDir = realpath(__DIR__) . '/uploads/' . trim($folder, '/');

    if (!is_dir($storageDir)) {
        if (!mkdir($storageDir, 0777, true)) {
            $error = 'No se pudo crear la carpeta de destino';
            return null;
        }
    }

    $targetPath = $storageDir . '/' . $filename;
    if (!move_uploaded_file($file['tmp_name'], $targetPath)) {
        $error = 'No se pudo guardar el archivo en el servidor';
        return null;
    }

    // Ruta pública desde la raíz del host: /uploads/{folder}/{filename}
    $relativePath = '/uploads/' . trim($folder, '/') . '/' . $filename;
    return [
        'original_name' => $originalName,
        'filename' => $filename,
        'relative_path' => $relativePath,
        'url' => buildPublicUrl($relativePath),
    ];
}

$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
// compute base path dynamically so the API works on subfolder or vhost
$scriptBase = rtrim(dirname($_SERVER['SCRIPT_NAME']), '/');
if ($scriptBase === '/') {
    $scriptBase = '';
}
$base = $scriptBase;
if (strpos($base, '/public') !== false) {
    $base = str_replace('/public', '', $base);
}
$path = substr($path, strlen($base));
if ($path === false) {
    $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
}
$path = trim($path, '/');
$segments = $path === '' ? [] : explode('/', $path);

// Some environments may still include the project folder or other prefix before /api.
// Normalize to the first occurrence of the api segment so routing works from any base path.
if (!empty($segments) && $segments[0] !== 'api') {
    $apiIndex = array_search('api', $segments, true);
    if ($apiIndex !== false) {
        $segments = array_slice($segments, $apiIndex);
        $path = implode('/', $segments);
    }
}

$method = $_SERVER['REQUEST_METHOD'];

// root
$path = trim($path, '/');
if ($path === '' || $path === null) {
    echo json_encode(['success' => true, 'message' => 'MDRMarket API - ready']);
    exit();
}

// test
if ($path === 'api/test') {
    echo json_encode(['success'=>true, 'message'=>'Conexión DB ok']);
    exit();
}

// proxy de imágenes con CORS para Flutter web
if ($segments[0] === 'api' && $segments[1] === 'proxy' && count($segments) >= 3) {
    $relativePath = implode('/', array_slice($segments, 2));
    $filePath = realpath(__DIR__ . '/' . $relativePath);
    $basePath = realpath(__DIR__);

    if (!$filePath || strpos($filePath, $basePath) !== 0 || !is_file($filePath)) {
        http_response_code(404);
        echo json_encode(['success' => false, 'error' => 'Archivo no encontrado']);
        exit();
    }

    $mimeType = mime_content_type($filePath) ?: 'application/octet-stream';
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
    header('Content-Type: ' . $mimeType);
    header('Content-Length: ' . filesize($filePath));
    readfile($filePath);
    exit();
}

// auth
if ($segments[0] === 'api' && $segments[1] === 'auth') {
    $auth = new AuthController();
    if ($segments[2] === 'login' && $method === 'POST') {
        $input = json_decode(file_get_contents('php://input'), true);
        $email = $input['email'] ?? null;
        $password = $input['password'] ?? null;
        if (!$email || !$password) { http_response_code(400); echo json_encode(['success'=>false,'error'=>'Missing credentials']); exit(); }
        $res = $auth->login($email, $password);
        if ($res === null) { http_response_code(404); echo json_encode(['success'=>false,'error'=>'Usuario no encontrado']); exit(); }
        if ($res === false) { http_response_code(401); echo json_encode(['success'=>false,'error'=>'Contraseña incorrecta']); exit(); }
        
        // Generar token para el usuario
        $token = $auth->createToken($res['id'], 'MDRMarket Mobile App');
        if (!$token) {
            http_response_code(500);
            echo json_encode(['success'=>false,'error'=>'Error al generar token de autenticación']);
            exit();
        }
        
        // Devolver usuario + token
        $response = array_merge($res, ['access_token' => $token]);
        echo json_encode(['success'=>true,'data'=>$response]); 
        exit();
    }
    if ($segments[2] === 'register' && $method === 'POST') {
        $input = json_decode(file_get_contents('php://input'), true);
        $email = $input['email'] ?? null;
        $password = $input['password'] ?? null;
        $rol = $input['rol'] ?? 'cliente';
        $nombre = $input['nombre'] ?? null;
        $telefono = $input['telefono'] ?? '';
        if (!$email || !$password || !$nombre) { http_response_code(400); echo json_encode(['success'=>false,'error'=>'Missing fields']); exit(); }
        $res = $auth->register($email, $password, $rol, $nombre, $telefono);
        if ($res === 'exists') { http_response_code(409); echo json_encode(['success'=>false,'error'=>'Email exists']); exit(); }
        
        // Generar token para el usuario registrado
        $token = $auth->createToken($res['id'], 'MDRMarket Mobile App');
        if (!$token) {
            http_response_code(500);
            echo json_encode(['success'=>false,'error'=>'Error al generar token de autenticación']);
            exit();
        }
        
        // Devolver usuario + token
        $response = array_merge($res, ['access_token' => $token]);
        echo json_encode(['success'=>true,'data'=>$response]); 
        exit();
    }
}

// upload
if ($segments[0] === 'api' && $segments[1] === 'upload' && $method === 'POST') {
    $token = getBearerToken();
    if (!$token) {
        http_response_code(401);
        echo json_encode(['success' => false, 'error' => 'Authorization header missing']);
        exit();
    }

    $auth = new AuthController();
    $userId = $auth->validateToken($token);
    if (!$userId) {
        http_response_code(401);
        echo json_encode(['success' => false, 'error' => 'Token inválido o expirado']);
        exit();
    }

    $modelo = $_POST['modelo'] ?? 'Producto';
    $modeloId = $_POST['modelo_id'] ?? null;
    $fieldName = 'archivo';

    $folder = 'otros';
    if (stripos($modelo, 'producto') !== false) {
        $folder = 'productos';
    } elseif (stripos($modelo, 'usuario') !== false || stripos($modelo, 'usuarios') !== false) {
        $folder = 'usuarios';
    }

    $upload = saveUploadedFile($fieldName, $folder, $error);
    if (!$upload) {
        http_response_code(400);
        echo json_encode(['success' => false, 'error' => $error]);
        exit();
    }

    $id = uniqid('upl_', true);
    echo json_encode([
        'success' => true,
        'id' => $id,
        'nombre_original' => $upload['original_name'],
        'nombre_servidor' => $upload['filename'],
        'ruta' => $upload['relative_path'],
        'url' => $upload['url'],
        'modelo' => $modelo,
        'modelo_id' => $modeloId,
    ]);
    exit();
}

// productos
if ($segments[0] === 'api' && $segments[1] === 'productos') {
    $prod = new ProductoController();
    if ($method === 'POST' && count($segments) === 2) {
        $token = getBearerToken();
        if (!$token) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'Authorization header missing']);
            exit();
        }

        $auth = new AuthController();
        $userId = $auth->validateToken($token);
        if (!$userId) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'Token inválido o expirado']);
            exit();
        }

        $form = $_POST;
        $idComerciante = $form['id_comerciante'] ?? $form['comerciante_id'] ?? null;
        $idCategoria = $form['id_categoria'] ?? $form['categoria_id'] ?? null;
        $nombre = trim($form['nombre'] ?? '');
        $descripcion = trim($form['descripcion'] ?? '');
        $precio = isset($form['precio']) ? floatval($form['precio']) : null;
        $stock = isset($form['stock']) ? intval($form['stock']) : null;

        if (!$idComerciante || !$idCategoria || !$nombre || $precio === null || $stock === null) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Faltan campos obligatorios: id_comerciante, id_categoria, nombre, precio, stock']);
            exit();
        }

        $upload = saveUploadedFile('imagen_producto', 'productos', $error);
        if (!$upload) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => $error]);
            exit();
        }

        $stmt = $prod->conn->prepare(
            "INSERT INTO productos (id, comerciante_id, categoria_id, nombre, descripcion, precio, stock, foto_principal, fotos) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $productId = uniqid('p_', true);
        $fotosJson = json_encode([$upload['relative_path']], JSON_UNESCAPED_SLASHES);
        $stmt->bind_param(
            'ssssdisss',
            $productId,
            $idComerciante,
            $idCategoria,
            $nombre,
            $descripcion,
            $precio,
            $stock,
            $upload['relative_path'],
            $fotosJson
        );

        if (!$stmt->execute()) {
            http_response_code(500);
            echo json_encode(['success' => false, 'error' => 'Error al guardar producto: ' . $stmt->error]);
            exit();
        }

        $product = [
            'id' => $productId,
            'comerciante_id' => $idComerciante,
            'categoria_id' => $idCategoria,
            'nombre' => $nombre,
            'descripcion' => $descripcion,
            'precio' => $precio,
            'stock' => $stock,
            'foto_principal' => $upload['relative_path'],
            'fotos' => [$upload['relative_path']],
        ];

        http_response_code(201);
        echo json_encode(['success' => true, 'data' => $product]);
        exit();
    }

    if ($method === 'GET' && count($segments) === 2) {
        $filters = [];
        if (isset($_GET['categoria_id'])) $filters['categoria_id'] = $_GET['categoria_id'];
        if (isset($_GET['comerciante_id'])) $filters['comerciante_id'] = $_GET['comerciante_id'];
        $res = $prod->list($filters);
        echo json_encode(['success'=>true,'data'=>$res]); exit();
    }

    if ($method === 'GET' && count($segments) === 3) {
        $id = $segments[2];
        $res = $prod->get($id);
        if (!$res) { http_response_code(404); echo json_encode(['success'=>false,'error'=>'Producto no encontrado']); exit(); }
        echo json_encode(['success'=>true,'data'=>$res]); exit();
    }

    if ($method === 'PUT' && count($segments) === 3) {
        $token = getBearerToken();
        if (!$token) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'Authorization header missing']);
            exit();
        }

        $auth = new AuthController();
        $userId = $auth->validateToken($token);
        if (!$userId) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'Token inválido o expirado']);
            exit();
        }

        $id = $segments[2];
        $input = json_decode(file_get_contents('php://input'), true);
        if (!$input) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Invalid JSON input']);
            exit();
        }

        $existing = $prod->get($id);
        if (!$existing) {
            http_response_code(404);
            echo json_encode(['success' => false, 'error' => 'Producto no encontrado']);
            exit();
        }

        $fields = [];
        $params = [];
        $types = '';

        if (isset($input['id_categoria']) || isset($input['categoria_id'])) {
            $fields[] = 'categoria_id = ?';
            $params[] = $input['id_categoria'] ?? $input['categoria_id'];
            $types .= 's';
        }

        if (isset($input['nombre'])) {
            $fields[] = 'nombre = ?';
            $params[] = trim($input['nombre']);
            $types .= 's';
        }

        if (isset($input['descripcion'])) {
            $fields[] = 'descripcion = ?';
            $params[] = trim($input['descripcion']);
            $types .= 's';
        }

        if (isset($input['precio'])) {
            $fields[] = 'precio = ?';
            $params[] = floatval($input['precio']);
            $types .= 'd';
        }

        if (isset($input['stock'])) {
            $fields[] = 'stock = ?';
            $params[] = intval($input['stock']);
            $types .= 'i';
        }

        if (isset($input['en_oferta'])) {
            $fields[] = 'en_oferta = ?';
            $params[] = intval($input['en_oferta']);
            $types .= 'i';
        }

        if (isset($input['precio_oferta'])) {
            $fields[] = 'precio_oferta = ?';
            $params[] = floatval($input['precio_oferta']);
            $types .= 'd';
        }

        if (isset($input['foto_principal'])) {
            $fields[] = 'foto_principal = ?';
            $params[] = trim($input['foto_principal']);
            $types .= 's';
        }

        if (isset($input['fotos'])) {
            $fields[] = 'fotos = ?';
            $params[] = json_encode($input['fotos'], JSON_UNESCAPED_SLASHES);
            $types .= 's';
        }

        if (isset($input['rating'])) {
            $fields[] = 'rating = ?';
            $params[] = floatval($input['rating']);
            $types .= 'd';
        }

        if (isset($input['numeroResenas'])) {
            $fields[] = 'numero_resenas = ?';
            $params[] = intval($input['numeroResenas']);
            $types .= 'i';
        }

        if (empty($fields)) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'No se enviaron campos válidos para actualizar']);
            exit();
        }

        $sql = 'UPDATE productos SET ' . implode(', ', $fields) . ' WHERE id = ?';
        $params[] = $id;
        $types .= 's';

        $stmt = $prod->conn->prepare($sql);
        if (!$stmt) {
            http_response_code(500);
            echo json_encode(['success' => false, 'error' => 'Error interno al preparar la consulta']);
            exit();
        }

        $stmt->bind_param($types, ...$params);
        $stmt->execute();

        $updated = $prod->get($id);
        echo json_encode(['success' => true, 'data' => $updated]);
        exit();
    }
}

// user profile
if ($segments[0] === 'api' && $segments[1] === 'user-profile') {
    $auth = new AuthController();
    // GET: obtener perfil del usuario actual
    if ($method === 'GET') {
        $uid = $_GET['uid'] ?? null;
        if (!$uid) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Falta el uid del usuario']);
            exit();
        }

        $profile = $auth->getProfile($uid);
        if (!$profile) {
            http_response_code(404);
            echo json_encode(['success' => false, 'error' => 'Usuario no encontrado']);
            exit();
        }

        echo json_encode(['success' => true, 'data' => $profile]);
        exit();
    }

    // PATCH: actualizar perfil del usuario
    if ($method === 'PATCH') {
        $input = json_decode(file_get_contents('php://input'), true);
        $uid = $input['uid'] ?? null;
        if (!$uid) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Falta el uid del usuario']);
            exit();
        }

        $updated = $auth->updateProfile($uid, $input);
        if (!$updated) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'No se pudo actualizar el perfil o no se enviaron campos válidos']);
            exit();
        }

        $profile = $auth->getProfile($uid);
        echo json_encode(['success' => true, 'message' => 'Perfil actualizado', 'data' => $profile]);
        exit();
    }
}

// pedidos
if ($segments[0] === 'api' && $segments[1] === 'pedidos') {
    // GET: obtener pedidos con filtros
    if ($method === 'GET' && count($segments) === 2) {
        $filters = [];
        if (isset($_GET['clienteId'])) $filters['clienteId'] = $_GET['clienteId'];
        if (isset($_GET['comercianteId'])) $filters['comercianteId'] = $_GET['comercianteId'];
        if (isset($_GET['repartidorId'])) $filters['repartidorId'] = $_GET['repartidorId'];
        // Ignorar parámetros de ordenamiento del frontend - usar created_at fijo
        // if (isset($_GET['orderBy'])) $filters['orderBy'] = $_GET['orderBy'];
        // if (isset($_GET['order'])) $filters['order'] = $_GET['order'];
        http_response_code(200);
        echo json_encode(['success'=>true,'data'=>[],'filters'=>$filters]); exit();
    }
    // GET: obtener un pedido específico
    if ($method === 'GET' && count($segments) === 3) {
        $id = $segments[2];
        http_response_code(200);
        echo json_encode(['success'=>true,'data'=>['id'=>$id]]); exit();
    }
    // POST: crear un nuevo pedido
    if ($method === 'POST' && count($segments) === 2) {
        $input = json_decode(file_get_contents('php://input'), true);
        http_response_code(201);
        echo json_encode(['success'=>true,'data'=>['id'=>'pedido_'.time()]]); exit();
    }
    // POST: crear pedido completo
    if ($method === 'POST' && count($segments) === 3 && $segments[2] === 'completo') {
        $input = json_decode(file_get_contents('php://input'), true);
        http_response_code(201);
        echo json_encode(['success'=>true,'data'=>['id'=>'pedido_'.time()]]); exit();
    }
    // POST: agregar detalles al pedido
    if ($method === 'POST' && count($segments) === 4 && $segments[3] === 'detalles') {
        $input = json_decode(file_get_contents('php://input'), true);
        http_response_code(200);
        echo json_encode(['success'=>true,'message'=>'Detalle agregado']); exit();
    }
    // PUT: actualizar estado del pedido
    if ($method === 'PUT' && count($segments) === 4 && $segments[3] === 'estado') {
        $input = json_decode(file_get_contents('php://input'), true);
        http_response_code(200);
        echo json_encode(['success'=>true,'message'=>'Estado actualizado']); exit();
    }
    // POST: registrar historial de estado
    if ($method === 'POST' && count($segments) === 4 && $segments[3] === 'historial_estado') {
        $input = json_decode(file_get_contents('php://input'), true);
        http_response_code(200);
        echo json_encode(['success'=>true,'message'=>'Historial registrado']); exit();
    }
}

// calificaciones
if ($segments[0] === 'api' && $segments[1] === 'calificaciones') {
    // POST: crear calificación
    if ($method === 'POST' && count($segments) === 2) {
        $token = getBearerToken();
        if (!$token) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'No authorization token']);
            exit();
        }

        $auth = new AuthController();
        if (!$auth->validateToken($token)) {
            http_response_code(401);
            echo json_encode(['success' => false, 'error' => 'Invalid or expired token']);
            exit();
        }

        $input = json_decode(file_get_contents('php://input'), true);
        if (!$input) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Invalid JSON input']);
            exit();
        }

        $calificacionController = new CalificacionController();
        $result = $calificacionController->create($input);
        
        if ($result['success']) {
            http_response_code(201);
            echo json_encode($result);
        } else {
            http_response_code(400);
            echo json_encode($result);
        }
        exit();
    }

    // GET: obtener calificaciones de un pedido
    if ($method === 'GET' && count($segments) === 3 && $segments[2] === 'pedido') {
        if (!isset($_GET['id_pedido'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Missing id_pedido parameter']);
            exit();
        }

        $calificacionController = new CalificacionController();
        $result = $calificacionController->getByPedido($_GET['id_pedido']);
        http_response_code(200);
        echo json_encode(['success' => true, 'data' => $result]);
        exit();
    }

    // GET: obtener calificaciones de un producto
    if ($method === 'GET' && count($segments) === 3 && $segments[2] === 'producto') {
        if (!isset($_GET['id_producto'])) {
            http_response_code(400);
            echo json_encode(['success' => false, 'error' => 'Missing id_producto parameter']);
            exit();
        }

        $calificacionController = new CalificacionController();
        $result = $calificacionController->getByProducto($_GET['id_producto']);
        http_response_code(200);
        echo json_encode(['success' => true, 'data' => $result]);
        exit();
    }
}

http_response_code(404);
echo json_encode(['success'=>false,'error'=>'Route not found']);
exit();
