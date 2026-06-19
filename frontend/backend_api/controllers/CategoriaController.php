<?php
require_once __DIR__ . '/../models/BaseModel.php';

class CategoriaController extends BaseModel {
    public function list() {
        $sql = "SELECT id, nombre, descripcion, icono FROM categorias WHERE activa = 1 ORDER BY orden ASC";
        $stmt = $this->conn->prepare($sql);
        $stmt->execute();
        return $this->fetchAll($stmt);
    }

    public function get($id) {
        $sql = "SELECT id, nombre, descripcion, icono FROM categorias WHERE id = ? LIMIT 1";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('s', $id);
        $stmt->execute();
        return $this->fetchOne($stmt);
    }
}
