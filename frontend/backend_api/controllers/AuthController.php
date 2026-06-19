<?php
require_once __DIR__ . '/../models/BaseModel.php';

class AuthController extends BaseModel {
    /**
     * Genera y guarda un token Sanctum en la tabla personal_access_tokens
     * Retorna el token en formato: id|hash
     */
    public function createToken($userId, $tokenName = 'API Token') {
        // Generar token: id|hash
        $id = uniqid('', true);
        $randomBytes = bin2hex(random_bytes(32)); // 64 caracteres hex
        $token = $id . '|' . $randomBytes;
        
        // Hash del token para almacenar (como Sanctum)
        $hashedToken = hash('sha256', $token);
        
        // Guardar en personal_access_tokens
        $stmt = $this->conn->prepare(
            "INSERT INTO personal_access_tokens (tokenable_type, tokenable_id, name, token, abilities, created_at, updated_at) 
             VALUES (?, ?, ?, ?, ?, NOW(), NOW())"
        );
        
        $tokenableType = 'App\\Models\\User';
        $abilities = json_encode(['*']); // permisos completos
        
        $stmt->bind_param('sssss', $tokenableType, $userId, $tokenName, $hashedToken, $abilities);
        
        if (!$stmt->execute()) {
            error_log("Error creating token: " . $stmt->error);
            return null;
        }
        
        return $token; // Retornar el token completo (no el hash)
    }

    public function validateToken($token) {
        if (!$token) {
            return false;
        }

        $hashedToken = hash('sha256', $token);
        $stmt = $this->conn->prepare("SELECT tokenable_id FROM personal_access_tokens WHERE token = ? LIMIT 1");
        if (!$stmt) {
            return false;
        }

        $stmt->bind_param('s', $hashedToken);
        $stmt->execute();
        $result = $stmt->get_result();
        if (!$result || $result->num_rows === 0) {
            return false;
        }

        $row = $result->fetch_assoc();
        return $row['tokenable_id'] ?? false;
    }

    public function login($email, $password) {
        $sql = "SELECT id, email, nombre, telefono, foto_perfil AS fotoPerfil, rol, estado FROM usuarios WHERE email = ? LIMIT 1";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $email);
        $stmt->execute();
        $user = $this->fetchOne($stmt);
        if (!$user) return null;

        // obtener contraseña
        $pwStmt = $this->conn->prepare("SELECT contraseña FROM usuarios WHERE id = ? LIMIT 1");
        $pwStmt->bind_param('s', $user['id']);
        $pwStmt->execute();
        $pwRow = $this->fetchOne($pwStmt);
        if (!$pwRow) return null;

        if (!password_verify($password, $pwRow['contraseña'])) return false;

        // actualizar ultimo acceso
        $upd = $this->conn->prepare("UPDATE usuarios SET ultimo_acceso = NOW() WHERE id = ?");
        $upd->bind_param('s', $user['id']);
        $upd->execute();

        return $user;
    }

    public function register($email, $password, $rol, $nombre, $telefono = '') {
        // validar existencia
        $chk = $this->conn->prepare("SELECT id FROM usuarios WHERE email = ? LIMIT 1");
        $chk->bind_param('s', $email);
        $chk->execute();
        $exists = $this->fetchOne($chk);
        if ($exists) return 'exists';

        $id = uniqid('u_', true);
        $hash = password_hash($password, PASSWORD_BCRYPT);
        $stmt = $this->conn->prepare("INSERT INTO usuarios (id, email, contraseña, nombre, telefono, rol, estado) VALUES (?, ?, ?, ?, ?, ?, 'activo')");
        $stmt->bind_param('ssssss', $id, $email, $hash, $nombre, $telefono, $rol);
        $stmt->execute();

        // crear comerciante o repartidor si aplica
        if ($rol === 'comerciante') {
            $comId = uniqid('m_', true);
            $nombreNegocio = $nombre . ' Store';
            $this->conn->prepare("INSERT INTO comerciantes (id, usuario_id, nombre_negocio, ruc, razon_social) VALUES (?, ?, ?, '', '')")
                 ->bind_param('sss', $comId, $id, $nombreNegocio)
                 ->execute();
        }
        if ($rol === 'repartidor') {
            $repId = uniqid('r_', true);
            $this->conn->prepare("INSERT INTO repartidores (id, usuario_id) VALUES (?, ?)")
                 ->bind_param('ss', $repId, $id)
                 ->execute();
        }

        return ['id' => $id, 'email' => $email, 'nombre' => $nombre, 'rol' => $rol];
    }

    public function getProfile($userId) {
        $sql = "SELECT id, email, nombre, telefono, foto_perfil AS fotoPerfil, rol, estado FROM usuarios WHERE id = ? LIMIT 1";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $userId);
        $stmt->execute();
        return $this->fetchOne($stmt);
    }

    public function updateProfile($userId, $data) {
        $map = [
            'nombre' => 'nombre',
            'telefono' => 'telefono',
            'fotoPerfil' => 'foto_perfil',
            'direccion' => 'direccion',
        ];

        $fields = [];
        $values = [];
        foreach ($map as $key => $column) {
            if (array_key_exists($key, $data) && $data[$key] !== null) {
                $fields[] = "$column = ?";
                $values[] = $data[$key];
            }
        }

        if (empty($fields)) {
            return false;
        }

        $sql = "UPDATE usuarios SET " . implode(', ', $fields) . " WHERE id = ?";
        $stmt = $this->conn->prepare($sql);
        if (!$stmt) {
            return false;
        }

        $types = str_repeat('s', count($values) + 1);
        $params = array_merge([$types], $values, [$userId]);
        $bindParams = [];
        foreach ($params as $key => $value) {
            $bindParams[$key] = &$params[$key];
        }
        call_user_func_array([$stmt, 'bind_param'], $bindParams);

        $stmt->execute();
        return $stmt->affected_rows >= 0;
    }
}
