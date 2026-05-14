# Entity Relationship Diagram

Generated from the live PostgreSQL database `valco_cafe` using `information_schema` metadata.

## Mermaid ERD

```mermaid
erDiagram
    ARCHIVE_RECORDS {
        bigint id PK
        varchar record_type
        bigint record_id
        varchar title
        jsonb archived_data
        varchar final_status
        text reason
        bigint archived_by FK
        timestamp archived_at
        bigint restored_by FK
        timestamp restored_at
        boolean is_restored
        timestamp created_at
        timestamp updated_at
    }

    CACHE {
        varchar key PK
        text value
        int expiration
    }

    CACHE_LOCKS {
        varchar key PK
        varchar owner
        int expiration
    }

    CATEGORIES {
        bigint id PK
        varchar name
        varchar slug
        text description
        int sort_order
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_ADDRESSES {
        bigint id PK
        bigint user_id FK
        varchar label
        varchar contact_name
        varchar contact_phone
        text full_address
        text delivery_notes
        boolean is_default
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_FAVORITES {
        bigint id PK
        bigint user_id FK
        bigint menu_item_id FK
        text customization_notes
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_NOTIFICATIONS {
        bigint id PK
        bigint user_id FK
        varchar type
        varchar title
        text message
        boolean is_read
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_PREFERENCES {
        bigint id PK
        bigint user_id FK
        varchar preferred_contact_method
        boolean marketing_opt_in
        varchar preferred_fulfillment_type
        varchar preferred_payment_method
        varchar payment_label
        varchar language
        varchar theme
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_REVIEWS {
        bigint id PK
        bigint user_id FK
        bigint order_id FK
        smallint rating
        text comment
        timestamp created_at
        timestamp updated_at
    }

    CUSTOMER_REWARDS {
        bigint id PK
        bigint user_id FK
        varchar title
        varchar description
        int points_cost
        varchar status
        timestamp expires_at
        timestamp redeemed_at
        timestamp created_at
        timestamp updated_at
    }

    DELIVERIES {
        bigint id PK
        bigint order_id FK
        bigint rider_id FK
        varchar status
        timestamp assigned_at
        timestamp accepted_at
        timestamp picked_up_at
        timestamp on_the_way_at
        timestamp delivered_at
        timestamp cancelled_at
        timestamp estimated_delivery_time
        text delivery_notes
        text proof_of_delivery_note
        varchar proof_of_delivery_photo_url
        varchar proof_of_delivery_receiver_name
        timestamp created_at
        timestamp updated_at
        varchar delivered_receiver_name
        text delivery_proof_note
        varchar delivery_proof_photo_url
    }

    FAILED_JOBS {
        bigint id PK
        varchar uuid
        text connection
        text queue
        text payload
        text exception
        timestamp failed_at
    }

    JOB_BATCHES {
        varchar id PK
        varchar name
        int total_jobs
        int pending_jobs
        int failed_jobs
        text failed_job_ids
        text options
        int cancelled_at
        int created_at
        int finished_at
    }

    JOBS {
        bigint id PK
        varchar queue
        text payload
        smallint attempts
        int reserved_at
        int available_at
        int created_at
    }

    LOGIN_ATTEMPTS {
        bigint id PK
        varchar email
        varchar ip_address
        int failed_attempts
        timestamp blocked_until
        timestamp last_attempt_at
        timestamp created_at
        timestamp updated_at
    }

    LOYALTY_TRANSACTIONS {
        bigint id PK
        bigint user_id FK
        bigint order_id FK
        varchar type
        int points
        varchar description
        timestamp created_at
        timestamp updated_at
    }

    MENU_ITEMS {
        bigint id PK
        bigint category_id FK
        varchar name
        text description
        decimal price
        varchar image_path
        boolean is_available
        boolean is_active
        timestamp created_at
        timestamp updated_at
        timestamp archived_at
    }

    MIGRATIONS {
        int id PK
        varchar migration
        int batch
    }

    ORDER_ITEMS {
        bigint id PK
        bigint order_id FK
        bigint menu_item_id FK
        varchar item_name
        int quantity
        decimal unit_price
        decimal line_total
        text notes
        timestamp created_at
        timestamp updated_at
        varchar preparation_status
        timestamp preparation_started_at
        timestamp preparation_completed_at
        text preparation_notes
        boolean is_priority
    }

    ORDER_STATUS_LOGS {
        bigint id PK
        bigint order_id FK
        varchar from_status
        varchar to_status
        varchar old_status
        varchar new_status
        bigint changed_by FK
        varchar role
        text remarks
        timestamp created_at
        timestamp changed_at
    }

    ORDERS {
        bigint id PK
        varchar order_number
        int queue_number
        bigint user_id FK
        bigint rider_id FK
        bigint handled_by_user_id FK
        bigint cashier_id FK
        bigint barista_id FK
        bigint delivery_rider_id FK
        varchar source
        varchar order_type
        varchar guest_name
        varchar guest_phone
        varchar pickup_name
        text delivery_address
        text notes
        varchar status
        varchar payment_status
        decimal subtotal
        decimal delivery_fee
        decimal total
        timestamp ordered_at
        timestamp completed_at
        timestamp cancelled_at
        timestamp created_at
        timestamp updated_at
        varchar delivery_status
        timestamp assigned_at
        timestamp rider_accepted_at
        timestamp picked_up_at
        timestamp on_the_way_at
        timestamp delivered_at
        timestamp estimated_delivery_time
        text delivery_notes
        text special_delivery_notes
        text proof_of_delivery_note
        varchar proof_of_delivery_photo_url
        varchar proof_of_delivery_recipient
        timestamp customer_confirmed_delivery_at
        timestamp customer_reported_delivery_issue_at
        text delivery_issue_note
        varchar preparation_status
        timestamp preparation_started_at
        timestamp preparation_completed_at
        timestamp prepared_at
        varchar customer_name
        varchar customer_phone
        text customer_notes
        bigint locked_by FK
        timestamp locked_at
        varchar delivered_receiver_name
        text delivery_proof_note
        varchar delivery_proof_photo_url
    }

    PASSWORD_RESET_TOKENS {
        varchar email PK
        varchar token
        timestamp created_at
    }

    PAYMENTS {
        bigint id PK
        bigint order_id FK
        varchar method
        decimal amount
        varchar status
        varchar reference_number
        timestamp paid_at
        timestamp created_at
        timestamp updated_at
        decimal cash_received
        decimal change_amount
        varchar checkout_session_id
        text checkout_url
        varchar wallet_provider
    }

    PERSONAL_ACCESS_TOKENS {
        bigint id PK
        varchar tokenable_type
        bigint tokenable_id
        text name
        varchar token
        text abilities
        timestamp last_used_at
        timestamp expires_at
        timestamp created_at
        timestamp updated_at
    }

    REGISTRATION_OTPS {
        bigint id PK
        varchar email
        varchar code_hash
        timestamp expires_at
        timestamp last_sent_at
        smallint attempts
        timestamp created_at
        timestamp updated_at
    }

    ROLES {
        bigint id PK
        varchar name
        varchar slug
        timestamp created_at
        timestamp updated_at
    }

    SESSIONS {
        varchar id PK
        bigint user_id
        varchar ip_address
        text user_agent
        text payload
        int last_activity
    }

    SETTINGS {
        bigint id PK
        varchar cafe_name
        varchar logo_url
        varchar contact_phone
        varchar contact_email
        text address
        json business_hours
        decimal delivery_fee
        bigint updated_by FK
        timestamp created_at
        timestamp updated_at
        varchar notification_sound_source
        varchar notification_sound_preset
        varchar notification_sound_url
        varchar notification_sound_path
        varchar our_story_title
        varchar our_story_label
        text our_story_description_1
        text our_story_description_2
        varchar our_story_image_path
        varchar our_story_image_alt_text
    }

    STAFF_LOGS {
        bigint id PK
        bigint user_id FK
        bigint order_id FK
        varchar action
        json meta
        timestamp created_at
        timestamp updated_at
    }

    USERS {
        bigint id PK
        varchar name
        varchar email
        timestamp email_verified_at
        varchar password
        varchar remember_token
        timestamp created_at
        timestamp updated_at
        bigint role_id FK
        varchar phone
        boolean is_active
        varchar profile_photo_url
        varchar address_line
        varchar address_city
        json schedule
        boolean is_online_for_delivery
    }

    CATEGORIES ||--|{ MENU_ITEMS : category_id
    MENU_ITEMS ||--|{ CUSTOMER_FAVORITES : menu_item_id
    MENU_ITEMS ||--o{ ORDER_ITEMS : menu_item_id
    ORDERS ||--|{ CUSTOMER_REVIEWS : order_id
    ORDERS ||--|| DELIVERIES : order_id
    ORDERS ||--o{ LOYALTY_TRANSACTIONS : order_id
    ORDERS ||--|{ ORDER_ITEMS : order_id
    ORDERS ||--|{ ORDER_STATUS_LOGS : order_id
    ORDERS ||--|{ PAYMENTS : order_id
    ORDERS ||--o{ STAFF_LOGS : order_id
    ROLES ||--o{ USERS : role_id
    USERS ||--o{ ARCHIVE_RECORDS : archived_by
    USERS ||--o{ ARCHIVE_RECORDS : restored_by
    USERS ||--|{ CUSTOMER_ADDRESSES : user_id
    USERS ||--|{ CUSTOMER_FAVORITES : user_id
    USERS ||--|{ CUSTOMER_NOTIFICATIONS : user_id
    USERS ||--|| CUSTOMER_PREFERENCES : user_id
    USERS ||--|{ CUSTOMER_REVIEWS : user_id
    USERS ||--|{ CUSTOMER_REWARDS : user_id
    USERS ||--o{ DELIVERIES : rider_id
    USERS ||--|{ LOYALTY_TRANSACTIONS : user_id
    USERS ||--o{ ORDER_STATUS_LOGS : changed_by
    USERS ||--o{ ORDERS : handled_by_user_id
    USERS ||--o{ ORDERS : cashier_id
    USERS ||--o{ ORDERS : barista_id
    USERS ||--o{ ORDERS : delivery_rider_id
    USERS ||--o{ ORDERS : locked_by
    USERS ||--o{ ORDERS : rider_id
    USERS ||--o{ ORDERS : user_id
    USERS ||--o{ SETTINGS : updated_by
    USERS ||--|{ STAFF_LOGS : user_id
```

## Relationship Summary

| Type | Parent | Child | Foreign Key | Delete Rule |
|---|---|---|---|---|
| One-to-many | `categories.id` | `menu_items.category_id` | `menu_items_category_id_foreign` | `CASCADE` |
| One-to-many | `menu_items.id` | `customer_favorites.menu_item_id` | `customer_favorites_menu_item_id_foreign` | `CASCADE` |
| One-to-many | `menu_items.id` | `order_items.menu_item_id` | `order_items_menu_item_id_foreign` | `SET NULL` |
| One-to-many | `orders.id` | `customer_reviews.order_id` | `customer_reviews_order_id_foreign` | `CASCADE` |
| One-to-one | `orders.id` | `deliveries.order_id` | `deliveries_order_id_foreign` | `CASCADE` |
| One-to-many | `orders.id` | `loyalty_transactions.order_id` | `loyalty_transactions_order_id_foreign` | `SET NULL` |
| One-to-many | `orders.id` | `order_items.order_id` | `order_items_order_id_foreign` | `CASCADE` |
| One-to-many | `orders.id` | `order_status_logs.order_id` | `order_status_logs_order_id_foreign` | `CASCADE` |
| One-to-many | `orders.id` | `payments.order_id` | `payments_order_id_foreign` | `CASCADE` |
| One-to-many | `orders.id` | `staff_logs.order_id` | `staff_logs_order_id_foreign` | `SET NULL` |
| One-to-many | `roles.id` | `users.role_id` | `users_role_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `archive_records.archived_by` | `archive_records_archived_by_foreign` | `SET NULL` |
| One-to-many | `users.id` | `archive_records.restored_by` | `archive_records_restored_by_foreign` | `SET NULL` |
| One-to-many | `users.id` | `customer_addresses.user_id` | `customer_addresses_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `customer_favorites.user_id` | `customer_favorites_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `customer_notifications.user_id` | `customer_notifications_user_id_foreign` | `CASCADE` |
| One-to-one | `users.id` | `customer_preferences.user_id` | `customer_preferences_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `customer_reviews.user_id` | `customer_reviews_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `customer_rewards.user_id` | `customer_rewards_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `deliveries.rider_id` | `deliveries_rider_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `loyalty_transactions.user_id` | `loyalty_transactions_user_id_foreign` | `CASCADE` |
| One-to-many | `users.id` | `order_status_logs.changed_by` | `order_status_logs_changed_by_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.handled_by_user_id` | `orders_handled_by_user_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.cashier_id` | `orders_cashier_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.barista_id` | `orders_barista_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.delivery_rider_id` | `orders_delivery_rider_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.locked_by` | `orders_locked_by_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.rider_id` | `orders_rider_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `orders.user_id` | `orders_user_id_foreign` | `SET NULL` |
| One-to-many | `users.id` | `settings.updated_by` | `settings_updated_by_foreign` | `SET NULL` |
| One-to-many | `users.id` | `staff_logs.user_id` | `staff_logs_user_id_foreign` | `CASCADE` |

## Many-To-Many Relationships

| Junction Table | Related Tables | Foreign Key Columns |
|---|---|---|
| `customer_favorites` | `menu_items, users` | `menu_item_id, user_id` |
| `customer_reviews` | `orders, users` | `order_id, user_id` |
| `order_items` | `menu_items, orders` | `menu_item_id, order_id` |

## Notes

- Primary keys and foreign keys are detected directly from PostgreSQL constraints.
- One-to-one relationships are identified when the child foreign key column is unique or primary key constrained.
- One-to-many relationships are identified when the child foreign key column is not unique.
- Many-to-many relationships are inferred from junction tables with foreign keys to two or more parent tables and either composite uniqueness or an associative order-item pattern.
