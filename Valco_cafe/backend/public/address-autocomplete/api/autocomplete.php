<?php

declare(strict_types=1);

require __DIR__ . '/config.php';

$query = clean_query_param('q');
$barangay = clean_query_param('barangay');

if (mb_strlen($query) < 1 && $barangay === '') {
    json_response(['data' => []]);
}

function database_suggestions(string $query, string $barangay): array
{
    $pdo = pdo_connection();
    $params = [];
    $where = [];

    if ($barangay !== '') {
        $where[] = 'LOWER(barangay) = LOWER(:barangay)';
        $params['barangay'] = $barangay;
    }

    if ($query !== '') {
        $where[] = "(LOWER(purok) LIKE LOWER(:query) OR LOWER(barangay) LIKE LOWER(:query))";
        $params['query'] = '%' . $query . '%';
    }

    $whereSql = $where ? 'WHERE ' . implode(' AND ', $where) : '';
    $statement = $pdo->prepare(
        "SELECT barangay, purok
         FROM puroks
         {$whereSql}
         ORDER BY barangay ASC, purok ASC
         LIMIT 20"
    );
    $statement->execute($params);

    return array_map(
        static fn (array $row): array => [
            'purok' => $row['purok'],
            'barangay' => $row['barangay'],
            'street' => '',
            'address' => format_valencia_address($row['purok'], $row['barangay']),
            'source' => 'database',
        ],
        $statement->fetchAll()
    );
}

function api_suggestions(string $query, string $barangay): array
{
    if (mb_strlen($query) < 3) {
        return [];
    }

    $provider = strtolower(app_env('ADDRESS_API_PROVIDER', 'geoapify'));
    return $provider === 'nominatim'
        ? nominatim_suggestions($query, $barangay)
        : geoapify_suggestions($query, $barangay);
}

function geoapify_suggestions(string $query, string $barangay): array
{
    $apiKey = app_env('GEOAPIFY_API_KEY');
    if ($apiKey === '') {
        return [];
    }

    $text = trim($query . ' ' . $barangay . ' Valencia City Bukidnon Philippines');
    $url = 'https://api.geoapify.com/v1/geocode/autocomplete?' . http_build_query([
        'text' => $text,
        'format' => 'json',
        'filter' => 'countrycode:ph',
        'bias' => 'proximity:125.092,7.904',
        'limit' => '10',
        'apiKey' => $apiKey,
    ]);

    $payload = http_json($url, []);
    $results = $payload['results'] ?? [];
    if (!is_array($results)) {
        return [];
    }

    return array_values(array_filter(array_map(static function (array $item): ?array {
        $city = $item['city'] ?? $item['county'] ?? '';
        $state = $item['state'] ?? '';
        $formatted = trim((string) ($item['formatted'] ?? ''));

        if (!is_valencia_api_location($city, $state, $formatted)) {
            return null;
        }

        $barangay = trim((string) ($item['suburb'] ?? $item['district'] ?? $item['city_district'] ?? ''));
        $street = trim((string) ($item['street'] ?? ''));

        return [
            'purok' => '',
            'barangay' => $barangay,
            'street' => $street,
            'address' => $formatted,
            'source' => 'geoapify',
        ];
    }, $results)));
}

function nominatim_suggestions(string $query, string $barangay): array
{
    $text = trim($query . ' ' . $barangay . ' Valencia City Bukidnon Philippines');
    $url = 'https://nominatim.openstreetmap.org/search?' . http_build_query([
        'q' => $text,
        'format' => 'jsonv2',
        'addressdetails' => '1',
        'countrycodes' => 'ph',
        'limit' => '10',
    ]);

    $payload = http_json($url, [
        'User-Agent: ValcoCafeAddressAutocomplete/1.0',
    ]);

    if (!is_array($payload)) {
        return [];
    }

    return array_values(array_filter(array_map(static function (array $item): ?array {
        $address = $item['address'] ?? [];
        if (!is_array($address)) {
            return null;
        }

        $city = $address['city'] ?? $address['town'] ?? $address['municipality'] ?? '';
        $state = $address['state'] ?? '';
        $displayName = trim((string) ($item['display_name'] ?? ''));

        if (!is_valencia_api_location($city, $state, $displayName)) {
            return null;
        }

        return [
            'purok' => '',
            'barangay' => trim((string) ($address['suburb'] ?? $address['village'] ?? '')),
            'street' => trim((string) ($address['road'] ?? '')),
            'address' => $displayName,
            'source' => 'nominatim',
        ];
    }, $payload)));
}

function is_valencia_api_location(string $city, string $state, string $formatted): bool
{
    $cityMatch = str_contains(normalize_text($city), 'valencia')
        || str_contains(normalize_text($formatted), 'valencia city');
    $provinceMatch = str_contains(normalize_text($state), 'bukidnon')
        || str_contains(normalize_text($formatted), 'bukidnon');

    return $cityMatch && $provinceMatch;
}

function http_json(string $url, array $headers): mixed
{
    $curl = curl_init($url);
    curl_setopt_array($curl, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 6,
        CURLOPT_HTTPHEADER => $headers,
    ]);

    $body = curl_exec($curl);
    $status = (int) curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
    curl_close($curl);

    if (!is_string($body) || $status < 200 || $status >= 300) {
        return null;
    }

    return json_decode($body, true);
}

try {
    $suggestions = [...database_suggestions($query, $barangay), ...api_suggestions($query, $barangay)];
    $unique = [];

    foreach ($suggestions as $suggestion) {
        $address = trim((string) ($suggestion['address'] ?? ''));
        if ($address === '' || !is_valencia_address_text($address)) {
            continue;
        }
        $unique[normalize_text($address)] = $suggestion;
    }

    json_response(['data' => array_values($unique)]);
} catch (Throwable $exception) {
    json_response([
        'message' => 'Unable to load address suggestions.',
    ], 500);
}
