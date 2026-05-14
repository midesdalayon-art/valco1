<?php

namespace App\Http\Controllers;

use App\Models\Order;
use App\Models\Payment;
use App\Services\PayMongoService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

class PayMongoWebhookController extends Controller
{
    public function handle(Request $request, PayMongoService $payMongoService)
    {
        $rawPayload = $request->getContent();
        $signature = $request->header('Paymongo-Signature');

        if (! $payMongoService->verifyWebhookSignature($rawPayload, $signature)) {
            Log::warning('Rejected PayMongo webhook due to invalid signature.');

            return response()->json(['message' => 'Ignored.'], Response::HTTP_OK);
        }

        $payload = $request->json()->all();
        $eventType = data_get($payload, 'data.attributes.type');
        $resource = data_get($payload, 'data.attributes.data');

        if (! is_array($resource)) {
            return response()->json(['message' => 'Ignored.'], Response::HTTP_OK);
        }

        $resourceId = (string) ($resource['id'] ?? '');
        $attributes = $resource['attributes'] ?? [];
        $referenceNumber = (string) ($attributes['reference_number'] ?? '');
        $paymentMethodUsed = (string) ($attributes['payment_method_used'] ?? '');

        $paymentQuery = Payment::query()->where('checkout_session_id', $resourceId);
        if ($referenceNumber !== '') {
            $paymentQuery->orWhere('reference_number', $referenceNumber);
        }

        $payment = $paymentQuery->first();

        if (! $payment) {
            Log::warning('Received PayMongo webhook for an unknown payment.', [
                'event_type' => $eventType,
                'resource_id' => $resourceId,
                'reference_number' => $referenceNumber,
            ]);

            return response()->json(['message' => 'Ignored.'], Response::HTTP_OK);
        }

        if ($eventType === 'checkout_session.payment.paid' || $eventType === 'payment.paid') {
            $payment->update([
                'status' => Payment::STATUS_PAID,
                'reference_number' => $referenceNumber !== '' ? $referenceNumber : $payment->reference_number,
                'wallet_provider' => $paymentMethodUsed !== '' ? $paymentMethodUsed : $payment->wallet_provider,
                'paid_at' => now(),
            ]);

            $payment->order()->update([
                'status' => Order::STATUS_PAID,
                'payment_status' => Order::PAYMENT_STATUS_PAID,
            ]);

            return response()->json(['message' => 'SUCCESS'], Response::HTTP_OK);
        }

        if ($eventType === 'payment.failed') {
            $payment->update([
                'status' => Payment::STATUS_FAILED,
            ]);

            $payment->order()->update([
                'payment_status' => Order::PAYMENT_STATUS_FAILED,
            ]);

            return response()->json(['message' => 'SUCCESS'], Response::HTTP_OK);
        }

        return response()->json(['message' => 'Ignored.'], Response::HTTP_OK);
    }
}
