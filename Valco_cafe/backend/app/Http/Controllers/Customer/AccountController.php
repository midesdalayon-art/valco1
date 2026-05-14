<?php

namespace App\Http\Controllers\Customer;

use App\Exceptions\DeliveryFeeException;
use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\CustomerAddress;
use App\Models\CustomerFavorite;
use App\Models\CustomerNotification;
use App\Models\CustomerPreference;
use App\Models\CustomerReview;
use App\Models\CustomerReward;
use App\Models\LoyaltyTransaction;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Payment;
use App\Rules\WithinValenciaCityAddress;
use App\Services\DeliveryFeeService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class AccountController extends Controller
{
    public function overview(Request $request)
    {
        $user = $request->user()->load('role');
        $orders = Order::query()->where('user_id', $user->id);
        $activeStatuses = [
            Order::STATUS_PENDING,
            Order::STATUS_PAID,
            Order::STATUS_PREPARING,
            Order::STATUS_READY_FOR_HANDOFF,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_RIDER_READY,
            Order::STATUS_READY,
            Order::STATUS_OUT_FOR_DELIVERY,
        ];

        $points = (int) LoyaltyTransaction::query()
            ->where('user_id', $user->id)
            ->sum('points');

        return response()->json([
            'user' => $user,
            'summary' => [
                'loyalty_points' => max(0, $points),
                'available_rewards' => CustomerReward::query()
                    ->where('user_id', $user->id)
                    ->where('status', 'available')
                    ->count(),
                'saved_addresses_count' => CustomerAddress::query()
                    ->where('user_id', $user->id)
                    ->count(),
                'recent_order_count' => (clone $orders)->count(),
                'active_order_count' => (clone $orders)
                    ->whereIn('status', $activeStatuses)
                    ->count(),
                'member_since' => optional($user->created_at)->toISOString(),
            ],
        ]);
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)],
            'phone' => ['nullable', 'string', 'max:40'],
            'profile_photo_url' => ['nullable', 'url', 'max:2048'],
        ]);

        $user->update($validated);

        return response()->json($user->fresh()->load('role'));
    }

    public function changePassword(Request $request)
    {
        $validated = $request->validate([
            'current_password' => ['required', 'current_password'],
            'new_password' => ['required', 'string', 'min:8', 'confirmed'],
            'new_password_confirmation' => ['required', 'string', 'min:8'],
        ]);

        $request->user()->update(['password' => $validated['new_password']]);

        return response()->json(['message' => 'Password updated successfully.']);
    }

    public function activeOrders(Request $request)
    {
        $orders = Order::query()
            ->with($this->orderRelations())
            ->where('user_id', $request->user()->id)
            ->whereIn('status', [
                Order::STATUS_PENDING,
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_RIDER_READY,
                Order::STATUS_READY,
                Order::STATUS_OUT_FOR_DELIVERY,
            ])
            ->orderByDesc('created_at')
            ->get();

        return response()->json(
            $orders->map(fn ($order) => (new OrderResource($order))->resolve())
        );
    }

    public function quickOrder(Request $request, DeliveryFeeService $deliveryFeeService)
    {
        $validated = $request->validate([
            'menu_item_id' => ['required', 'exists:menu_items,id'],
            'quantity' => ['required', 'integer', 'min:1', 'max:20'],
            'order_type' => ['required', 'in:pickup,delivery'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'delivery_address' => ['nullable', 'string', 'max:2000'],
        ]);

        $user = $request->user();
        $menuItem = MenuItem::query()->notArchived()->findOrFail($validated['menu_item_id']);

        if (! $menuItem->is_available || ! $menuItem->is_active) {
            return response()->json([
                'message' => 'This menu item is currently unavailable.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $deliveryAddress = null;

        if ($validated['order_type'] === Order::ORDER_TYPE_DELIVERY) {
            $deliveryAddress = $validated['delivery_address']
                ?? CustomerAddress::query()
                    ->where('user_id', $user->id)
                    ->where('is_default', true)
                    ->value('full_address');

            if (! $deliveryAddress) {
                return response()->json([
                    'message' => 'Add or choose a delivery address before placing a delivery order.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }
        }

        $deliveryFee = 0.0;
        if ($validated['order_type'] === Order::ORDER_TYPE_DELIVERY) {
            try {
                $deliveryFee = (float) $deliveryFeeService
                    ->quoteForAddress((string) $deliveryAddress)['delivery_fee'];
            } catch (DeliveryFeeException $exception) {
                return response()->json([
                    'message' => $exception->getMessage(),
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }
        }

        $order = DB::transaction(function () use ($validated, $user, $menuItem, $deliveryAddress, $deliveryFee) {
            $quantity = (int) $validated['quantity'];
            $subtotal = round((float) $menuItem->price * $quantity, 2);
            $total = $subtotal + $deliveryFee;

            $order = Order::query()->create([
                'order_number' => 'VC'.now()->format('YmdHis').random_int(10, 99),
                'user_id' => $user->id,
                'source' => Order::SOURCE_MOBILE_APP,
                'order_type' => $validated['order_type'],
                'guest_name' => $user->name,
                'guest_phone' => $user->phone,
                'pickup_name' => $user->name,
                'delivery_address' => $deliveryAddress,
                'notes' => $validated['notes'] ?? null,
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_STATUS_PENDING,
                'subtotal' => $subtotal,
                'delivery_fee' => $deliveryFee,
                'total' => $total,
                'ordered_at' => now(),
            ]);

            $order->items()->create([
                'menu_item_id' => $menuItem->id,
                'item_name' => $menuItem->name,
                'quantity' => $quantity,
                'unit_price' => $menuItem->price,
                'line_total' => $subtotal,
                'notes' => null,
            ]);

            return $order->fresh(['items.menuItem', 'payments']);
        });

        return (new OrderResource($order))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function reorder(Request $request, Order $order, DeliveryFeeService $deliveryFeeService)
    {
        if ($order->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Order not found.'], Response::HTTP_NOT_FOUND);
        }

        $deliveryAddress = $order->delivery_address;
        $deliveryFee = 0.0;
        if ($order->order_type === Order::ORDER_TYPE_DELIVERY) {
            $deliveryAddress = $deliveryAddress
                ?: CustomerAddress::query()
                    ->where('user_id', $request->user()->id)
                    ->where('is_default', true)
                    ->value('full_address');

            if (! $deliveryAddress) {
                return response()->json([
                    'message' => 'Add or choose a delivery address before reordering a delivery order.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }

            try {
                $deliveryFee = (float) $deliveryFeeService
                    ->quoteForAddress((string) $deliveryAddress)['delivery_fee'];
            } catch (DeliveryFeeException $exception) {
                return response()->json([
                    'message' => $exception->getMessage(),
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }
        }

        $newOrder = DB::transaction(function () use ($request, $order, $deliveryFee, $deliveryAddress) {
            $order->load('items.menuItem');
            $subtotal = 0;
            $itemsPayload = [];

            foreach ($order->items as $item) {
                $menuItem = $item->menuItem ?? MenuItem::query()->notArchived()->find($item->menu_item_id);
                if (! $menuItem || ! $menuItem->is_available || ! $menuItem->is_active) {
                    continue;
                }

                $lineTotal = $menuItem->price * $item->quantity;
                $subtotal += $lineTotal;
                $itemsPayload[] = [
                    'menu_item_id' => $menuItem->id,
                    'item_name' => $menuItem->name,
                    'quantity' => $item->quantity,
                    'unit_price' => $menuItem->price,
                    'line_total' => $lineTotal,
                    'notes' => $item->notes,
                ];
            }

            if ($itemsPayload === []) {
                abort(response()->json([
                    'message' => 'None of the previous items are currently available to reorder.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $newOrder = Order::query()->create([
                'order_number' => 'VC'.now()->format('YmdHis').random_int(10, 99),
                'user_id' => $request->user()->id,
                'source' => Order::SOURCE_MOBILE_APP,
                'order_type' => $order->order_type,
                'pickup_name' => $request->user()->name,
                'delivery_address' => $deliveryAddress,
                'notes' => 'Reorder from '.$order->order_number,
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_STATUS_PENDING,
                'subtotal' => $subtotal,
                'delivery_fee' => $deliveryFee,
                'total' => $subtotal + $deliveryFee,
                'ordered_at' => now(),
            ]);

            $newOrder->items()->createMany($itemsPayload);

            return $newOrder->fresh(['items.menuItem', 'payments']);
        });

        return (new OrderResource($newOrder))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function addresses(Request $request)
    {
        return CustomerAddress::query()
            ->where('user_id', $request->user()->id)
            ->orderByDesc('is_default')
            ->orderBy('label')
            ->get();
    }

    public function storeAddress(Request $request)
    {
        $validated = $this->validateAddress($request);
        $validated['user_id'] = $request->user()->id;

        return DB::transaction(function () use ($validated, $request) {
            if ($validated['is_default'] ?? false) {
                CustomerAddress::query()->where('user_id', $request->user()->id)->update(['is_default' => false]);
            }

            return CustomerAddress::query()->create($validated);
        });
    }

    public function updateAddress(Request $request, CustomerAddress $address)
    {
        $this->authorizeCustomerRecord($request, $address);
        $validated = $this->validateAddress($request);

        return DB::transaction(function () use ($validated, $request, $address) {
            if ($validated['is_default'] ?? false) {
                CustomerAddress::query()->where('user_id', $request->user()->id)->update(['is_default' => false]);
            }

            $address->update($validated);
            return $address->fresh();
        });
    }

    public function deleteAddress(Request $request, CustomerAddress $address)
    {
        $this->authorizeCustomerRecord($request, $address);
        $address->delete();

        return response()->json(['message' => 'Address deleted.']);
    }

    public function defaultAddress(Request $request, CustomerAddress $address)
    {
        $this->authorizeCustomerRecord($request, $address);

        CustomerAddress::query()->where('user_id', $request->user()->id)->update(['is_default' => false]);
        $address->update(['is_default' => true]);

        return $address->fresh();
    }

    public function favorites(Request $request)
    {
        return CustomerFavorite::query()
            ->with('menuItem.category')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();
    }

    public function storeFavorite(Request $request)
    {
        $validated = $request->validate([
            'menu_item_id' => ['required', 'exists:menu_items,id'],
            'customization_notes' => ['nullable', 'string', 'max:1000'],
        ]);

        return CustomerFavorite::query()->updateOrCreate(
            ['user_id' => $request->user()->id, 'menu_item_id' => $validated['menu_item_id']],
            ['customization_notes' => $validated['customization_notes'] ?? null],
        )->load('menuItem.category');
    }

    public function deleteFavorite(Request $request, CustomerFavorite $favorite)
    {
        $this->authorizeCustomerRecord($request, $favorite);
        $favorite->delete();

        return response()->json(['message' => 'Favorite removed.']);
    }

    public function rewards(Request $request)
    {
        $user = $request->user();
        $points = (int) LoyaltyTransaction::query()->where('user_id', $user->id)->sum('points');
        $this->ensureStarterReward($user->id, $points);

        return response()->json([
            'points' => max(0, $points),
            'next_reward_points' => 200,
            'rewards' => CustomerReward::query()->where('user_id', $user->id)->latest()->get(),
            'history' => LoyaltyTransaction::query()->where('user_id', $user->id)->latest()->limit(20)->get(),
            'active_promos' => [
                ['title' => 'Morning Brew Bonus', 'description' => 'Earn extra points on breakfast orders this week.'],
            ],
        ]);
    }

    public function redeemReward(Request $request, CustomerReward $reward)
    {
        $this->authorizeCustomerRecord($request, $reward);

        if ($reward->status !== 'available') {
            return response()->json(['message' => 'This reward is not available.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $reward->update(['status' => 'redeemed', 'redeemed_at' => now()]);

        return $reward->fresh();
    }

    public function reviews(Request $request)
    {
        return response()->json([
            'reviews' => CustomerReview::query()
                ->with('order:id,order_number,total,status,created_at')
                ->where('user_id', $request->user()->id)
                ->latest()
                ->get(),
            'eligible_orders' => Order::query()
                ->where('user_id', $request->user()->id)
                ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
                ->whereDoesntHave('review')
                ->select(['id', 'order_number', 'total', 'created_at'])
                ->latest()
                ->get(),
        ]);
    }

    public function storeReview(Request $request)
    {
        $validated = $request->validate([
            'order_id' => ['required', 'exists:orders,id'],
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string', 'max:2000'],
        ]);

        $order = Order::query()
            ->where('id', $validated['order_id'])
            ->where('user_id', $request->user()->id)
            ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
            ->first();

        if (! $order) {
            return response()->json(['message' => 'Only completed customer orders can be reviewed.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        return CustomerReview::query()->updateOrCreate(
            ['user_id' => $request->user()->id, 'order_id' => $order->id],
            ['rating' => $validated['rating'], 'comment' => $validated['comment'] ?? null],
        )->load('order:id,order_number,total,status,created_at');
    }

    public function updateReview(Request $request, CustomerReview $review)
    {
        $this->authorizeCustomerRecord($request, $review);
        $validated = $request->validate([
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string', 'max:2000'],
        ]);

        $review->update($validated);
        return $review->fresh('order:id,order_number,total,status,created_at');
    }

    public function deleteReview(Request $request, CustomerReview $review)
    {
        $this->authorizeCustomerRecord($request, $review);
        $review->delete();

        return response()->json(['message' => 'Review deleted.']);
    }

    public function notifications(Request $request)
    {
        $this->ensureWelcomeNotification($request->user()->id);

        return CustomerNotification::query()
            ->where('user_id', $request->user()->id)
            ->latest()
            ->limit(50)
            ->get();
    }

    public function readNotification(Request $request, CustomerNotification $notification)
    {
        $this->authorizeCustomerRecord($request, $notification);
        $notification->update(['is_read' => true]);

        return $notification->fresh();
    }

    public function readAllNotifications(Request $request)
    {
        CustomerNotification::query()->where('user_id', $request->user()->id)->update(['is_read' => true]);
        return response()->json(['message' => 'Notifications marked as read.']);
    }

    public function clearNotifications(Request $request)
    {
        CustomerNotification::query()->where('user_id', $request->user()->id)->delete();
        return response()->json(['message' => 'Notifications cleared.']);
    }

    public function preferences(Request $request)
    {
        return $this->preferenceFor($request->user()->id);
    }

    public function updatePreferences(Request $request)
    {
        $validated = $request->validate([
            'preferred_contact_method' => ['required', 'in:email,sms,phone'],
            'marketing_opt_in' => ['required', 'boolean'],
            'preferred_fulfillment_type' => ['required', 'in:dine_in,pickup,delivery'],
            'preferred_payment_method' => ['nullable', 'in:cash,e_wallet'],
            'payment_label' => ['nullable', 'string', 'max:150'],
            'language' => ['required', 'in:en,fil'],
            'theme' => ['required', 'in:system,light,dark'],
        ]);

        $preference = $this->preferenceFor($request->user()->id);
        $preference->update($validated);

        return $preference->fresh();
    }

    public function accountAction(Request $request)
    {
        $validated = $request->validate([
            'type' => ['required', 'in:delete_request,deactivate_request'],
            'reason' => ['nullable', 'string', 'max:1000'],
        ]);

        CustomerNotification::query()->create([
            'user_id' => $request->user()->id,
            'type' => 'account_action',
            'title' => 'Account request received',
            'message' => $validated['type'] === 'delete_request'
                ? 'Your account deletion request was received. Our team will review it.'
                : 'Your account deactivation request was received. Our team will review it.',
        ]);

        return response()->json(['message' => 'Request submitted.']);
    }

    private function validateAddress(Request $request): array
    {
        return $request->validate([
            'label' => ['required', 'string', 'max:80'],
            'contact_name' => ['required', 'string', 'max:150'],
            'contact_phone' => ['required', 'string', 'max:40'],
            'full_address' => ['required', 'string', 'max:2000', new WithinValenciaCityAddress()],
            'delivery_notes' => ['nullable', 'string', 'max:2000'],
            'is_default' => ['required', 'boolean'],
        ]);
    }

    private function authorizeCustomerRecord(Request $request, object $record): void
    {
        if ((int) $record->user_id !== (int) $request->user()->id) {
            abort(response()->json(['message' => 'Not found.'], Response::HTTP_NOT_FOUND));
        }
    }

    private function preferenceFor(int $userId): CustomerPreference
    {
        return CustomerPreference::query()->firstOrCreate(['user_id' => $userId]);
    }

    private function ensureWelcomeNotification(int $userId): void
    {
        CustomerNotification::query()->firstOrCreate(
            ['user_id' => $userId, 'type' => 'account', 'title' => 'Welcome to Valco Cafe'],
            ['message' => 'Your customer account keeps orders, rewards, and preferences in one place.'],
        );
    }

    private function ensureStarterReward(int $userId, int $points): void
    {
        if ($points < 100) {
            return;
        }

        CustomerReward::query()->firstOrCreate(
            ['user_id' => $userId, 'title' => 'Free Brew Reward'],
            [
                'description' => 'Redeem this reward for a complimentary brewed coffee.',
                'points_cost' => 100,
                'status' => 'available',
                'expires_at' => now()->addMonth(),
            ],
        );
    }

    private function orderRelations(): array
    {
        $relations = [
            'items.menuItem',
            'payments',
            'rider:id,name,email,phone',
            'cashier:id,name,email,phone',
            'barista:id,name,email,phone',
            'deliveryRider:id,name,email,phone',
            'statusLogs.changedBy.role',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'latestDeliveryTracking';
        }

        return $relations;
    }
}
