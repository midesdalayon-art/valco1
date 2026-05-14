# Valco

Valco is a multi-application cafe platform workspace centered around `ValcoCafe`. This repository currently contains:

- a root Flutter app for a branded customer-facing web/mobile experience
- a full-stack `Valco_cafe/` platform
- a Laravel 12 backend API
- a React + Vite web frontend for customers, staff, and admin users
- an Expo / React Native mobile app for customer and rider flows

The original root README was still the default Flutter starter text. This file now serves as a project overview, while the full handoff-style documentation lives in [PROJECT_DETAILS.md](./PROJECT_DETAILS.md).

## Workspace Structure

```text
valco/
|-- lib/                     # Root Flutter app
|-- assets/                  # Flutter assets
|-- web/                     # Flutter web assets
|-- test/                    # Flutter widget tests
|-- Valco_cafe/
|   |-- backend/             # Laravel API
|   |-- frontend/            # React + Vite web app
|   |-- mobile/              # Expo React Native app
|   |-- mobile-customer/     # Additional mobile variant scaffold
|   |-- mobile-rider/        # Additional mobile variant scaffold
|   `-- PROJECT_DETAILS.md   # Older subproject details file
`-- README.md
```

## Main Apps

### 1. Root Flutter App

- Entry point: `lib/main.dart`
- Purpose: branded ValcoCafe landing page, menu preview, gallery, login, registration, and account screen
- Backend integration: calls the Laravel API at `http://127.0.0.1:8000/api` on web and the PC's LAN API address on Android
- Override the API host with `VALCO_API_BASE_URL`; set `VALCO_USE_USB_REVERSE=true` only when using `adb reverse`

Run it with:

```bash
flutter pub get
flutter run
```

### 2. Laravel Backend

Located in `Valco_cafe/backend`.

- Laravel 12
- Sanctum authentication
- Role-based access control
- Order, menu, gallery, reporting, and delivery endpoints

Run it with:

```bash
cd Valco_cafe/backend
composer install
copy .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

### 3. React Web Frontend

Located in `Valco_cafe/frontend`.

- React 19
- Vite 7
- React Router 7
- Zustand state management
- Customer, staff, and admin pages

Run it with:

```bash
cd Valco_cafe/frontend
npm install
npm run dev
```

### 4. Expo Mobile App

Located in `Valco_cafe/mobile`.

- Expo 51
- React Native 0.74
- Customer and rider-oriented flows

Run it with:

```bash
cd Valco_cafe/mobile
npm install
npm run start
```

## Documentation

- Full workspace documentation: [PROJECT_DETAILS.md](./PROJECT_DETAILS.md)
- Older nested project write-up: [Valco_cafe/PROJECT_DETAILS.md](./Valco_cafe/PROJECT_DETAILS.md)

## Current Notes

- The root Flutter app is actively wired to the Laravel API and is more than a starter template.
- The nested `Valco_cafe` folder contains the broader production-style platform.
- Some nested READMEs are still framework defaults, so `PROJECT_DETAILS.md` is the most complete reference.
