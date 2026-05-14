# System Documentation

## Scope

This document describes the implemented Valco Cafe system in this repository:

- a Flutter client at the repository root
- a Laravel 12 API in `Valco_cafe/backend`

The codebase acts as a cafe ordering and operations platform. It supports public browsing, customer ordering, cashier payment handling, barista preparation, delivery rider tracking, and admin management.

## 1. System Overview

**System Name:** Valco Cafe

Valco Cafe is a cafe ordering and operations system built to manage the full path from browsing menu items to completing an order. It combines a Flutter user interface with a Laravel API that stores data, applies role permissions, and coordinates order processing.

### Main Purpose

The system helps a cafe:

- show menu items, gallery content, and brand information
- let customers register, log in, and place orders
- let staff verify payments, prepare items, and manage delivery
- let admins manage menu content, users, settings, and reports

### Problem It Solves

Without this system, cafe operations would be handled manually across separate tools or paper records. This creates problems such as:

- slower ordering and payment handling
- inconsistent menu and stock visibility
- difficult order tracking
- no central reporting for sales and activity
- weak coordination between cashier, barista, rider, and admin workflows

### Target Users

- Public visitors and guests
- Registered customers
- Cashiers
- Baristas
- Delivery riders
- Administrators

### Main Value

The system provides one shared workflow for the cafe. It reduces manual coordination, keeps order data in one place, and gives each role only the tools they need.

### Short Summary of How It Works

1. A user opens the Flutter app or accesses an API-driven flow.
2. Public content such as menu items, gallery items, and brand details is loaded from the Laravel API.
3. Customers register or log in using email/password, OTP verification, or Google sign-in.
4. Authenticated users can manage carts, profiles, and orders.
5. Staff members process orders through payment verification, preparation, and delivery.
6. Admins monitor reports, manage content, and control system settings.
7. The backend stores all records in the database and secures protected routes with token authentication and role checks.

## 2. Purpose of the System

Valco Cafe was created to support a cafe that needs both customer-facing ordering and back-office operations in the same platform.

### Problem or Need Addressed

- Customers need a simple way to browse products and order from their phone or kiosk.
- Staff need a reliable queue for incoming orders.
- Cashiers need a way to record and verify payments.
- Baristas need a preparation view that shows what to make next.
- Delivery riders need a clear list of orders assigned to them and live delivery updates.
- Admins need reporting, archive handling, and content management in one place.

### Goals

- Centralize cafe ordering and operations
- Reduce ordering mistakes and duplicated work
- Keep order status changes controlled and traceable
- Make public menu content easy to update
- Protect staff-only features with role-based access
- Provide business visibility through reports and dashboards

### Tasks the System Helps Users Complete

- Browse menu items, categories, and gallery content
- Create customer accounts and log in securely
- Add items to a cart and check out
- Capture guest or kiosk orders
- Verify payments and print receipt-related data
- Prepare orders in a queue-based workflow
- Assign and track deliveries
- Review sales and operational reports
- Manage menu items, users, and settings

### Why It Is Useful

The system is useful because it handles both the customer journey and the internal cafe workflow. That means one order can move from customer action to payment, preparation, rider handoff, and completion without leaving the platform.

### Why It Matters for Intended Users

- Customers get faster, clearer ordering.
- Staff get fewer manual handoffs and less confusion.
- Riders get organized delivery tasks and status tracking.
- Admins get better oversight and a safer archive history.

## 3. User Roles and Responsibilities

### User Role: Guest / Public Visitor

**Description:**  
Someone who has not logged in. They can browse public content and may place guest or kiosk-style orders where that flow is enabled.

**Main Responsibilities:**  
- View the homepage, menu preview, gallery, and brand story
- Start registration or login
- Place a public or kiosk order when the flow allows it

**Allowed Actions:**  
- Read menu items, categories, gallery items, and public settings
- Submit registration request data
- Request and verify a registration OTP
- Submit a public order request with guest details

**Restrictions:**  
- Cannot access protected account, cart, staff, or admin routes
- Cannot view private customer data
- Cannot modify staff-managed records

### User Role: Customer

**Description:**  
A registered user who orders food or drinks for personal use.

**Main Responsibilities:**  
- Browse products and manage personal orders
- Maintain profile and contact information
- Keep track of active and past orders

**Allowed Actions:**  
- Log in and log out
- Update profile details and password
- Manage the cart
- Place checkout orders
- View order history and order details
- Manage addresses, favorites, rewards, reviews, notifications, and preferences
- Confirm delivered orders or report delivery issues

**Restrictions:**  
- Cannot access admin-only management screens
- Cannot change other users’ data
- Cannot update staff queue or delivery assignments

### User Role: Cashier

**Description:**  
Front-desk staff member responsible for point-of-sale order entry and payment verification.

**Main Responsibilities:**  
- Create and process in-store orders
- Verify payment before production continues
- Manage order locks to avoid conflicting edits
- Review receipts and shift-related information

**Allowed Actions:**  
- Access cashier dashboard, orders, payments, receipts, and shift views
- Create cashier orders
- Verify payment as cash, card, or e-wallet
- Lock and unlock orders
- Update some order statuses within allowed transitions

**Restrictions:**  
- Cannot access admin configuration pages unless also an admin
- Cannot override delivery-only transitions
- Cannot bypass cashier lock rules

### User Role: Barista

**Description:**  
Kitchen or beverage preparation staff who handles the production queue.

**Main Responsibilities:**  
- Prepare items in the correct order
- Update item and order readiness
- Monitor the barista queue

**Allowed Actions:**  
- View the barista dashboard and queue
- Open order details
- Mark items ready
- Move orders through preparation-related statuses within allowed transitions
- View notification sound settings used by the workspace

**Restrictions:**  
- Cannot manage menu, users, or system settings
- Cannot change delivery assignment logic
- Cannot finalize admin-only workflows

### User Role: Delivery Rider

**Description:**  
A rider responsible for picking up and delivering delivery orders.

**Main Responsibilities:**  
- Accept assigned delivery orders
- Pick up, transport, and complete deliveries
- Send live tracking and delivery notes
- Update availability when on or off duty

**Allowed Actions:**  
- View delivery dashboard
- View available, assigned, and history order lists
- Update availability status
- Accept or decline delivery orders
- Mark orders as picked up, on the way, or delivered
- Add delivery notes and tracking records

**Restrictions:**  
- Cannot access admin management pages
- Cannot modify customer profile data
- Cannot update orders that are not assigned or ready for rider actions

### User Role: Administrator

**Description:**  
Superuser with access to the full management workspace.

**Main Responsibilities:**  
- Manage cafe configuration and workspace content
- Manage users, categories, menu items, and archives
- Oversee reports, kiosks, and order corrections
- Keep the platform organized and audit-friendly

**Allowed Actions:**  
- Access admin dashboard, archive, categories, menu, kiosk orders, orders, reports, settings, and staff management
- Create, update, archive, and restore menu items and users
- Update categories and system settings
- Upload workspace media such as story images and notification sounds
- Review reports and operational summaries
- Adjust order statuses, cancel orders, reverse payments, and void transactions where the controller permits it

**Restrictions:**  
- Still follows validation rules and transaction safety
- Still must work within allowed order transitions
- Cannot bypass database consistency checks or role middleware

## 4. Main Features and Functionalities

### Feature: Public Landing Page and Brand Content

**Purpose:**  
Showcase the cafe brand, highlight featured items, and explain the ordering flow.

**Users Involved:**  
Guest visitors, customers, and staff who want a quick public overview.

**How It Works:**  
1. The Flutter home screen loads preview menu items, gallery content, and our-story content from the API.
2. The page presents hero content, featured items, a brand story section, and an ordering explanation.
3. Users can move to sign in, sign up, order, or view the cart.

**Input Data:**  
- Menu preview items
- Gallery items
- Our-story content
- Public cafe settings

**Output / Result:**  
A branded homepage that helps users understand the cafe and start ordering.

### Feature: Authentication and Registration

**Purpose:**  
Create secure user sessions and control access to protected features.

**Users Involved:**  
Guests, customers, and staff.

**How It Works:**  
1. Users log in using email and password or Google sign-in.
2. New users request an OTP during registration.
3. The backend verifies the OTP and creates the account.
4. The API returns a Sanctum bearer token and user profile data.
5. The Flutter app stores the token locally and restores the session on startup.

**Input Data:**  
- Name, email, phone, and password
- OTP code
- Google ID token

**Output / Result:**  
A logged-in session with role-aware navigation and protected access.

### Feature: Menu, Category, and Gallery Browsing

**Purpose:**  
Let users view products and cafe content before ordering.

**Users Involved:**  
Guests, customers, and public visitors.

**How It Works:**  
1. The API returns active categories, publicly visible menu items, and visible gallery records.
2. The Flutter home screen and menu views render the data.
3. Unavailable or archived items are filtered out.

**Input Data:**  
- Category records
- Menu item records
- Gallery records

**Output / Result:**  
A browsable product catalog with visual content and category grouping.

### Feature: Cart Management and Checkout

**Purpose:**  
Allow authenticated customers to build an order before submitting it.

**Users Involved:**  
Customers and authenticated users.

**How It Works:**  
1. The user adds items from the menu to the cart.
2. The cart is stored per user on the backend and hydrated when requested.
3. The user updates quantities or removes items.
4. The user submits checkout data with order type and, if needed, delivery address.
5. The backend recalculates totals and creates the order in a transaction.

**Input Data:**  
- Menu item IDs
- Quantities
- Order type
- Delivery address for delivery orders

**Output / Result:**  
A new order record with order items, totals, and initial status.

### Feature: Public Order Creation

**Purpose:**  
Support kiosk or guest-style ordering without a logged-in customer session.

**Users Involved:**  
Guests and kiosk users.

**How It Works:**  
1. The client submits order data directly to the public order endpoint.
2. The backend validates menu items, quantities, and payment payloads.
3. The system creates the order and records items and payment details if provided.
4. The order starts in the pending payment state or moves to paid when payment is confirmed.

**Input Data:**  
- Guest name and phone
- Ordered items and quantities
- Optional payment details
- Order channel and order type

**Output / Result:**  
An order record ready for staff processing.

### Feature: Cashier POS and Payment Verification

**Purpose:**  
Handle in-store ordering and payment confirmation.

**Users Involved:**  
Cashiers and admins.

**How It Works:**  
1. The cashier opens the POS screen and creates an order.
2. The cashier records the payment method and amount.
3. The backend confirms that cash received or payment amount matches the order total.
4. If payment is valid, the order moves to the paid state and payment data is stored.
5. The cashier can also lock or unlock orders to avoid concurrent edits.

**Input Data:**  
- Order items
- Payment method
- Payment amount
- Cash received or reference number when needed

**Output / Result:**  
A paid order ready for preparation, plus payment records and cashier logs.

### Feature: Barista Queue and Preparation Workflow

**Purpose:**  
Show staff what needs to be prepared and in what order.

**Users Involved:**  
Baristas, cashiers, and admins who are allowed to view the queue.

**How It Works:**  
1. The queue endpoint returns active orders in a production-friendly order.
2. The barista opens order details and item details.
3. Items are marked ready and orders move through the preparation statuses.
4. Status changes are validated so only legal transitions are allowed.

**Input Data:**  
- Active orders
- Order items
- Status updates

**Output / Result:**  
Orders move from paid to preparing, then to ready states, with audit logs recorded.

### Feature: Delivery Management and Rider Tracking

**Purpose:**  
Coordinate delivery order handoff and track progress to completion.

**Users Involved:**  
Delivery riders and admins.

**How It Works:**  
1. Delivery orders become available when they are ready for rider action.
2. A rider accepts the order and becomes assigned to it.
3. The rider updates the order as picked up, on the way, and delivered.
4. The rider can add notes and live tracking records.
5. The customer can confirm delivery or report an issue after delivery.

**Input Data:**  
- Delivery order ID
- Rider availability state
- Delivery notes
- Tracking location or status labels

**Output / Result:**  
A fully tracked delivery lifecycle with timestamps and proof-of-delivery data.

### Feature: Admin Dashboard, Reports, and Settings

**Purpose:**  
Give administrators visibility and control over the cafe workspace.

**Users Involved:**  
Administrators.

**How It Works:**  
1. The admin dashboard loads sales and operational summaries.
2. The reports endpoint aggregates total sales, order counts, status counts, and order source totals.
3. The settings screens let admins update cafe branding, contact details, business hours, delivery fee, story content, and notification sounds.

**Input Data:**  
- Order and payment data
- Workspace settings
- Story content
- Uploaded media files

**Output / Result:**  
A managed system configuration plus reporting data for decision-making.

### Feature: User, Category, Menu, and Archive Management

**Purpose:**  
Maintain the cafe catalog and staff roster safely over time.

**Users Involved:**  
Administrators.

**How It Works:**  
1. Admins create or update categories and menu items.
2. Menu items can be marked available or hidden.
3. Instead of hard deleting important data, the system archives records and allows restoration.
4. Admins create and manage staff users with role assignment and active status.

**Input Data:**  
- Category names and metadata
- Menu item details, prices, images, and availability flags
- User data, roles, and active status
- Archive reasons and restore actions

**Output / Result:**  
An up-to-date catalog and staff directory with safer lifecycle management.

## 5. System Workflow

The system follows a role-aware flow from public browsing to order completion.

### Overall Workflow

```text
User
  ->
Flutter App / Public Endpoint
  ->
Login, OTP Registration, or Google Sign-In
  ->
Sanctum Token Issued and Stored
  ->
Role-Based Navigation
  ->
Browse Menu / Add to Cart / Place Order
  ->
Laravel API Validates Request
  ->
Database Transaction Saves Order, Items, Payment, and Logs
  ->
Queue Updates for Cashier, Barista, and Rider
  ->
Order Status Advances Through Allowed Transitions
  ->
Customer Sees Final Order Result
```

### Typical Customer Workflow

```text
Open Home Page
  ->
Browse Menu and Story
  ->
Log In or Register
  ->
Add Items to Cart
  ->
Checkout
  ->
Order Created
  ->
Track Order / View History
  ->
Confirm Delivery or Report Issue
```

### Order Lifecycle Workflow

```text
Pending Payment
  ->
Paid
  ->
Preparing
  ->
Ready for Handoff / Ready for Rider
  ->
Out for Delivery
  ->
Delivered or Completed
```

### Text-Based Workflow Diagram

```text
User
  ->
Login / Authentication
  ->
Dashboard
  ->
Select Feature
  ->
Submit Data / Request
  ->
System Validates Data
  ->
System Processes Request
  ->
Database is Updated
  ->
User Receives Result
```

## 6. Security and Access Control

Security is handled in layers so that only the right users can reach the right data.

### Authentication

- The backend uses Laravel Sanctum bearer tokens for authenticated API access.
- The Flutter app stores the token locally and reuses it on app startup.
- If the token is missing or invalid, the app returns to an unauthenticated state.

### Registration Security

- Registration can require OTP verification by email.
- The OTP has an expiry window and is deleted after successful verification.
- New accounts are created with role assignment, usually `customer` for public registration.

### Login Protection

- Login attempts are tracked per email and IP address.
- Repeated failures trigger temporary blocking.
- The app shows the retry delay returned by the server.

### Role-Based Authorization

- Protected routes use a custom `role` middleware.
- Admin, cashier, barista, and delivery rider endpoints are separated by role.
- Unauthorized requests return a forbidden response.

### Validation and Data Integrity

- Request classes validate input before controllers process it.
- Order totals are recalculated on the server, not trusted from the client.
- Payment amounts are checked against calculated totals.
- Delivery actions are restricted to valid states and valid assignees.
- Database transactions and row locks are used for sensitive order updates.

### Safe Account and Content Handling

- Passwords are hashed by the framework.
- Sensitive fields such as passwords are hidden from API output.
- Menu archiving is preferred over hard deletion for recoverability.
- Staff logs are written when payment or order status changes occur.

## 7. Data Model and Data Flow

### Main Data Entities

- `roles` - defines access roles such as admin, cashier, barista, delivery rider, and customer
- `users` - stores account identity, role, contact details, and active status
- `categories` - groups menu items
- `menu_items` - stores product name, description, price, image, availability, and active state
- `gallery_items` - stores public brand images and captions
- `orders` - stores order identity, source, type, status, totals, and timestamps
- `order_items` - stores each item in an order with quantity and captured price
- `payments` - stores payment method, amount, status, reference, cash received, and change
- `deliveries` - stores delivery lifecycle data
- `delivery_trackings` - stores live rider tracking updates
- `staff_logs` - stores audit-style actions taken by staff
- `settings` - stores cafe branding and workspace configuration
- `archive_records` - stores archive snapshots for later restoration
- `login_attempts` - stores login throttling history
- `registration_otps` - stores registration verification data

### Important Relationships

- A role has many users
- A user belongs to one role
- A category has many menu items
- A menu item belongs to one category
- A user has many orders
- An order has many order items
- An order has many payments
- An order has many staff logs
- An order can have one delivery record and many delivery tracking records

### Data Flow Summary

1. Public content is read from the API.
2. User actions are validated by request classes or inline validation.
3. Controllers query menu, user, order, payment, and delivery models.
4. Transactions write the new state to the database.
5. Resources serialize responses back to the client.
6. The Flutter app updates the UI from the returned data.

## 8. Key Operational Rules

- Orders start in a pending payment state.
- Paid orders can move into preparation.
- Preparation can move into ready states only when the transition is allowed.
- Delivery orders must follow rider handoff rules.
- Cashier locks prevent two cashiers from modifying the same order at once.
- Archived records can be restored instead of permanently removed.
- Inactive accounts are blocked from login until reactivated.

## 9. Notes for Developers and Reviewers

- The current repository snapshot contains the Flutter root app and Laravel backend.
- Some older project notes mention additional apps, but this document reflects the code that is actually present here.
- The system is designed as a modular workspace, so new clients or screens can be added without changing the core API model.
- Most business logic lives in the Laravel backend; the Flutter app acts as the user interface and state holder.
