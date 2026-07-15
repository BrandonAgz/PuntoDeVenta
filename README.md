# Administración de Productos

Aplicación de inventario compuesta por una app móvil en **Flutter** y un backend en **FastAPI**, con autenticación mediante **Firebase Authentication** y almacenamiento de datos en **MongoDB**.

## Descripción

El sistema permite a un usuario autenticado gestionar un catálogo de productos: darlos de alta, editarlos, consultar el inventario, registrar ventas (descontando stock) y eliminarlos. También expone un resumen del inventario (tipos de producto, unidades totales, valor de compra y valor de venta).

## Arquitectura

```
product_inventory_app/        # App móvil (Flutter)
product_inventory_backend/    # API REST (FastAPI + MongoDB)
```

La app se autentica contra Firebase, obtiene un token JWT (`ID Token`) y lo envía como `Bearer token` en cada petición HTTP al backend. El backend valida ese token con el SDK de Firebase Admin antes de autorizar cualquier operación sobre productos.

## Backend (`product_inventory_backend`)

### Stack

- **FastAPI** — framework de la API REST
- **MongoDB** (vía `pymongo`) — persistencia de productos
- **Firebase Admin SDK** — verificación de tokens JWT
- **python-dotenv** — variables de entorno
- **uvicorn** — servidor ASGI

### Estructura

```
app/
  routers/
    auth_router.py       # GET /api/v1/auth/me
    products_router.py   # CRUD de productos, venta y resumen
  auth.py                # Verificación del token de Firebase
  config.py               # Carga de variables de entorno
  database.py             # Conexión a MongoDB e índices
  firebase_config.py      # Inicialización de Firebase Admin
  main.py                 # Punto de entrada de la app FastAPI
  schemas.py               # Modelos Pydantic (ProductInput, SellProductInput)
```

### Endpoints principales

| Método | Ruta                              | Descripción                                   |
|--------|------------------------------------|-----------------------------------------------|
| GET    | `/health`                          | Estado del servicio                            |
| GET    | `/api/v1/auth/me`                  | Datos del usuario autenticado                  |
| GET    | `/api/v1/products`                 | Lista todos los productos                      |
| GET    | `/api/v1/products/summary`         | Resumen del inventario                         |
| GET    | `/api/v1/products/{product_id}`    | Detalle de un producto                         |
| POST   | `/api/v1/products`                 | Crea un producto                               |
| PUT    | `/api/v1/products/{product_id}`    | Actualiza un producto                          |
| POST   | `/api/v1/products/{product_id}/sell` | Descuenta stock (registra una venta)         |
| DELETE | `/api/v1/products/{product_id}`    | Elimina un producto                            |

Todas las rutas de `/api/v1/*` (excepto `/health`) requieren el header:

```
Authorization: Bearer <ID_TOKEN_DE_FIREBASE>
```

El campo `sku` es único; si se intenta crear o actualizar un producto con un SKU repetido, la API responde `409 Conflict`.

### Variables de entorno

Crear un archivo `.env` en `product_inventory_backend/` con:

```
MONGODB_URI=mongodb+srv://usuario:password@cluster/...
MONGODB_DATABASE=inventory_db
FIREBASE_CREDENTIALS=serviceAccountKey.json
```

Se necesita además el archivo `serviceAccountKey.json` (credenciales de la cuenta de servicio de Firebase) en la raíz del proyecto backend.

### Instalación y ejecución

```bash
cd product_inventory_backend
python -m venv venv
source venv/bin/activate   # En Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

La documentación interactiva de la API queda disponible en `http://localhost:8000/docs`.

## App móvil (`product_inventory_app`)

### Stack

- **Flutter** (SDK `^3.12.2`)
- **firebase_core** / **firebase_auth** — autenticación
- **http** — consumo de la API REST

### Estructura

```
lib/
  models/
    product.dart          # Modelo Product
  screens/
    login_screen.dart          # Inicio de sesión con correo y contraseña
    products_screen.dart       # Listado de productos + resumen del inventario
    product_form_screen.dart   # Alta / edición de un producto
  services/
    api_service.dart      # Cliente HTTP hacia el backend
    auth_service.dart     # Login/logout con Firebase Auth
  firebase_options.dart   # Configuración generada por FlutterFire
  main.dart               # Punto de entrada y control de sesión (AuthGate)
```

### Funcionalidad

- **Inicio de sesión** con correo y contraseña contra Firebase Authentication, con manejo de errores traducidos al español (credenciales inválidas, cuenta deshabilitada, demasiados intentos, sin conexión, etc.).
- **AuthGate**: redirige automáticamente entre la pantalla de login y el listado de productos según el estado de sesión.
- **Listado de productos** con resumen del inventario (tipos de producto, unidades totales, valor de compra y de venta).
- **Alta y edición** de productos (SKU, nombre, descripción, precio de compra, precio de venta, stock).
- **Venta de producto**, descontando unidades del stock.
- **Eliminación** de productos.

### Configuración de conexión al backend

En `lib/services/api_service.dart` se define la URL base de la API:

```dart
static const String baseUrl = 'http://10.0.105.65:8000/api/v1';
```

Ajustar esta URL según el entorno:

- **Emulador de Android**: `http://10.0.2.2:8000/api/v1`
- **Dispositivo físico**: `http://IP_DE_TU_COMPUTADORA:8000/api/v1`

### Instalación y ejecución

```bash
cd product_inventory_app
flutter pub get
flutter run
```

Se requiere tener configurado el proyecto de Firebase (`google-services.json` para Android y `firebase_options.dart` generado con FlutterFire CLI).

## Modelo de producto

```json
{
  "id": "string",
  "sku": "string (único)",
  "name": "string",
  "description": "string",
  "purchasePrice": 0.0,
  "salePrice": 0.0,
  "stock": 0,
  "createdAt": "datetime",
  "updatedAt": "datetime",
  "createdByUid": "string",
  "updatedByUid": "string"
}
```

## Requisitos previos

- Flutter SDK instalado
- Python 3.10+
- Cuenta y proyecto en Firebase (con Authentication habilitado)
- Base de datos MongoDB (local o Atlas)
