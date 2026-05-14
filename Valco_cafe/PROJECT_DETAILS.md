# ValcoCafe Project Details

## Overview

ValcoCafe is a full-stack cafe ordering and operations system split into:

- `frontend/`: a React + Vite single-page app for customers, kiosk ordering, cashier POS, barista queue handling, and admin screens
- `backend/`: a Laravel 12 API with Sanctum authentication, role-based access control, order processing, reporting, and inventory-aware reporting

The project models a cafe workflow from public browsing and account signup through order creation, payment capture, preparation, completion, and admin reporting.

## Core Capabilities

### Customer-facing

- Public landing page with branded hero section and promotional content
- Account registration and sign-in
- Menu browsing by available items
- Cart-based ordering flow
- Order confirmation page for the most recent order in client state
- Guest kiosk ordering without requiring login

### Staff-facing

- Cashier POS screen for in-store order entry
- Payment capture during POS checkout
- Barista queue showing paid, preparing, and ready orders
- Status advancement flow: `paid -> preparing -> ready -> completed`

### Admin-facing

- Dashboard with sales and order summaries
- Menu item creation and deletion
- Staff and user creation with role assignment
- Reports endpoint returning sales, order counts, user counts, low-stock items, and recent orders

## Technology Stack

### Frontend

- React 19
- React Router 7
- Zustand for auth and cart state
- Axios for API communication
- Vite 7 for development and builds

### Backend

- PHP 8.2
- Laravel 12
- Laravel Sanctum for token authentication
- Eloquent ORM
- SQLite by default in `backend/.env.example`

## Repository Structure

```text
valcocafe/
├─ frontend/
│  ├─ src/
│  │  ├─ api/
│  │  ├─ components/
│  │  ├─ pages/
│  │  └─ store/
│  └─ public/
└─ backend/
   ├─ app/
   │  ├─ Http/Controllers/
   │  ├─ Http/Middleware/
   │  ├─ Http/Requests/
   │  └─ Models/
   ├─ database/
   │  ├─ migrations/
   │  └─ seeders/
   └─ routes/
```

## Frontend Details

### Route Map

Public routes:

- `/` landing page
- `/login` authentication page
- `/menu` product listing
- `/cart` cart and order placement
- `/order-confirmation` latest order summary from client state
- `/kiosk` guest self-service ordering

Protected routes:

- `/admin/dashboard` admin-only dashboard
- `/admin/menu` admin-only menu management
- `/admin/staff` admin-only staff/user management
- `/admin/reports` admin-only reports
- `/staff/pos` cashier or admin POS
- `/staff/queue` barista, cashier, or admin queue view

### Frontend State

`authStore.js`

- Persists Sanctum bearer token in local storage under `valcocafe_token`
- Persists current user under `valcocafe_user`
- Supports initialize, register, login, logout, and role helpers

`cartStore.js`

- Tracks cart items in memory
- Supports add, remove, quantity changes, total calculation, and last placed order

### Frontend API Layer

The frontend expects `VITE_API_URL` to point at the Laravel API base URL.

Main API modules:

- `authApi.js`: register, login, logout, current-user fetch
- `menuApi.js`: menu and category fetch, admin menu CRUD calls
- `orderApi.js`: create order, fetch order, update status, fetch queue
- `adminApi.js`: reports and admin user management

### UI Pages

- `HomePage.jsx`: branded marketing page with menu highlights, gallery, video hero, and contextual staff/customer navigation
- `LoginPage.jsx`: combined sign-in/sign-up page with client-side password and terms checks
- `MenuPage.jsx`: loads available menu items from the API
- `CartPage.jsx`: converts cart items into an order payload
- `KioskPage.jsx`: guest order flow with name and phone capture
- `StaffPosPage.jsx`: cashier order entry with payment method support
- `StaffQueuePage.jsx`: polling queue view refreshing every 5 seconds
- `AdminDashboardPage.jsx` and `AdminReportsPage.jsx`: report consumers
- `AdminMenuPage.jsx`: create and delete menu items
- `AdminStaffPage.jsx`: create users and assign roles

## Backend Details

### Authentication and Authorization

- Sanctum personal access tokens are used for API authentication
- Public registration always assigns the `customer` role
- Role checks are enforced with custom middleware alias `role`
- Role slugs used by the system:
  - `admin`
  - `cashier`
  - `barista`
  - `customer`

### API Endpoints

Public endpoints:

- `GET /api/ping`
- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/menu`
- `GET /api/categories`
- `POST /api/orders`

Authenticated endpoints:

- `GET /api/user`
- `GET /api/auth/me`
- `POST /api/auth/logout`
- `GET /api/orders/{order}`
- `PATCH /api/orders/{order}/status`
- `GET /api/staff/queue`

Admin-only endpoints:

- `GET /api/admin/reports`
- `POST /api/admin/menu`
- `PUT /api/admin/menu/{menu}`
- `DELETE /api/admin/menu/{menu}`
- `GET /api/admin/users`
- `POST /api/admin/users`

### Main Controllers

- `AuthController`: register, login, logout, current user
- `CategoryController`: active categories only
- `MenuController`: available menu items with category relation
- `OrderController`: order creation, order lookup, status updates, staff logging
- `Admin\MenuController`: admin menu CRUD operations
- `Admin\UserController`: admin user list and creation
- `Admin\ReportController`: sales, inventory, order, and user reporting
- `Staff\QueueController`: active production queue

### Order Lifecycle

Order creation starts in `pending`.

If a payment payload is included and its status is `paid`, the order is immediately moved to `paid` and `paid_at` is set.

Allowed status transitions are:

1. `pending -> paid`
2. `paid -> preparing`
3. `preparing -> ready`
4. `ready -> completed`

When staff update an order status, a `staff_logs` record is created with the acting user and transition metadata.

## Data Model

### Main Tables

- `roles`: role names and slugs
- `users`: standard users plus `role_id` and `phone`
- `categories`: menu groupings with `is_active`
- `menu_items`: category-linked items with price and availability
- `inventory`: stock records and low-stock thresholds
- `orders`: user or guest orders, order channel, totals, and timestamps
- `order_items`: per-item quantities and captured prices
- `payments`: payment method, amount, status, reference, and paid timestamp
- `staff_logs`: audit-style activity records for staff actions
- `personal_access_tokens`: Sanctum tokens

### Key Relationships

- A role has many users
- A user belongs to one role
- A category has many menu items
- A menu item belongs to one category
- A user has many orders
- An order has many order items
- An order has many payments
- An order has many staff logs
- An order item belongs to one menu item

### Domain Enums

Order channels:

- `pos`
- `registered_customer`
- `guest_kiosk`

Order statuses:

- `pending`
- `paid`
- `preparing`
- `ready`
- `completed`

Payment methods:

- `cash`
- `card`
- `e_wallet`

Payment statuses:

- `pending`
- `paid`
- `failed`

## Validation Rules

### Registration

- Name required
- Unique email required
- Optional phone
- Password minimum 8 characters
- Password confirmation required

### Login

- Email required
- Password required

### Order Creation

- At least one item is required
- Each item must reference an existing `menu_items.id`
- Quantity must be at least 1
- Optional guest name and phone
- Optional payment block with validated method, amount, status, and reference

### Admin Menu Creation

- Existing category required
- Name required
- Non-negative numeric price required

### Admin User Creation

- Name, email, password, and role slug required
- Email must be unique

## Seed Data

The database seeder creates:

- Roles: `admin`, `cashier`, `barista`, `customer`
- Sample users for each role
- Initial categories: Coffee and Tea
- Initial menu items: Americano, Cappuccino, Matcha Latte
- Initial inventory records: Coffee Beans, Milk, Matcha Powder

Default seeded accounts:

- `admin@valcocafe.test`
- `cashier@valcocafe.test`
- `barista@valcocafe.test`
- `customer@valcocafe.test`

Default seeded password for those accounts:

- `password123`

## Local Development Setup

### Backend

From `backend/`:

```bash
composer install
copy .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

Notes:

- `backend/.env.example` defaults to SQLite
- Sanctum tokens are stored in the database
- CORS middleware is enabled in `bootstrap/app.php`

### Frontend

From `frontend/`:

```bash
npm install
```

Create `frontend/.env` with:

```env
VITE_API_URL=http://127.0.0.1:8000/api
```

Then run:

```bash
npm run dev
```

### Typical Local Ports

- Frontend Vite dev server: usually `http://127.0.0.1:5173`
- Backend Laravel API: usually `http://127.0.0.1:8000`

## Current Implementation Notes

- `frontend/src/main.jsx` is the real frontend entry point; `frontend/src/App.jsx` still contains the default Vite starter component and appears unused
- The backend includes only default example PHPUnit tests; project-specific automated tests have not been added yet
- Admin menu UI currently exposes create and delete actions in the page implementation, while the API also supports update
- Order confirmation is based on the last order held in frontend state, not on a persisted order history page

## Suggested Documentation Uses

This file is suitable as:

- a project handoff document
- a portfolio/project overview
- a starting point for a real `README.md`
- a reference for future contributors building new features or tests

