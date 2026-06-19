<?php
class Database {
    private static $conn = null;

    public static function getConnection() {
        if (self::$conn === null) {
            $host = 'localhost';
            $user = 'root';
            $pass = '';
            $db   = 'mdrmarket';

            $mysqli = new mysqli($host, $user, $pass, $db);
            if ($mysqli->connect_error) {
                http_response_code(500);
                echo json_encode(['success' => false, 'error' => 'DB connection error: ' . $mysqli->connect_error]);
                exit();
            }
            $mysqli->set_charset('utf8mb4');
            self::$conn = $mysqli;
        }
        return self::$conn;
    }

    public static function prepareAndExecute($sql, $types = null, $params = []) {
        $conn = self::getConnection();
        $stmt = $conn->prepare($sql);
        if ($stmt === false) {
            throw new Exception('Prepare failed: ' . $conn->error);
        }
        if ($types && !empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        return $stmt;
    }
}
