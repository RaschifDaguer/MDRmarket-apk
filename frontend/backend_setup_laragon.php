<?php
/**
 * INSTRUCCIONES PARA CONFIGURAR LARAGON CON MYSQL
 * 
 * 1. Asegúrate que Laragon esté corriendo (Apache + MySQL)
 * 2. Coloca este archivo en: C:\laragon\www\mdrmarket_api\
 * 3. Accede a http://localhost/mdrmarket_api/
 * 
 * CREDENCIALES MYSQL (Laragon por defecto):
 * - Host: localhost
 * - User: root
 * - Password: (vacío)
 * - Database: mdrmarket
 */

// Habilitar CORS para que Flutter pueda conectarse
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=utf-8');

// Manejar preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// Conexión a MySQL
$host = 'localhost';
$user = 'root';
$password = '';
$database = 'mdrmarket';

try {
    $conn = new mysqli($host, $user, $password, $database);
    
    if ($conn->connect_error) {
        throw new Exception('Error de conexión: ' . $conn->connect_error);
    }
    
    // Configurar charset
    $conn->set_charset('utf8mb4');
    
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);
    exit();
}

// Rutas básicas de ejemplo
$method = $_SERVER['REQUEST_METHOD'];
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$path = str_replace('/mdrmarket_api', '', $path);

// Ejemplo: GET /api/test
if ($path === '/api/test') {
    echo json_encode([
        'success' => true,
        'message' => 'Conexión exitosa a la base de datos mdrmarket',
        'database' => $database
    ]);
    exit();
}

// Ejemplo: POST /api/login
if ($path === '/api/auth/login' && $method === 'POST') {
    $data = json_decode(file_get_contents('php://input'), true);
    
    $email = $conn->real_escape_string($data['email'] ?? '');
    $password = $data['password'] ?? '';
    
    $result = $conn->query("SELECT * FROM usuarios WHERE email = '$email' LIMIT 1");
    
    if ($result && $result->num_rows > 0) {
        $user = $result->fetch_assoc();
        
        if (password_verify($password, $user['contraseña'])) {
            unset($user['contraseña']);
            echo json_encode([
                'success' => true,
                'data' => $user
            ]);
        } else {
            http_response_code(401);
            echo json_encode([
                'success' => false,
                'message' => 'Contraseña incorrecta'
            ]);
        }
    } else {
        http_response_code(404);
        echo json_encode([
            'success' => false,
            'message' => 'Usuario no encontrado'
        ]);
    }
    exit();
}

// Ruta no encontrada
http_response_code(404);
echo json_encode([
    'success' => false,
    'message' => 'Ruta no encontrada'
]);

$conn->close();
?>
