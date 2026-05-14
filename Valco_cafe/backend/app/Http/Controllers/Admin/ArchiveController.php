<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\ArchiveRecord;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Schema;

class ArchiveController extends Controller
{
    private const TYPE_ORDER = 'order';
    private const TYPE_MENU_ITEM = 'menu_item';
    private const TYPE_STAFF = 'staff';
    private const TYPE_USER = 'user';
    private const STAFF_ROLE_SLUGS = ['admin', 'cashier', 'barista', 'delivery_rider'];
    private const USER_ROLE_SLUGS = ['admin', 'cashier', 'barista', 'delivery_rider', 'customer'];
    private const FINAL_ORDER_STATUSES = ['completed', 'cancelled', 'refunded'];

    public function index()
    {
        if (! $this->hasArchiveTable()) {
            return response()->json([
                'orders' => $this->buildFallbackOrders(),
                'menu_items' => $this->buildFallbackMenuItems(),
                'users' => $this->buildFallbackStaff(),
            ]);
        }

        $this->syncDerivedArchives();

        $orderArchives = ArchiveRecord::query()
            ->with('archivedBy:id,name')
            ->where('record_type', self::TYPE_ORDER)
            ->where('is_restored', false)
            ->orderByDesc('archived_at')
            ->get();
        $menuArchives = ArchiveRecord::query()
            ->with('archivedBy:id,name')
            ->where('record_type', self::TYPE_MENU_ITEM)
            ->where('is_restored', false)
            ->orderByDesc('archived_at')
            ->get();
        $staffArchives = ArchiveRecord::query()
            ->with('archivedBy:id,name')
            ->whereIn('record_type', [self::TYPE_STAFF, self::TYPE_USER])
            ->where('is_restored', false)
            ->orderByDesc('archived_at')
            ->get();

        return response()->json([
            'orders' => $orderArchives->map(fn (ArchiveRecord $record) => $this->mapOrderArchiveRecord($record))->values(),
            'menu_items' => $menuArchives->map(fn (ArchiveRecord $record) => $this->mapMenuArchiveRecord($record))->values(),
            'users' => $staffArchives->map(fn (ArchiveRecord $record) => $this->mapStaffArchiveRecord($record))->values(),
        ]);
    }

    public function restoreMenuItem(Request $request, MenuItem $menu)
    {
        if (! $this->hasArchiveTable()) {
            $menu->update([
                'is_active' => true,
                'is_available' => true,
                ...(MenuItem::usesArchivedAtColumn() ? ['archived_at' => null] : []),
            ]);

            return response()->json($menu->fresh()->load('category'));
        }

        $archive = ArchiveRecord::query()
            ->where('record_type', self::TYPE_MENU_ITEM)
            ->where('record_id', $menu->id)
            ->where('is_restored', false)
            ->first();

        $snapshot = $archive?->archived_data ?? [];
        $menu->update([
            'is_active' => true,
            'is_available' => (bool) ($snapshot['availability_before_archive'] ?? $menu->is_available),
            ...(MenuItem::usesArchivedAtColumn() ? ['archived_at' => null] : []),
        ]);

        $archive?->update([
            'is_restored' => true,
            'restored_by' => $request->user()?->id,
            'restored_at' => now(),
        ]);

        return response()->json($menu->fresh()->load('category'));
    }

    public function restoreStaff(Request $request, User $user)
    {
        abort_unless($user->role && in_array($user->role->slug, self::USER_ROLE_SLUGS, true), 404);

        if (! $this->hasArchiveTable()) {
            $user->update(['is_active' => true]);

            return response()->json($user->fresh()->load('role'));
        }

        $archive = ArchiveRecord::query()
            ->whereIn('record_type', [self::TYPE_STAFF, self::TYPE_USER])
            ->where('record_id', $user->id)
            ->where('is_restored', false)
            ->firstOrFail();

        $snapshot = $archive->archived_data ?? [];
        $statusBeforeArchive = $snapshot['status_before_archive'] ?? null;
        $restoreIsActive = match ($statusBeforeArchive) {
            'active' => true,
            'deactivated' => false,
            default => true,
        };

        $user->update(['is_active' => $restoreIsActive]);
        $archive->update([
            'is_restored' => true,
            'restored_by' => $request->user()?->id,
            'restored_at' => now(),
        ]);

        return response()->json($user->fresh()->load('role'));
    }

    private function hasArchiveTable(): bool
    {
        return Schema::hasTable('archive_records');
    }

    private function syncDerivedArchives(): void
    {
        if (! $this->hasArchiveTable()) {
            return;
        }

        $this->syncFinalOrderArchives();
        $this->syncInactiveMenuArchives();
    }

    private function syncFinalOrderArchives(): void
    {
        $cutoff = now()->subDays(30);
        $orders = Order::query()
            ->with([
                'user:id,name,email,phone',
                'items:id,order_id,menu_item_id,item_name,quantity,unit_price,line_total,notes',
                'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            ])
            ->whereIn('status', self::FINAL_ORDER_STATUSES)
            ->where(function ($query) use ($cutoff) {
                $query->where('completed_at', '<=', $cutoff)
                    ->orWhere('cancelled_at', '<=', $cutoff)
                    ->orWhere('ordered_at', '<=', $cutoff);
            })
            ->get();

        foreach ($orders as $order) {
            $archiveTimestamp = $order->completed_at ?? $order->cancelled_at ?? $order->ordered_at ?? now();
            $snapshot = [
                'order_number' => $order->order_number,
                'customer_name' => $order->pickup_name
                    ?: $order->guest_name
                    ?: $order->user?->name
                    ?: 'Walk-in customer',
                'order_type' => $order->order_type,
                'payment_status' => $order->payment_status,
                'total' => (float) $order->total,
                'date_ordered' => optional($order->ordered_at)->toIso8601String(),
                'items' => $order->items->map(fn ($item) => [
                    'name' => $item->item_name,
                    'quantity' => $item->quantity,
                    'price' => (float) $item->unit_price,
                ])->values()->all(),
            ];

            ArchiveRecord::query()->updateOrCreate(
                [
                    'record_type' => self::TYPE_ORDER,
                    'record_id' => $order->id,
                ],
                [
                    'title' => 'Order ' . $order->order_number,
                    'archived_data' => $snapshot,
                    'final_status' => $order->status,
                    'reason' => $order->status === 'cancelled'
                        ? 'Cancelled order older than 30 days retained for audit history.'
                        : 'Finalized order older than 30 days retained for reports and auditing.',
                    'archived_at' => $archiveTimestamp,
                    'is_restored' => false,
                    'restored_by' => null,
                    'restored_at' => null,
                ]
            );
        }
    }

    private function syncInactiveMenuArchives(): void
    {
        $items = MenuItem::query()
            ->with('category:id,name')
            ->when(
                MenuItem::usesArchivedAtColumn(),
                fn ($query) => $query->whereNotNull('archived_at'),
                fn ($query) => $query->where('is_active', false)
            )
            ->get();

        foreach ($items as $item) {
            ArchiveRecord::query()->updateOrCreate(
                [
                    'record_type' => self::TYPE_MENU_ITEM,
                    'record_id' => $item->id,
                ],
                [
                    'title' => $item->name,
                    'archived_data' => [
                        'item_name' => $item->name,
                        'category' => $item->category?->name ?? 'Uncategorized',
                        'price' => (float) $item->price,
                        'availability_before_archive' => (bool) $item->is_available,
                        'image_url' => $item->image_url,
                        'description' => $item->description,
                    ],
                    'reason' => 'Menu item was removed from the active menu and kept for safe restoration.',
                    'archived_at' => (
                        MenuItem::usesArchivedAtColumn()
                            ? ($item->archived_at ?? $item->updated_at ?? now())
                            : ($item->updated_at ?? now())
                    ),
                    'is_restored' => false,
                    'restored_by' => null,
                    'restored_at' => null,
                ]
            );
        }
    }

    private function syncInactiveStaffArchives(): void
    {
        $staffUsers = User::query()
            ->with('role:id,name,slug')
            ->where('is_active', false)
            ->whereHas('role', fn ($query) => $query->whereIn('slug', self::STAFF_ROLE_SLUGS))
            ->get();

        foreach ($staffUsers as $user) {
            ArchiveRecord::query()->updateOrCreate(
                [
                    'record_type' => self::TYPE_STAFF,
                    'record_id' => $user->id,
                ],
                [
                    'title' => $user->name,
                    'archived_data' => [
                        'staff_name' => $user->name,
                        'role' => $user->role?->name ?? 'Staff',
                        'email' => $user->email,
                        'phone' => $user->phone,
                        'last_active_date' => optional($user->updated_at)->toIso8601String(),
                    ],
                    'reason' => 'Staff account was deactivated and retained for audit history.',
                    'archived_at' => $user->updated_at ?? now(),
                    'is_restored' => false,
                    'restored_by' => null,
                    'restored_at' => null,
                ]
            );
        }
    }

    private function buildFallbackOrders()
    {
        $cutoff = now()->subDays(30);

        return Order::query()
            ->with(['user:id,name,email,phone'])
            ->whereIn('status', self::FINAL_ORDER_STATUSES)
            ->where(function ($query) use ($cutoff) {
                $query->where('completed_at', '<=', $cutoff)
                    ->orWhere('cancelled_at', '<=', $cutoff)
                    ->orWhere('ordered_at', '<=', $cutoff);
            })
            ->orderByDesc('ordered_at')
            ->get()
            ->map(function (Order $order) {
                return [
                    'id' => $order->id,
                    'order_number' => $order->order_number,
                    'customer_name' => $order->pickup_name
                        ?: $order->guest_name
                        ?: $order->user?->name
                        ?: 'Walk-in customer',
                    'order_type' => $order->order_type,
                    'total_amount' => $order->total,
                    'final_status' => $order->status,
                    'payment_status' => $order->payment_status,
                    'date_ordered' => optional($order->ordered_at)->toIso8601String(),
                    'date_archived' => optional($order->completed_at ?? $order->cancelled_at ?? $order->ordered_at)->toIso8601String(),
                    'archived_by' => 'System',
                    'reason_archived' => $order->status === 'cancelled'
                        ? 'Cancelled order older than 30 days retained for audit history.'
                        : 'Finalized order older than 30 days retained for reports and auditing.',
                ];
            })
            ->values();
    }

    private function buildFallbackMenuItems()
    {
        return MenuItem::query()
            ->with('category:id,name')
            ->when(
                MenuItem::usesArchivedAtColumn(),
                fn ($query) => $query->whereNotNull('archived_at'),
                fn ($query) => $query->where('is_active', false)
            )
            ->orderBy('name')
            ->get()
            ->map(function (MenuItem $item) {
                return [
                    'id' => $item->id,
                    'item_name' => $item->name,
                    'category' => $item->category?->name ?? 'Uncategorized',
                    'price' => $item->price,
                    'availability_before_archive' => (bool) $item->is_available,
                    'date_archived' => optional(
                        MenuItem::usesArchivedAtColumn()
                            ? ($item->archived_at ?? $item->updated_at)
                            : $item->updated_at
                    )->toIso8601String(),
                    'archived_by' => 'System',
                    'reason_archived' => 'Menu item was removed from the active menu and kept for safe restoration.',
                ];
            })
            ->values();
    }

    private function buildFallbackStaff()
    {
        return User::query()
            ->with('role:id,name,slug')
            ->where('is_active', false)
            ->whereHas('role', fn ($query) => $query->whereIn('slug', self::USER_ROLE_SLUGS))
            ->withMax('orders', 'ordered_at')
            ->orderBy('name')
            ->get()
            ->map(function (User $user) {
                return [
                    'id' => $user->id,
                    'user_name' => $user->name,
                    'role' => $user->role?->name ?? 'User',
                    'email' => $user->email,
                    'phone' => $user->phone,
                    'created_at' => optional($user->created_at)->toIso8601String(),
                    'last_active_date' => optional($user->updated_at)->toIso8601String(),
                    'last_order_date' => optional($user->orders_max_ordered_at)->toIso8601String(),
                    'status_before_archive' => $user->is_active ? 'active' : 'deactivated',
                    'date_archived' => optional($user->updated_at)->toIso8601String(),
                    'archived_by' => 'System',
                    'reason_archived' => 'User account was archived and retained for safe restoration.',
                ];
            })
            ->values();
    }

    private function mapOrderArchiveRecord(ArchiveRecord $record): array
    {
        $snapshot = $record->archived_data ?? [];

        return [
            'id' => $record->record_id,
            'order_number' => $snapshot['order_number'] ?? ($record->title ?? ''),
            'customer_name' => $snapshot['customer_name'] ?? 'Walk-in customer',
            'order_type' => $snapshot['order_type'] ?? '',
            'total_amount' => $snapshot['total'] ?? 0,
            'final_status' => $record->final_status ?? '',
            'payment_status' => $snapshot['payment_status'] ?? '',
            'date_ordered' => $snapshot['date_ordered'] ?? null,
            'date_archived' => optional($record->archived_at)->toIso8601String(),
            'archived_by' => $record->archivedBy?->name ?? 'System',
            'reason_archived' => $record->reason ?? '',
        ];
    }

    private function mapMenuArchiveRecord(ArchiveRecord $record): array
    {
        $snapshot = $record->archived_data ?? [];

        return [
            'id' => $record->record_id,
            'item_name' => $snapshot['item_name'] ?? ($record->title ?? ''),
            'category' => $snapshot['category'] ?? 'Uncategorized',
            'price' => $snapshot['price'] ?? 0,
            'availability_before_archive' => (bool) ($snapshot['availability_before_archive'] ?? false),
            'date_archived' => optional($record->archived_at)->toIso8601String(),
            'archived_by' => $record->archivedBy?->name ?? 'System',
            'reason_archived' => $record->reason ?? '',
        ];
    }

    private function mapStaffArchiveRecord(ArchiveRecord $record): array
    {
        $snapshot = $record->archived_data ?? [];

        return [
            'id' => $record->record_id,
            'user_name' => $snapshot['user_name'] ?? $snapshot['staff_name'] ?? ($record->title ?? ''),
            'role' => $snapshot['role'] ?? 'User',
            'email' => $snapshot['email'] ?? '',
            'phone' => $snapshot['phone'] ?? null,
            'created_at' => $snapshot['created_at'] ?? null,
            'last_active_date' => $snapshot['last_active_date'] ?? null,
            'last_order_date' => $snapshot['last_order_date'] ?? null,
            'status_before_archive' => $snapshot['status_before_archive'] ?? 'deactivated',
            'date_archived' => optional($record->archived_at)->toIso8601String(),
            'archived_by' => $record->archivedBy?->name ?? 'System',
            'reason_archived' => $record->reason ?? '',
        ];
    }
}
