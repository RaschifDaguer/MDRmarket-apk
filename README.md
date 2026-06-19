# MDRMarket

Marketplace digital desarrollado como proyecto universitario (5to semestre). Permite a comerciantes publicar productos, clientes realizar pedidos, y repartidores gestionar entregas en tiempo real.

## Arquitectura

```
MDRMarket/
├── backend/     # API REST - Laravel 13 + MySQL
├── frontend/    # App Multiplataforma - Flutter
└── README.md
```

## Stack Tecnologico

| Componente | Tecnologia |
|---|---|
| **Backend** | Laravel 13 (PHP 8.3) |
| **Frontend** | Flutter (Dart) |
| **Base de Datos** | MySQL 8.0 |
| **Autenticacion** | Laravel Sanctum |
| **Hosting** | Railway (Docker) |
| **Notificaciones** | Firebase Cloud Messaging |
| **Mapas** | Google Maps API |

## Funcionalidades

### Cliente
- Registro e inicio de sesion
- Catalogo de productos por categorias
- Carrito de compras
- Realizar pedidos con seguimiento GPS en tiempo real
- Calificar productos y repartidores
- Historial de pedidos

### Comerciante
- Panel de gestion de productos (CRUD)
- Gestion de pedidos entrantes
- Perfil de negocio editable
- Reportes y auditoria financiera
- Historial de actividades

### Repartidor
- Vista de pedidos asignados
- Actualizacion de estado de entrega
- Seguimiento GPS en tiempo real

## Requisitos Previos

### Backend
- PHP >= 8.3
- Composer
- MySQL 8.0

### Frontend
- Flutter SDK >= 3.11.5
- Android Studio / VS Code
- Emulador Android o dispositivo fisico

## Instalacion Local

### Backend

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate
php artisan db:seed
php artisan serve
```

### Frontend

```bash
cd frontend
flutter pub get
flutter run
```

## API en Produccion

La API esta desplegada en Railway:

```
https://mdrmarket-docker-production.up.railway.app/api
```

### Endpoints Principales

| Metodo | Endpoint | Descripcion |
|---|---|---|
| POST | `/api/login` | Iniciar sesion |
| POST | `/api/register` | Registrar usuario |
| GET | `/api/categorias` | Listar categorias |
| GET | `/api/catalogo` | Catalogo de productos |
| GET | `/api/productos` | CRUD de productos (auth) |
| POST | `/api/pedidos` | Crear pedido (auth) |
| GET | `/api/pedidos` | Listar pedidos (auth) |
| GET | `/api/comerciantes` | Listar comerciantes |
| POST | `/api/calificaciones` | Calificar producto (auth) |
| GET | `/api/transacciones` | Transacciones financieras |

## Equipo

Proyecto desarrollado para la materia de Ingenieria de Software - 5to Semestre.
