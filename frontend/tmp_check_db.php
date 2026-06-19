<?php
try {
    $pdo = new PDO('mysql:host=127.0.0.1;dbname=mdrmarket;charset=utf8', 'root', '');
    $stmt = $pdo->query("SELECT * FROM Cliente WHERE id=9");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    if (empty($rows)) {
        echo "NO_ROWS_CLIENTE\n";
    } else {
        foreach ($rows as $r) {
            foreach ($r as $k => $v) {
                echo "$k=$v | ";
            }
            echo PHP_EOL;
        }
    }
} catch (Exception $e) {
    echo "ERR:" . $e->getMessage() . "\n";
}
