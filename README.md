# Retro Finder

Retro Finder is a Flutter marketplace prototype for discovering retro consoles
and accessories. It includes a FastAPI backend, PostgreSQL authentication and
event logs, and MongoDB collections for products, carts, favorites, price
alerts, and orders.

## Implemented Demo Flow

1. Register and sign in.
2. Browse a live product catalog with search, category filters, sorting, and
   verified-store filtering.
3. Open a product, save it to favorites, or add it to the cart.
4. Remove saved/cart items, check out the cart, and view the persisted order.
5. Create a target-price alert, disable it, or delete it.
6. Add a new product through the separate admin app with image upload and ML
   text analysis.
7. Switch the interface between Russian, English, and Kazakh in Settings.

The home screen explicitly reports whether it is using the live backend or
local demo catalog data, so a disconnected backend cannot be mistaken for a
successful API demonstration.

## Stack

- Mobile: Flutter / Dart, Material 3, generated Flutter localization.
- API: FastAPI.
- Relational storage: PostgreSQL for users and audit events.
- Document storage: MongoDB for catalog and user marketplace data.
- Admin app: standalone HTML form for product creation and image upload.
- Text analysis module: scikit-learn model with optional translation pipeline.

Image neural-network analysis is intentionally outside the current defense
scope.

## Backend Setup

Prerequisites: Python 3.11+, PostgreSQL, and MongoDB.

Create the PostgreSQL database once:

```sql
CREATE DATABASE retro_app;
```

The default local configuration is:

```text
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_DB=retro_app
POSTGRES_USER=postgres
POSTGRES_PASSWORD=123456
MONGO_URL=mongodb://localhost:27017
MONGO_DB=retro_app
```

Values can be overridden with environment variables. Start the API:

```powershell
cd backend
python -m pip install -r requirements.txt
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API seeds six products in MongoDB on first startup. Open interactive API
documentation at `http://localhost:8000/docs`; health status is available at
`http://localhost:8000/health`.

Uploaded admin images are saved in `backend/uploads` and served from
`/uploads`. For Android Emulator demos, uploaded product image URLs default to
`http://10.0.2.2:8000/uploads/...`, which is reachable from the mobile app.

## Mobile Setup

```powershell
cd mobile_app
flutter pub get
flutter gen-l10n
```

For an Android Emulator, the default API address already points at the host:

```powershell
flutter run
```

For Windows desktop or web, supply localhost explicitly:

```powershell
flutter run -d windows --dart-define=API_URL=http://localhost:8000
flutter run -d chrome --dart-define=API_URL=http://localhost:8000
```

For a physical Android device, use the development computer's LAN IP in
`API_URL`.

The default mobile language is Russian. English and Kazakh are available in
Settings.

## Admin App

The admin app is intentionally separate from the mobile app:

```powershell
start admin_app\index.html
```

Use it while the backend is running on `localhost:8000`. The form lets you:

1. Enter title, price, store, category, condition, tags, description and reviews.
2. Upload a product image.
3. Send the product to `/admin/products/analyze`.
4. Save the uploaded image, run ML text analysis, create the product in MongoDB,
   and make it appear in the main mobile catalog.

The image part is stored and included in the analysis request, but the current
defense scope still treats image analysis as a demo signal rather than a real
image neural network.

## Checks

Flutter static analysis and widget tests:

```powershell
cd mobile_app
flutter analyze
flutter test
```

Backend compilation and end-to-end smoke flow:

```powershell
cd backend
python -m py_compile main.py database.py mongo_database.py
python test_api_flow.py
```

`test_api_flow.py` starts the FastAPI app on local port `8011` and checks registration,
login, catalog retrieval, favorites, cart quantity, price alerts, checkout,
cart cleanup, and persisted order history. PostgreSQL and MongoDB must be
running.

## Defense Script

1. Show `/docs` and `/health` to establish that the API is live.
2. Sign up with a new user in the app.
3. Demonstrate filters on the live catalog badge.
4. Save a product and add two units to cart.
5. Create a price alert for that product.
6. Open the admin app, add a new product with an image, then refresh the mobile
   home screen and show it in the catalog.
7. Check out and open Orders to display the saved order and total.
8. Switch language to English or Kazakh in Settings.

## Honest Scope

Authentication is appropriate for a classroom prototype: passwords are
hashed, while mobile session identity is held locally during the running app.
Token-based authorization, production deployment, payment processing, and
image neural-network classification are future production work.
