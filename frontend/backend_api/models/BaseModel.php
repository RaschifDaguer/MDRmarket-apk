<?php
require_once __DIR__ . '/../config/Database.php';

class BaseModel {
    protected $conn;

    public function __construct() {
        $this->conn = Database::getConnection();
    }

    protected function fetchAll($stmt) {
        $res = $stmt->get_result();
        $rows = [];
        if ($res) {
            while ($row = $res->fetch_assoc()) {
                $rows[] = $row;
            }
        }
        return $rows;
    }

    protected function fetchOne($stmt) {
        $res = $stmt->get_result();
        if ($res && $res->num_rows > 0) {
            return $res->fetch_assoc();
        }
        return null;
    }
}
