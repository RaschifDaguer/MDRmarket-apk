<?php
require_once __DIR__ . '/../models/BaseModel.php';

class CalificacionController extends BaseModel {
    public function create($data) {
        // Validar campos requeridos (id_pedido es opcional ahora)
        $required = ['id_producto', 'estrellas_producto', 'estrellas_repartidor'];
        foreach ($required as $field) {
            if (!isset($data[$field]) || ($data[$field] === '' && $data[$field] !== '0')) {
                return ['success' => false, 'error' => "Campo requerido: $field"];
            }
        }

        // Si se proporcionó id_pedido, validar que el pedido existe
        $pedido_id = null;
        if (isset($data['id_pedido']) && trim($data['id_pedido']) !== '') {
            $pedido_id = $data['id_pedido'];
            $stmt = $this->conn->prepare("SELECT id FROM pedidos WHERE id = ? LIMIT 1");
            $stmt->bind_param('s', $pedido_id);
            $stmt->execute();
            if ($stmt->get_result()->num_rows === 0) {
                return ['success' => false, 'error' => 'The selected id pedido is invalid.'];
            }
        }

        // Validar que el producto existe
        $stmt = $this->conn->prepare("SELECT id FROM productos WHERE id = ? LIMIT 1");
        $stmt->bind_param('s', $data['id_producto']);
        $stmt->execute();
        if ($stmt->get_result()->num_rows === 0) {
            return ['success' => false, 'error' => 'El producto no existe.'];
        }

        // Insertar calificación
        $id = uniqid('cal_', true);
        $sql = "INSERT INTO calificaciones (id, pedido_id, producto_id, estrellas_producto, estrellas_repartidor, comentario, fecha) 
            VALUES (?, ?, ?, ?, ?, ?, NOW())";

        $stmt = $this->conn->prepare($sql);
        $estrellas_producto = intval($data['estrellas_producto']);
        $estrellas_repartidor = intval($data['estrellas_repartidor']);
        $comentario = $data['comentario'] ?? '';

        // $pedido_id puede ser null
        $stmt->bind_param('sssiis', $id, $pedido_id, $data['id_producto'], $estrellas_producto, $estrellas_repartidor, $comentario);

        if (!$stmt->execute()) {
            return ['success' => false, 'error' => 'Error al guardar calificación: ' . $stmt->error];
        }

        // Obtener ratings actualizados del producto
        $stmt = $this->conn->prepare("SELECT AVG(estrellas_producto) as rating_producto, AVG(estrellas_repartidor) as rating_general, COUNT(*) as total FROM calificaciones WHERE producto_id = ?");
        $stmt->bind_param('s', $data['id_producto']);
        $stmt->execute();
        $result = $stmt->get_result()->fetch_assoc();
        
        $rating_producto = 0;
        $rating_general = 0;
        $total = 0;
        
        if ($result) {
            $rating_producto = floatval($result['rating_producto']);
            $rating_general = floatval($result['rating_general']);
            $total = intval($result['total']);
            
            // Actualizar el producto con los nuevos ratings
            $updateStmt = $this->conn->prepare("UPDATE productos SET rating = ?, numero_resenas = ? WHERE id = ?");
            $updateStmt->bind_param('dis', $rating_producto, $total, $data['id_producto']);
            $updateStmt->execute();
        }

        return [
            'success' => true,
            'message' => 'Calificación guardada exitosamente',
            'calificacion_id' => $id,
            'rating_producto' => $rating_producto,
            'rating_general' => $rating_general
        ];
    }

    public function getByPedido($id_pedido) {
        $sql = "SELECT * FROM calificaciones WHERE pedido_id = ? ORDER BY fecha DESC";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $id_pedido);
        $stmt->execute();
        return $this->fetchAll($stmt);
    }

    public function getByProducto($id_producto) {
        $sql = "SELECT * FROM calificaciones WHERE producto_id = ? ORDER BY fecha DESC";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $id_producto);
        $stmt->execute();
        return $this->fetchAll($stmt);
    }
}
