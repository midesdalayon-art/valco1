<?php

declare(strict_types=1);

const VALENCIA_CITY = 'Valencia City';
const VALENCIA_PROVINCE = 'Bukidnon';
const VALENCIA_COUNTRY = 'Philippines';
const INVALID_VALENCIA_ADDRESS_MESSAGE = 'Please select a valid address within Valencia City, Bukidnon only.';

function json_response(array $payload, int $status = 200): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type');
    echo json_encode($payload, JSON_UNESCAPED_SLASHES);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    json_response(['ok' => true]);
}

function pdo_connection(): PDO
{
    $host = app_env('DB_HOST', '127.0.0.1');
    $port = app_env('DB_PORT', '5432');
    $database = app_env('DB_DATABASE', 'valco_cafe');
    $username = app_env('DB_USERNAME', 'postgres');
    $password = app_env('DB_PASSWORD', '');
    $dsn = "pgsql:host={$host};port={$port};dbname={$database}";

    return new PDO($dsn, $username, $password, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);
}

function app_env(string $key, string $default = ''): string
{
    $systemValue = getenv($key);
    if (is_string($systemValue) && $systemValue !== '') {
        return $systemValue;
    }

    static $values = null;
    if ($values === null) {
        $values = [];
        $envPath = dirname(__DIR__, 3) . DIRECTORY_SEPARATOR . '.env';
        if (is_readable($envPath)) {
            foreach (file($envPath, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $line) {
                $line = trim($line);
                if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
                    continue;
                }

                [$name, $value] = explode('=', $line, 2);
                $values[trim($name)] = trim(trim($value), "\"'");
            }
        }
    }

    return $values[$key] ?? $default;
}

function normalize_text(string $value): string
{
    $value = strtolower(trim($value));
    $value = preg_replace('/[^a-z0-9]+/', ' ', $value) ?? '';
    return trim(preg_replace('/\s+/', ' ', $value) ?? '');
}

function is_valencia_address_text(string $address): bool
{
    $normalized = normalize_text($address);
    if ($normalized === '') {
        return false;
    }

    $outsideMarkers = [
        'malaybalay',
        'cagayan de oro',
        'davao',
        'quezon city',
        'maramag',
        'lantapan',
        'san fernando',
        'pangantucan',
        'talakag',
    ];

    foreach ($outsideMarkers as $marker) {
        if (str_contains($normalized, normalize_text($marker))) {
            return false;
        }
    }

    return str_contains($normalized, 'valencia city')
        && str_contains($normalized, 'bukidnon');
}

function format_valencia_address(string $purok, string $barangay): string
{
    return "{$purok}, {$barangay}, " . VALENCIA_CITY . ', ' . VALENCIA_PROVINCE;
}

function clean_query_param(string $key, int $maxLength = 100): string
{
    $value = $_GET[$key] ?? '';
    if (!is_string($value)) {
        return '';
    }

    return mb_substr(trim($value), 0, $maxLength);
}
