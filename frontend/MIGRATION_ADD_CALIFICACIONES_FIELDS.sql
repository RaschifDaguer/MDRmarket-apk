-- Migración: Agregar campos de estrellas separadas para producto y repartidor
-- Ejecuta este script después de crear la base de datos inicial

ALTER TABLE calificaciones ADD COLUMN IF NOT EXISTS estrellas_producto INT DEFAULT 5 AFTER calificacion;
ALTER TABLE calificaciones ADD COLUMN IF NOT EXISTS estrellas_repartidor INT DEFAULT 5 AFTER estrellas_producto;

-- Opcional: si quieres renombrar el campo 'calificacion' a 'calificacion_legacy' para evitar confusión
-- ALTER TABLE calificaciones RENAME COLUMN calificacion TO calificacion_legacy;

-- Opcional: actualizar la estructura de las foreign keys si es necesario
-- No es necesario porque ya están definidas correctamente en el script original
