<?php

namespace App\Http\Controllers\Customer;

use App\Exceptions\DeliveryFeeException;
use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Payment;
use App\Services\DeliveryFeeService;
use App\Services\PayMongoService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

class CartController extends Controller
{
    public function index(Request $request)
    {
        $cart = $this->readCart($request->user()->id);

        return response()->json([
            'items' => $this->hydrateCartItems($cart),
            'total' => $this->cartTotal($cart),
        ]);
    }

    public function add(Request $request)
    {
        $validated = $request->validate([
            'menu_item_id' => ['required', 'integer', 'exists:menu_items,id'],
            'quantity' => ['nullable', 'integer', 'min:1', 'max:20'],
        ]);

        $menuItem = MenuItem::query()
            ->with('category:id,name,slug')
            ->publiclyVisible()
            ->findOrFail($validated['menu_item_id']);

        $cart = $this->readCart($request->user()->id);
        $quantity = (int) ($validated['quantity'] ?? 1);
        $cart[$menuItem->id] = ($cart[$menuItem->id] ?? 0) + $quantity;
        $this->writeCart($request->user()->id, $cart);

        return response()->json([
            'message' => 'Item added to cart.',
            'items' => $this->hydrateCartItems($cart),
            'total' => $this->cartTotal($cart),
        ], Response::HTTP_CREATED);
    }

    public function update(Request $request, int $menuItemId)
    {
        $validated = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:20'],
        ]);

        $menuItem = MenuItem::query()
            ->with('category:id,name,slug')
            ->publiclyVisible()
            ->findOrFail($menuItemId);

        $cart = $this->readCart($request->user()->id);
        $cart[$menuItem->id] = (int) $validated['quantity'];
        $this->writeCart($request->user()->id, $cart);

        return response()->json([
            'message' => 'Item quantity updated.',
            'items' => $this->hydrateCartItems($cart),
            'total' => $this->cartTotal($cart),
        ]);
    }

    public function remove(Request $request, int $menuItemId)
    {
        $cart = $this->readCart($request->user()->id);
        unset($cart[$menuItemId]);
        $this->writeCart($request->user()->id, $cart);

        return response()->json([
            'message' => 'Item removed from cart.',
            'items' => $this->hydrateCartItems($cart),
            'total' => $this->cartTotal($cart),
        ]);
    }

    public function checkout(
        Request $request,
        PayMongoService $payMongoService,
        DeliveryFeeService $deliveryFeeService
    )
    {
        $validated = $request->validate([
            'order_type' => ['nullable', 'in:pickup,delivery'],
            'delivery_address' => ['nullable', 'string', 'max:2000'],
            'payment_method' => ['nullable', 'in:cash,e_wallet'],
            'items' => ['nullable', 'array', 'min:1'],
            'items.*.menu_item_id' => ['required_with:items', 'integer', 'exists:menu_items,id'],
            'items.*.quantity' => ['required_with:items', 'integer', 'min:1', 'max:20'],
        ]);

        $cart = $this->resolveCheckoutCart($request->user()->id, $validated['items'] ?? null);

        if ($cart === []) {
            return response()->json([
                'message' => 'Your cart is empty.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $orderType = $validated['order_type'] ?? Order::ORDER_TYPE_PICKUP;
        $paymentMethod = $validated['payment_method'] ?? 'e_wallet';

        if ($orderType === Order::ORDER_TYPE_DELIVERY && empty($validated['delivery_address'])) {
            return response()->json([
                'message' => 'Delivery address is required for delivery orders.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = $request->user();
        $deliveryFee = 0.0;

        if ($orderType === Order::ORDER_TYPE_DELIVERY) {
            try {
                $deliveryFee = (float) $deliveryFeeService
                    ->quoteForAddress((string) $validated['delivery_address'])['delivery_fee'];
            } catch (DeliveryFeeException $exception) {
                return response()->json([
                    'message' => $exception->getMessage(),
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }
        }

        $checkoutResult = DB::transaction(function () use ($cart, $orderType, $validated, $user, $paymentMethod, $deliveryFee) {
            $subtotal = 0;
            $itemsPayload = [];

            foreach ($cart as $menuItemId => $quantity) {
                $menuItem = MenuItem::query()->notArchived()->findOrFail($menuItemId);

                if (! $menuItem->is_available || ! $menuItem->is_active) {
                    abort(response()->json([
                        'message' => "{$menuItem->name} is no longer available.",
                    ], Response::HTTP_UNPROCESSABLE_ENTITY));
                }

                $lineTotal = (float) $menuItem->price * $quantity;
                $subtotal += $lineTotal;
                $itemsPayload[] = [
                    'menu_item_id' => $menuItem->id,
                    'item_name' => $menuItem->name,
                    'quantity' => $quantity,
                    'unit_price' => $menuItem->price,
                    'line_total' => $lineTotal,
                    'notes' => null,
                ];
            }

            $order = Order::query()->create([
                'order_number' => $this->generateOrderNumber(),
                'user_id' => $user->id,
                'source' => Order::SOURCE_MOBILE_APP,
                'order_type' => $orderType,
                'guest_name' => $user->name,
                'guest_phone' => $user->phone,
                'pickup_name' => $user->name,
                'delivery_address' => $orderType === Order::ORDER_TYPE_DELIVERY
                    ? ($validated['delivery_address'] ?? null)
                    : null,
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_STATUS_PENDING,
                'subtotal' => $subtotal,
                'delivery_fee' => $deliveryFee,
                'total' => $subtotal + $deliveryFee,
                'ordered_at' => now(),
            ]);

            $order->items()->createMany($itemsPayload);

            $payment = $order->payments()->create([
                'method' => $paymentMethod,
                'amount' => $order->total,
                'status' => Payment::STATUS_PENDING,
                'reference_number' => $order->order_number,
            ]);

            return [
                'order' => $order->fresh(['items.menuItem', 'payments']),
                'payment_id' => $payment->id,
            ];
        });

        $order = $checkoutResult['order'];
        $paymentId = $checkoutResult['payment_id'];

        if ($paymentMethod === Payment::METHOD_E_WALLET) {
            try {
                $checkout = $payMongoService->createCheckoutSession($order, $user);

                Payment::query()
                    ->whereKey($paymentId)
                    ->update([
                        'checkout_session_id' => $checkout['checkout_session_id'],
                        'checkout_url' => $checkout['checkout_url'],
                        'wallet_provider' => 'gcash',
                    ]);

                $order = $order->fresh(['items.menuItem', 'payments']);

                $this->clearCart($user->id);

                return response()->json(
                    array_merge((new OrderResource($order))->resolve(), [
                        'order_id' => $order->id,
                        'payment_id' => $paymentId,
                        'checkout_session_id' => $checkout['checkout_session_id'],
                        'checkout_url' => $checkout['checkout_url'],
                        'payment_method' => $paymentMethod,
                    ]),
                    Response::HTTP_CREATED,
                );
            } catch (\Throwable $exception) {
                Log::warning('PayMongo checkout session creation failed.', [
                    'order_id' => $order->id,
                    'payment_id' => $paymentId,
                    'error' => $exception->getMessage(),
                ]);

                Payment::query()
                    ->whereKey($paymentId)
                    ->update([
                        'status' => Payment::STATUS_FAILED,
                    ]);

                $order->update([
                    'payment_status' => Order::PAYMENT_STATUS_FAILED,
                ]);

                return response()->json([
                    'message' => $exception->getMessage(),
                    'order_id' => $order->id,
                    'payment_id' => $paymentId,
                    'paymongo_status' => $exception->getCode() ?: Response::HTTP_BAD_GATEWAY,
                ], Response::HTTP_BAD_GATEWAY);
            }
        }

        $this->clearCart($user->id);

        return (new OrderResource($order))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    private function cartKey(int $userId): string
    {
        return "customer-cart:{$userId}";
    }

    private function readCart(int $userId): array
    {
        $cart = Cache::get($this->cartKey($userId), []);

        return is_array($cart) ? $cart : [];
    }

    private function writeCart(int $userId, array $cart): void
    {
        Cache::put($this->cartKey($userId), $cart, now()->addDays(7));
    }

    private function clearCart(int $userId): void
    {
        Cache::forget($this->cartKey($userId));
    }

    private function resolveCheckoutCart(int $userId, ?array $items): array
    {
        if ($items === null) {
            return $this->readCart($userId);
        }

        $cart = [];
        foreach ($items as $item) {
            $cart[(int) $item['menu_item_id']] = (int) $item['quantity'];
        }

        return $cart;
    }

    private function hydrateCartItems(array $cart): array
    {
        if ($cart === []) {
            return [];
        }

        $items = MenuItem::query()
            ->with('category:id,name,slug')
            ->publiclyVisible()
            ->whereIn('id', array_keys($cart))
            ->get()
            ->keyBy('id');

        return collect($cart)
            ->map(function ($quantity, $menuItemId) use ($items) {
                $menuItem = $items->get((int) $menuItemId);
                if (! $menuItem) {
                    return null;
                }

                return [
                    'id' => $menuItem->id,
                    'name' => $menuItem->name,
                    'description' => $menuItem->description,
                    'price' => (float) $menuItem->price,
                    'image_url' => $menuItem->image_url,
                    'quantity' => (int) $quantity,
                    'category' => $menuItem->category,
                    'category_id' => $menuItem->category_id,
                ];
            })
            ->filter()
            ->values()
            ->all();
    }

    private function cartTotal(array $cart): float
    {
        if ($cart === []) {
            return 0;
        }

        $items = MenuItem::query()
            ->publiclyVisible()
            ->whereIn('id', array_keys($cart))
            ->get()
            ->keyBy('id');

        return (float) collect($cart)->reduce(function ($total, $quantity, $menuItemId) use ($items) {
            $menuItem = $items->get((int) $menuItemId);
            if (! $menuItem) {
                return $total;
            }

            return $total + ((float) $menuItem->price * (int) $quantity);
        }, 0);
    }

    private function generateOrderNumber(): string
    {
        return 'VC'.now()->format('YmdHis').random_int(10, 99);
    }
}
