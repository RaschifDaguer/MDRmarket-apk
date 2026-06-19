-- ========================================
-- MDRMarket - Script SQL para crear BD
-- Base de datos: mdrmarket
-- ========================================

-- -------- TABLA: USUARIOS --------
CREATE TABLE IF NOT EXISTS usuarios (
    id VARCHAR(36) PRIMARY KEY,
    email VARCHAR(150) UNIQUE NOT NULL,
    contraseña VARCHAR(255) NOT NULL,
    nombre VARCHAR(150),
    telefono VARCHAR(20),
    foto_perfil VARCHAR(500),
    rol ENUM('cliente', 'comerciante', 'repartidor', 'admin') DEFAULT 'cliente',
    estado ENUM('activo', 'inactivo', 'bloqueado', 'verificando') DEFAULT 'verificando',
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ultimo_acceso TIMESTAMP NULL,
    INDEXES (email, rol, estado)
);

-- -------- TABLA: COMERCIANTES --------
CREATE TABLE IF NOT EXISTS comerciantes (
    id VARCHAR(36) PRIMARY KEY,
    usuario_id VARCHAR(36) UNIQUE NOT NULL,
    nombre_negocio VARCHAR(255) NOT NULL,
    ruc VARCHAR(50) UNIQUE NOT NULL,
    razon_social VARCHAR(255) NOT NULL,
    verificado ENUM('no_verificado', 'verificando', 'verificado', 'rechazado') DEFAULT 'no_verificado',
    fecha_verificacion TIMESTAMP NULL,
    descripcion TEXT,
    foto_perfil VARCHAR(500),
    banner_foto VARCHAR(500),
    rating DECIMAL(3, 2) DEFAULT 0.00,
    total_ventas INT DEFAULT 0,
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    INDEXES (ruc, usuario_id, verificado)
);

-- -------- TABLA: REPARTIDORES --------
CREATE TABLE IF NOT EXISTS repartidores (
    id VARCHAR(36) PRIMARY KEY,
    usuario_id VARCHAR(36) UNIQUE NOT NULL,
    disponible BOOLEAN DEFAULT FALSE,
    verificado BOOLEAN DEFAULT FALSE,
    tipo_vehiculo ENUM('moto', 'bicicleta', 'auto', 'a_pie') DEFAULT 'moto',
    placa_vehiculo VARCHAR(20),
    numero_licencia VARCHAR(50),
    fecha_verificacion TIMESTAMP NULL,
    rating DECIMAL(3, 2) DEFAULT 0.00,
    total_entregas INT DEFAULT 0,
    activo BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    INDEXES (usuario_id, disponible, verificado)
);

-- -------- TABLA: CATEGORIAS --------
CREATE TABLE IF NOT EXISTS categorias (
    id VARCHAR(36) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE,
    descripcion TEXT,
    icono VARCHAR(500),
    orden INT DEFAULT 0,
    activa BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEXES (nombre, activa)
);

-- -------- TABLA: PRODUCTOS --------
CREATE TABLE IF NOT EXISTS productos (
    id VARCHAR(36) PRIMARY KEY,
    comerciante_id VARCHAR(36) NOT NULL,
    categoria_id VARCHAR(36) NOT NULL,
    nombre VARCHAR(255) NOT NULL,
    descripcion TEXT,
    precio DECIMAL(10, 2) NOT NULL,
    stock INT DEFAULT 0,
    foto_principal VARCHAR(500),
    fotos JSON,
    rating DECIMAL(3, 2) DEFAULT 0.00,
    numero_resenas INT DEFAULT 0,
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (comerciante_id) REFERENCES comerciantes(id) ON DELETE CASCADE,
    FOREIGN KEY (categoria_id) REFERENCES categorias(id) ON DELETE RESTRICT,
    INDEXES (comerciante_id, categoria_id, activo, precio)
);

-- -------- TABLA: PEDIDOS --------
CREATE TABLE IF NOT EXISTS pedidos (
    id VARCHAR(36) PRIMARY KEY,
    cliente_id VARCHAR(36) NOT NULL,
    comerciante_id VARCHAR(36) NOT NULL,
    repartidor_id VARCHAR(36) NULL,
    estado ENUM('pendiente', 'confirmado', 'preparando', 'listo', 'en_camino', 'entregado', 'cancelado') DEFAULT 'pendiente',
    subtotal DECIMAL(10, 2) NOT NULL,
    costo_envio DECIMAL(10, 2) DEFAULT 0.00,
    comisiones DECIMAL(10, 2) DEFAULT 0.00,
    total DECIMAL(10, 2) NOT NULL,
    notas TEXT,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_confirmacion TIMESTAMP NULL,
    fecha_entrega TIMESTAMP NULL,
    direccion_entrega VARCHAR(500),
    latitud_entrega DECIMAL(10, 8),
    longitud_entrega DECIMAL(11, 8),
    FOREIGN KEY (cliente_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    FOREIGN KEY (comerciante_id) REFERENCES comerciantes(id) ON DELETE CASCADE,
    FOREIGN KEY (repartidor_id) REFERENCES repartidores(id) ON DELETE SET NULL,
    INDEXES (cliente_id, comerciante_id, repartidor_id, estado, fecha_creacion)
);

-- -------- TABLA: DETALLES_PEDIDOS --------
CREATE TABLE IF NOT EXISTS detalles_pedidos (
    id VARCHAR(36) PRIMARY KEY,
    pedido_id VARCHAR(36) NOT NULL,
    producto_id VARCHAR(36) NOT NULL,
    producto_nombre VARCHAR(255) NOT NULL,
    precio_unitario DECIMAL(10, 2) NOT NULL,
    cantidad INT NOT NULL,
    subtotal DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE RESTRICT,
    INDEXES (pedido_id, producto_id)
);

-- -------- TABLA: PAGOS --------
CREATE TABLE IF NOT EXISTS pagos (
    id VARCHAR(36) PRIMARY KEY,
    pedido_id VARCHAR(36) UNIQUE NOT NULL,
    monto DECIMAL(10, 2) NOT NULL,
    tipo_pago ENUM('qr', 'tarjeta', 'efectivo', 'billetera_digital') DEFAULT 'efectivo',
    estado ENUM('pendiente', 'completado', 'fallido', 'reembolsado') DEFAULT 'pendiente',
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    referencia_pago VARCHAR(255),
    detalles TEXT,
    FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE CASCADE,
    INDEXES (pedido_id, estado, fecha)
);

-- -------- TABLA: CALIFICACIONES --------
CREATE TABLE IF NOT EXISTS calificaciones (
    id VARCHAR(36) PRIMARY KEY,
    pedido_id VARCHAR(36) NOT NULL,
    cliente_id VARCHAR(36) NOT NULL,
    producto_id VARCHAR(36) NOT NULL,
    repartidor_id VARCHAR(36),
    calificacion DECIMAL(2, 1) NOT NULL,
    comentario TEXT NOT NULL,
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE CASCADE,
    FOREIGN KEY (cliente_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
    FOREIGN KEY (repartidor_id) REFERENCES repartidores(id) ON DELETE SET NULL,
    INDEXES (pedido_id, cliente_id, producto_id, repartidor_id)
);

-- -------- TABLA: HISTORIAL_ESTADOS --------
CREATE TABLE IF NOT EXISTS historial_estados (
    id VARCHAR(36) PRIMARY KEY,
    pedido_id VARCHAR(36) NOT NULL,
    estado_anterior ENUM('pendiente', 'confirmado', 'preparando', 'listo', 'en_camino', 'entregado', 'cancelado'),
    estado_nuevo ENUM('pendiente', 'confirmado', 'preparando', 'listo', 'en_camino', 'entregado', 'cancelado') NOT NULL,
    usuario_id VARCHAR(36) NOT NULL,
    usuario_rol ENUM('cliente', 'comerciante', 'repartidor', 'admin') NOT NULL,
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    razon VARCHAR(255),
    detalles TEXT,
    FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE CASCADE,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    INDEXES (pedido_id, usuario_id, fecha)
);

-- -------- TABLA: UBICACIONES --------
CREATE TABLE IF NOT EXISTS ubicaciones (
    id VARCHAR(36) PRIMARY KEY,
    usuario_id VARCHAR(36) NOT NULL,
    latitud DECIMAL(10, 8) NOT NULL,
    longitud DECIMAL(11, 8) NOT NULL,
    direccion VARCHAR(500),
    referencia VARCHAR(255),
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    INDEXES (usuario_id, fecha_actualizacion)
);

-- ========================================
-- Datos de ejemplo (opcional)
-- ========================================

-- Insertar categorías
INSERT IGNORE INTO categorias (id, nombre, descripcion, orden) VALUES
('cat-001', 'Alimentos', 'Comidas y bebidas', 1),
('cat-002', 'Electrónica', 'Dispositivos electrónicos', 2),
('cat-003', 'Ropa', 'Prendas de vestir', 3),
('cat-004', 'Libros', 'Libros y material de lectura', 4),
('cat-005', 'Higiene', 'Productos de higiene personal', 5);

-- Usuario administrador de ejemplo (contraseña: admin123)
INSERT IGNORE INTO usuarios (id, email, contraseña, nombre, telefono, rol, estado) VALUES
('admin-001', 'admin@mdrmarket.com', '$2y$10$NksKlXpUzLH3FhbIYWrPjO8Y.OZ6wHEHO2dH5E0h5dR0F6fZ1Y0W.', 'Admin', '0000000000', 'admin', 'activo');

-- ========================================
-- Verificar creación
-- ========================================
SELECT 'BD creada exitosamente' AS status;
