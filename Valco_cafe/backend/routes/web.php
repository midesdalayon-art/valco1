<?php

use App\Models\Order;
use App\Services\PayMongoService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/paymongo/success', function (Request $request, PayMongoService $payMongoService) {
    // PayMongo can return the customer before the webhook arrives, so reconcile
    // the order here and avoid leaving a paid e-wallet checkout in awaiting state.
    $orderNumber = trim((string) $request->query('order', ''));
    if ($orderNumber !== '') {
        $order = Order::query()
            ->where('order_number', $orderNumber)
            ->first();

        if ($order !== null) {
            try {
                $payMongoService->syncCheckoutSessionPayment($order);
            } catch (\Throwable $exception) {
                Log::warning('Unable to reconcile PayMongo checkout on success return.', [
                    'order_number' => $orderNumber,
                    'error' => $exception->getMessage(),
                ]);
            }
        }
    }

    return redirect()->away(paymongoReturnUrl($request));
});

Route::get('/paymongo/cancel', function (Request $request) {
    return redirect()->away(paymongoReturnUrl($request));
});

if (! function_exists('paymongoReturnUrl')) {
    function paymongoReturnUrl(Request $request): string
    {
        $configured = trim((string) config('services.paymongo.return_url', ''));
        if ($configured !== '') {
            return rtrim($configured, '/').'/';
        }

        return rtrim((string) config('app.url', $request->getSchemeAndHttpHost()), '/').'/';
    }
}
