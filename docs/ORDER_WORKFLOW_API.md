# Coffee Shop Order Workflow API

This extends the existing Valco Cafe order system without removing legacy order, admin, delivery, cashier, or barista endpoints.

## Roles

- `customer`: creates orders and views live status/history.
- `cashier`: reviews orders, confirms payment, verifies ready orders, and marks pickup orders ready for pickup.
- `barista`: views paid orders, starts preparation, and marks orders ready.
- `delivery_rider`: future-ready delivery assignment, pickup, tracking, and proof-of-delivery flow.
- `admin`: operational override access through existing admin endpoints.

## Status Model

Public workflow statuses:

```text
PENDING -> WAITING_PAYMENT -> PAID -> IN_PREPARATION -> READY -> READY_FOR_PICKUP -> COMPLETED
```

`CANCELLED` is a terminal exception status.

Internal compatibility statuses are preserved:

| Public status | Internal status |
|---|---|
| `WAITING_PAYMENT` | `pending_payment` |
| `PAID` | `paid` |
| `IN_PREPARATION` | `preparing` |
| `READY` | `ready` |
| `READY_FOR_PICKUP` | `ready_for_handoff` |
| `COMPLETED` | `completed` |
| `CANCELLED` | `cancelled` |

Delivery orders can additionally move through `ready_for_rider`, `out_for_delivery`, and delivery tracking statuses while keeping the pickup workflow intact.

## Endpoints

### Customer

- `POST /api/orders`: create guest/customer order.
- `POST /api/checkout`: checkout authenticated cart.
- `GET /api/orders`: authenticated customer order history.
- `GET /api/orders/{order}`: live order status, timeline, payments, and audit logs for the owning customer.
- `GET /api/customer/active-orders`: active customer queue.

### Cashier

- `GET /api/cashier/dashboard`: dashboard counters.
- `GET /api/cashier/orders?status_group=awaiting_payment|paid_preparing|ready|ready_for_rider|completed`: cashier queue.
- `GET /api/cashier/orders/{order}`: order detail with timeline/history.
- `POST /api/cashier/orders`: create walk-in POS order.
- `PATCH /api/orders/{order}/verify-payment`: mark cash or e-wallet payment as paid.
- `PATCH /api/orders/{order}/status` with `ready_for_pickup`: move a barista-ready pickup/dine-in order to customer pickup.

### Barista

- `GET /api/barista/dashboard`: queue counters.
- `GET /api/barista/queue?status=pending|in_progress|ready|completed`: barista queue.
- `GET /api/barista/orders/{id}`: preparation detail.
- `PATCH /api/barista/orders/{id}/status` with `preparing` or `ready`: start or finish preparation.

### Delivery Rider

- `GET /api/delivery/dashboard`
- `GET /api/delivery/orders`
- `PATCH /api/delivery/orders/{order}/accept`
- `PATCH /api/delivery/orders/{order}/picked-up`
- `PATCH /api/delivery/orders/{order}/on-the-way`
- `PATCH /api/delivery/orders/{order}/delivered`

## Response Fields

Order responses include:

- `status`: existing internal status for backward compatibility.
- `workflow_status`: public workflow status.
- `workflow_status_label`: display label.
- `payment_status`, `payment_method`, `payment_amount`, `payment_change_amount`.
- `status_timeline`: customer-facing timeline.
- `status_logs`: audit trail with `changed_by`, `role`, old/new internal statuses, and old/new workflow statuses.
- `available_actions`: actions available from the current status.

## Audit Logging

Every workflow mutation writes `order_status_logs` with:

- `order_id`
- `changed_by`
- `role`
- `from_status` / `to_status`
- `old_status` / `new_status`
- `changed_at`
- `remarks`

Staff actions also continue to write `staff_logs`.

## Status Flow Diagram

```mermaid
flowchart LR
    A[Customer creates order] --> B[WAITING_PAYMENT]
    B -->|Cashier verifies cash/e-wallet| C[PAID]
    C -->|Appears in barista queue| D[IN_PREPARATION]
    D -->|Barista marks ready| E[READY]
    E -->|Returns to cashier queue| F[READY_FOR_PICKUP]
    F -->|Customer picks up| G[COMPLETED]
    B -. admin override .-> X[CANCELLED]
    C -. admin override .-> X
    D -. admin override .-> X
    E -. admin override .-> X
```
