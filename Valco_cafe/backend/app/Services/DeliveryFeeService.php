<?php

namespace App\Services;

use App\Exceptions\DeliveryFeeException;
use App\Support\ValenciaAddressCatalog;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;

class DeliveryFeeService
{
    /**
     * The cafe origin comes from the Apple Maps place link the user provided:
     * VALCO. (Valencia City Coffee), Andres Bonifacio Street, Poblacion, Valencia City.
     */
    public function quoteForAddress(string $deliveryAddress): array
    {
        $address = trim($deliveryAddress);

        if ($address === '') {
            throw new DeliveryFeeException('Delivery address is required.');
        }

        return Cache::remember(
            $this->cacheKey($address),
            now()->addDays(30),
            fn () => $this->buildQuote($address),
        );
    }

    private function buildQuote(string $deliveryAddress): array
    {
        $location = $this->geocodeDeliveryAddress($deliveryAddress);
        $latitude = (float) $location['latitude'];
        $longitude = (float) $location['longitude'];
        $distanceKm = $this->distanceKm(
            $this->originLatitude(),
            $this->originLongitude(),
            $latitude,
            $longitude,
        );

        return [
            'delivery_address' => $location['display_name'] ?: $deliveryAddress,
            'distance_km' => round($distanceKm, 2),
            'delivery_fee' => round($distanceKm * $this->ratePerKm(), 2),
            'latitude' => $latitude,
            'longitude' => $longitude,
            'origin_address' => $this->originAddress(),
            'within_service_area' => true,
        ];
    }

    private function geocodeDeliveryAddress(string $deliveryAddress): array
    {
        if (! ValenciaAddressCatalog::isAllowedAddress($deliveryAddress)) {
            throw new DeliveryFeeException(ValenciaAddressCatalog::INVALID_MESSAGE);
        }

        $queries = $this->candidateQueries($deliveryAddress);

        foreach ($queries as $query) {
            $response = Http::withHeaders([
                'Accept-Language' => 'en',
                'User-Agent' => 'ValcoCafe/1.0 (delivery-fee-lookup)',
            ])
                ->timeout(15)
                ->get($this->geocoderBaseUrl().'/search', [
                    'q' => $query,
                    'format' => 'jsonv2',
                    'limit' => 5,
                    'addressdetails' => 1,
                    'countrycodes' => $this->countryCode(),
                ]);

            if (! $response->successful()) {
                continue;
            }

            $results = $response->json();
            if (! is_array($results)) {
                continue;
            }

            foreach ($results as $result) {
                if (! is_array($result)) {
                    continue;
                }

                if (! isset($result['lat'], $result['lon'])) {
                    continue;
                }

                if (! $this->isWithinValenciaCity($result)) {
                    continue;
                }

                return [
                    'display_name' => (string) ($result['display_name'] ?? $deliveryAddress),
                    'latitude' => (float) $result['lat'],
                    'longitude' => (float) $result['lon'],
                ];
            }
        }

        throw new DeliveryFeeException(
            ValenciaAddressCatalog::INVALID_MESSAGE
        );
    }

    private function candidateQueries(string $deliveryAddress): array
    {
        $address = trim($deliveryAddress);
        $normalized = preg_replace('/\s+/', ' ', $address) ?: $address;

        return array_values(array_unique([
            $normalized,
            $normalized.', Valencia City, Bukidnon, Philippines',
            $normalized.', Valencia City, Philippines',
        ]));
    }

    private function isWithinValenciaCity(array $result): bool
    {
        $address = $result['address'] ?? [];
        if (! is_array($address)) {
            $address = [];
        }

        $haystack = mb_strtolower(implode(' ', array_filter([
            $address['city'] ?? null,
            $address['town'] ?? null,
            $address['municipality'] ?? null,
            $address['village'] ?? null,
            $address['suburb'] ?? null,
            $address['county'] ?? null,
            $address['state_district'] ?? null,
        ])));

        return str_contains($haystack, 'valencia');
    }

    private function distanceKm(float $lat1, float $lon1, float $lat2, float $lon2): float
    {
        $earthRadius = 6371.0;

        $deltaLat = deg2rad($lat2 - $lat1);
        $deltaLon = deg2rad($lon2 - $lon1);
        $lat1 = deg2rad($lat1);
        $lat2 = deg2rad($lat2);

        $a = sin($deltaLat / 2) ** 2
            + cos($lat1) * cos($lat2) * sin($deltaLon / 2) ** 2;

        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return $earthRadius * $c;
    }

    private function cacheKey(string $deliveryAddress): string
    {
        return 'delivery-fee-quote:'.sha1(mb_strtolower(trim($deliveryAddress)));
    }

    private function originAddress(): string
    {
        return trim((string) config(
            'services.delivery.origin_address',
            'Andres Bonifacio Street, Poblacion, Valencia City, 8709 Bukidnon, Philippines'
        ));
    }

    private function originLatitude(): float
    {
        return (float) config('services.delivery.origin_latitude', 7.9067379);
    }

    private function originLongitude(): float
    {
        return (float) config('services.delivery.origin_longitude', 125.091239);
    }

    private function ratePerKm(): float
    {
        return (float) config('services.delivery.rate_per_km', 20);
    }

    private function geocoderBaseUrl(): string
    {
        return rtrim((string) config('services.delivery.geocoder_base_url', 'https://nominatim.openstreetmap.org'), '/');
    }

    private function countryCode(): string
    {
        return trim((string) config('services.delivery.country_code', 'ph'));
    }
}
