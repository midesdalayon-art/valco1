<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\StoreUserRequest;
use App\Http\Requests\Admin\UpdateUserRequest;
use App\Models\ArchiveRecord;
use App\Models\Role;
use App\Models\User;
use Illuminate\Support\Facades\Schema;

class UserController extends Controller
{
    private const STAFF_ROLE_SLUGS = [
        'admin',
        'cashier',
        'barista',
        'delivery_rider',
    ];
    private const MANAGEABLE_ROLE_SLUGS = [
        'admin',
        'cashier',
        'barista',
        'delivery_rider',
        'customer',
    ];
    private const ARCHIVE_RECORD_TYPE = 'user';

    public function index()
    {
        $archivedUserIds = $this->archivedUserIds();

        $users = User::query()
            ->with('role:id,name,slug')
            ->withMax('orders', 'ordered_at')
            ->whereHas('role', fn ($query) => $query->whereIn('slug', self::MANAGEABLE_ROLE_SLUGS))
            ->whereNotIn('id', $archivedUserIds)
            ->orderBy('name')
            ->get();

        return response()->json([
            'users' => $users->map(fn (User $user) => $this->mapUser($user))->values(),
            'roles' => Role::query()
                ->whereIn('slug', self::MANAGEABLE_ROLE_SLUGS)
                ->orderBy('name')
                ->get(['id', 'name', 'slug']),
            'staff_roles' => Role::query()
                ->whereIn('slug', self::STAFF_ROLE_SLUGS)
                ->orderBy('name')
                ->get(['id', 'name', 'slug']),
            'archived_users' => $this->archivedUsers(),
        ]);
    }

    public function store(StoreUserRequest $request)
    {
        $validated = $request->validated();
        $role = Role::whereIn('slug', self::STAFF_ROLE_SLUGS)
            ->where('slug', $validated['role_slug'])
            ->firstOrFail();

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'phone' => $validated['phone'] ?? null,
            'is_active' => $validated['is_active'] ?? true,
            'password' => $validated['password'],
            'role_id' => $role->id,
        ]);

        return response()->json($user->load('role'), 201);
    }

    public function update(UpdateUserRequest $request, User $user)
    {
        $validated = $request->validated();
        $role = Role::whereIn('slug', self::STAFF_ROLE_SLUGS)
            ->where('slug', $validated['role_slug'])
            ->firstOrFail();

        $payload = [
            'name' => $validated['name'],
            'email' => $validated['email'],
            'phone' => $validated['phone'] ?? null,
            'is_active' => $validated['is_active'] ?? true,
            'role_id' => $role->id,
        ];

        if (! empty($validated['password'])) {
            $payload['password'] = $validated['password'];
        }

        $user->update($payload);

        return response()->json($user->fresh()->load('role'));
    }

    public function updateStatus(User $user)
    {
        abort_unless($user->role && in_array($user->role->slug, self::MANAGEABLE_ROLE_SLUGS, true), 404);

        $validated = request()->validate([
            'is_active' => ['required', 'boolean'],
        ]);

        $user->update([
            'is_active' => $validated['is_active'],
        ]);

        return response()->json($user->fresh()->load('role'));
    }

    public function archive(User $user)
    {
        abort_unless($user->role && in_array($user->role->slug, self::MANAGEABLE_ROLE_SLUGS, true), 404);

        if ($user->is_active) {
            return response()->json([
                'message' => 'Only deactivated accounts can be archived.',
            ], 422);
        }

        if (! Schema::hasTable('archive_records')) {
            return response()->json([
                'message' => 'Archive storage is not available.',
            ], 422);
        }

        $lastOrderDate = $user->orders()->latest('ordered_at')->first()?->ordered_at;

        ArchiveRecord::query()->updateOrCreate(
            [
                'record_type' => self::ARCHIVE_RECORD_TYPE,
                'record_id' => $user->id,
            ],
            [
                'title' => $user->name,
                'archived_data' => array_filter([
                    'user_name' => $user->name,
                    'role' => $user->role?->name ?? 'User',
                    'email' => $user->email,
                    'phone' => $user->phone,
                    'created_at' => optional($user->created_at)->toIso8601String(),
                    'last_order_date' => optional($lastOrderDate)->toIso8601String(),
                    'last_active_date' => now()->toIso8601String(),
                    'status_before_archive' => $user->is_active ? 'active' : 'deactivated',
                ], fn ($value) => $value !== null),
                'archived_by' => request()->user()?->id,
                'archived_at' => now(),
                'reason' => $user->role?->slug === 'customer'
                    ? 'Customer account was archived after deactivation and retained for safe restoration.'
                    : 'User account was archived after deactivation and retained for safe restoration.',
                'is_restored' => false,
                'restored_by' => null,
                'restored_at' => null,
            ]
        );

        return response()->json($user->fresh()->load('role'));
    }

    private function mapUser(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'is_active' => (bool) $user->is_active,
            'created_at' => optional($user->created_at)->toIso8601String(),
            'last_order_date' => optional($user->orders_max_ordered_at)->toIso8601String(),
            'role' => $user->role ? [
                'id' => $user->role->id,
                'name' => $user->role->name,
                'slug' => $user->role->slug,
            ] : null,
        ];
    }

    private function archivedUserIds(): array
    {
        if (! Schema::hasTable('archive_records')) {
            return [];
        }

        return ArchiveRecord::query()
            ->where('record_type', self::ARCHIVE_RECORD_TYPE)
            ->where('is_restored', false)
            ->pluck('record_id')
            ->map(fn ($id) => (int) $id)
            ->all();
    }

    private function archivedUsers()
    {
        if (! Schema::hasTable('archive_records')) {
            return [];
        }

        $archives = ArchiveRecord::query()
            ->with('archivedBy:id,name')
            ->where('record_type', self::ARCHIVE_RECORD_TYPE)
            ->where('is_restored', false)
            ->orderByDesc('archived_at')
            ->get();

        return $archives->map(function (ArchiveRecord $record) {
            $snapshot = $record->archived_data ?? [];

            return [
                'id' => $record->record_id,
                'user_name' => $snapshot['user_name'] ?? ($record->title ?? ''),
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
        })->values();
    }
}
