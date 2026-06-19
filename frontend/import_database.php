<?php
/**
 * Importar la base de datos `mdrmarket` usando el archivo SQL del proyecto.
 *
 * Para usarlo, abre en el navegador:
 * http://localhost/mdrmarket/import_database.php
 *
 * Asegúrate de que Laragon esté corriendo (Apache + MySQL).
 */

set_time_limit(300);
header('Content-Type: text/html; charset=utf-8');

$host = 'localhost';
$user = 'root';
$password = '';
$sqlFile = __DIR__ . '/backend_laragon_CREATE_DATABASE.sql';

echo '<h1>Importador de base de datos MDRMarket</h1>';

if (!file_exists($sqlFile)) {
    echo '<p style="color:red;">No se encontró el archivo SQL en: ' . htmlspecialchars($sqlFile) . '</p>';
    exit;
}

$conn = new mysqli($host, $user, $password);
if ($conn->connect_error) {
    echo '<p style="color:red;">Error de conexión MySQL: ' . htmlspecialchars($conn->connect_error) . '</p>';
    exit;
}
$conn->set_charset('utf8mb4');

if (!$conn->query('CREATE DATABASE IF NOT EXISTS mdrmarket CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci')) {
    echo '<p style="color:red;">No se pudo crear la base de datos `mdrmarket`: ' . htmlspecialchars($conn->error) . '</p>';
    exit;
}

if (!$conn->select_db('mdrmarket')) {
    echo '<p style="color:red;">No se pudo seleccionar la base de datos `mdrmarket`: ' . htmlspecialchars($conn->error) . '</p>';
    exit;
}

$sql = file_get_contents($sqlFile);
if ($sql === false) {
    echo '<p style="color:red;">No se pudo leer el archivo SQL.</p>';
    exit;
}

if (!$conn->multi_query($sql)) {
    echo '<p style="color:red;">Error al ejecutar SQL: ' . htmlspecialchars($conn->error) . '</p>';
    exit;
}

$success = 0;
$error = null;

// Consumir resultados para que multi_query complete.
do {
    if ($result = $conn->store_result()) {
        $result->free();
        $success++;
    }
} while ($conn->more_results() && $conn->next_result());

if ($conn->errno) {
    $error = $conn->error;
}

if ($error) {
    echo '<p style="color:red;">Importación incompleta. Error: ' . htmlspecialchars($error) . '</p>';
} else {
    echo '<p style="color:green;">Importación completada correctamente.</p>';
    echo '<p>Se ejecutaron ' . $success . ' consultas.</p>';
}

$conn->close();
