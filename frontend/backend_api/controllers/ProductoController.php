<?php
require_once __DIR__ . '/../models/BaseModel.php';

class ProductoController extends BaseModel {
    public function list($filters = []) {
        $sql = "SELECT p.id, p.comerciante_id, p.categoria_id, p.nombre, p.descripcion, p.precio, p.stock, p.foto_principal, p.fotos FROM productos p WHERE p.activo = 1";
        $params = [];
        if (!empty($filters['categoria_id'])) {
            $sql .= " AND p.categoria_id = ?";
            $params[] = $filters['categoria_id'];
        }
        if (!empty($filters['comerciante_id'])) {
            $sql .= " AND p.comerciante_id = ?";
            $params[] = $filters['comerciante_id'];
        }
        $sql .= " ORDER BY p.fecha_creacion DESC";

        $stmt = $this->conn->prepare($sql);
        if (!empty($params)) {
            $types = str_repeat('s', count($params));
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $rows = $this->fetchAll($stmt);
        foreach ($rows as &$row) {
            if (!empty($row['fotos'])) {
                $row['fotos'] = json_decode($row['fotos'], true);
            }
        }
        return $rows;
    }

    public function get($id) {
        $sql = "SELECT * FROM productos WHERE id = ? AND activo = 1 LIMIT 1";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $id);
        $stmt->execute();
        $row = $this->fetchOne($stmt);
        if ($row && !empty($row['fotos'])) $row['fotos'] = json_decode($row['fotos'], true);
        return $row;
    }
}
