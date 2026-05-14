<?php

namespace App\Services;

use App\Models\Order;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Http\Client\Response as HttpResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

class PayMongoService
{
    public function createCheckoutSession(Order $order, User $user): array
    {
        $secretKey = (string) config('services.paymongo.secret_key');
        if ($secretKey === '') {
            throw new RuntimeException('PayMongo secret key is not configured.');
        }

        $paymentMethodTypes = config('services.paymongo.checkout_payment_method_types', ['gcash']);
        if (! is_array($paymentMethodTypes) || $paymentMethodTypes === []) {
            $paymentMethodTypes = ['gcash'];
        }

        $payload = [
            'data' => [
                'attributes' => [
                    'billing' => $this->billingData($user),
                    'cancel_url' => $this->cancelUrl($order),
                    'description' => sprintf('Valco Cafe order %s', $order->order_number),
                    'line_items' => $this->lineItems($order),
                    'payment_method_types' => array_values($paymentMethodTypes),
                    'reference_number' => $order->order_number,
                    'send_email_receipt' => true,
                    'show_description' => true,
                    'show_line_items' => true,
                    'success_url' => $this->successUrl($order),
                    'metadata' => [
                        'order_id' => (string) $order->id,
                        'order_number' => $order->order_number,
                        'user_id' => (string) $user->id,
                    ],
                ],
            ],
        ];

        Log::debug('Sending PayMongo checkout session request.', [
            'order_id' => $order->id,
            'payment_id' => $order->payments->sortByDesc('id')->first()?->id,
            'payload' => $payload,
        ]);

        $response = Http::withBasicAuth($secretKey, '')
            ->acceptJson()
            ->asJson()
            ->post($this->apiUrl('/v1/checkout_sessions'), $payload);

        $this->throwIfFailed($response, 'Unable to create PayMongo checkout session.');

        $data = $response->json('data.attributes');
        if (! is_array($data)) {
            throw new RuntimeException('Unexpected PayMongo checkout session response.');
        }

        $checkoutUrl = (string) ($data['checkout_url'] ?? '');
        $sessionId = (string) ($response->json('data.id') ?? '');

        if ($checkoutUrl === '' || $sessionId === '') {
            throw new RuntimeException('PayMongo did not return a checkout session URL.');
        }

        return [
            'checkout_session_id' => $sessionId,
            'checkout_url' => $checkoutUrl,
            'reference_number' => (string) ($data['reference_number'] ?? $order->order_number),
            'raw' => $response->json(),
        ];
    }

    public function verifyWebhookSignature(string $rawPayload, ?string $signatureHeader): bool
    {
        $webhookSecret = (string) config('services.paymongo.webhook_secret');
        if ($webhookSecret === '' || $signatureHeader === null || $signatureHeader === '') {
            return false;
        }

        $parts = [];
        foreach (explode(',', $signatureHeader) as $chunk) {
            [$key, $value] = array_pad(explode('=', trim($chunk), 2), 2, '');
            if ($key !== '' && $value !== '') {
                $parts[$key] = $value;
            }
        }

        $timestamp = $parts['t'] ?? null;
        $expected = app()->environment('production')
            ? ($parts['li'] ?? null)
            : ($parts['te'] ?? null);

        if ($timestamp === null || $expected === null || $expected === '') {
            return false;
        }

        $computed = hash_hmac('sha256', $timestamp.'.'.$rawPayload, $webhookSecret);

        return hash_equals($expected, $computed);
    }

    /**
     * Reconcile a checkout session after PayMongo redirects the customer back.
     *
     * The redirect can happen before the webhook arrives, so we confirm the
     * payment state here to avoid leaving a paid e-wallet order in awaiting state.
     */
    public function syncCheckoutSessionPayment(Order $order): bool
    {
        $payment = $order->payments()
            ->where('method', Payment::METHOD_E_WALLET)
            ->whereNotNull('checkout_session_id')
            ->latest('id')
            ->first();

        if ($payment === null) {
            return false;
        }

        if ($order->payment_status === Order::PAYMENT_STATUS_PAID
            && $payment->status === Payment::STATUS_PAID) {
            return false;
        }

        $session = $this->retrieveCheckoutSession((string) $payment->checkout_session_id);
        if (! $this->checkoutSessionIndicatesPaid($session)) {
            return false;
        }

        $paidPayment = $this->checkoutSessionPaidPayment($session);

        DB::transaction(function () use ($order, $payment, $paidPayment, $session) {
            $paymentMethod = strtolower((string) data_get($paidPayment, 'attributes.source.type', ''));
            $paymentBrand = strtolower((string) data_get($paidPayment, 'attributes.source.brand', ''));
            $referenceNumber = (string) data_get($session, 'data.attributes.reference_number', '');

            $payment->update([
                'status' => Payment::STATUS_PAID,
                'reference_number' => $referenceNumber !== '' ? $referenceNumber : $payment->reference_number,
                'wallet_provider' => $paymentMethod !== ''
                    ? $paymentMethod
                    : ($paymentBrand !== '' ? $paymentBrand : $payment->wallet_provider),
                'paid_at' => now(),
            ]);

            $order->update([
                'status' => Order::STATUS_PAID,
                'payment_status' => Order::PAYMENT_STATUS_PAID,
            ]);
        });

        return true;
    }

    public function retrieveCheckoutSession(string $checkoutSessionId): array
    {
        $secretKey = (string) config('services.paymongo.secret_key');
        if ($secretKey === '') {
            throw new RuntimeException('PayMongo secret key is not configured.');
        }

        $response = Http::withBasicAuth($secretKey, '')
            ->acceptJson()
            ->get($this->apiUrl('/v1/checkout_sessions/'.rawurlencode($checkoutSessionId)));

        $this->throwIfFailed($response, 'Unable to retrieve PayMongo checkout session.');

        $data = $response->json('data');
        if (! is_array($data)) {
            throw new RuntimeException('Unexpected PayMongo checkout session response.');
        }

        return $data;
    }

    private function billingData(User $user): array
    {
        return array_filter([
            'name' => $user->name ?: null,
            'email' => $user->email ?: null,
            'phone' => $user->phone ?: null,
        ], static fn ($value) => $value !== null && $value !== '');
    }

    private function lineItems(Order $order): array
    {
        $order->loadMissing('items');

        return $order->items->map(function ($item) {
            return [
                'name' => (string) $item->item_name,
                'description' => $item->notes ?: $item->item_name,
                'amount' => (int) round(((float) $item->unit_price) * 100),
                'currency' => 'PHP',
                'quantity' => (int) $item->quantity,
            ];
        })->values()->all();
    }

    private function successUrl(Order $order): string
    {
        $configured = trim((string) config('services.paymongo.success_url', ''));
        if ($configured !== '') {
            return $this->appendOrderQuery($configured, $order->order_number);
        }

        return url('/paymongo/success?order='.$order->order_number);
    }

    private function cancelUrl(Order $order): string
    {
        $configured = trim((string) config('services.paymongo.cancel_url', ''));
        if ($configured !== '') {
            return $this->appendOrderQuery($configured, $order->order_number);
        }

        return url('/paymongo/cancel?order='.$order->order_number);
    }

    private function apiUrl(string $path): string
    {
        $base = rtrim((string) config('services.paymongo.base_url', 'https://api.paymongo.com'), '/');

        return $base.$path;
    }

    private function throwIfFailed(HttpResponse $response, string $message): void
    {
        if ($response->successful()) {
            return;
        }

        $body = $response->body();
        $detail = $this->extractPayMongoDetail($body);

        Log::warning('PayMongo checkout session request failed.', [
            'status' => $response->status(),
            'body' => $body,
        ]);

        throw new RuntimeException(
            trim($message.' (HTTP '.$response->status().'): '.$detail),
            $response->status()
        );
    }

    private function appendOrderQuery(string $url, string $orderNumber): string
    {
        $separator = str_contains($url, '?') ? '&' : '?';

        return $url.$separator.'order='.urlencode($orderNumber);
    }

    private function extractPayMongoDetail(string $body): string
    {
        $trimmedBody = trim($body);
        if ($trimmedBody === '') {
            return 'PayMongo returned an empty response body.';
        }

        try {
            $decoded = json_decode($trimmedBody, true, 512, JSON_THROW_ON_ERROR);
        } catch (\Throwable) {
            return $trimmedBody;
        }

        if (! is_array($decoded)) {
            return $trimmedBody;
        }

        $errors = $decoded['errors'] ?? null;
        if (is_array($errors)) {
            foreach ($errors as $error) {
                if (is_array($error)) {
                    $detail = $error['detail'] ?? $error['message'] ?? null;
                    if (is_string($detail) && trim($detail) !== '') {
                        return $detail;
                    }
                }
            }
        }

        $message = $decoded['message'] ?? null;
        if (is_string($message) && trim($message) !== '') {
            return $message;
        }

        return $trimmedBody;
    }

    private function checkoutSessionIndicatesPaid(array $session): bool
    {
        $sessionStatus = strtolower((string) data_get($session, 'attributes.status', ''));
        if ($sessionStatus === 'paid') {
            return true;
        }

        $paymentIntentStatus = strtolower((string) data_get($session, 'attributes.payment_intent.attributes.status', ''));
        if (in_array($paymentIntentStatus, ['paid', 'succeeded'], true)) {
            return true;
        }

        $payments = data_get($session, 'attributes.payments', []);
        if (! is_array($payments)) {
            return false;
        }

        foreach ($payments as $payment) {
            if (strtolower((string) data_get($payment, 'attributes.status', '')) === 'paid') {
                return true;
            }
        }

        return false;
    }

    private function checkoutSessionPaidPayment(array $session): ?array
    {
        $payments = data_get($session, 'attributes.payments', []);
        if (! is_array($payments)) {
            return null;
        }

        foreach ($payments as $payment) {
            if (strtolower((string) data_get($payment, 'attributes.status', '')) === 'paid') {
                return is_array($payment) ? $payment : null;
            }
        }

        return null;
    }
}
