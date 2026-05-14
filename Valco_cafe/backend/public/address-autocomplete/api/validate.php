<?php

declare(strict_types=1);

require __DIR__ . '/config.php';

$rawPayload = file_get_contents('php://input') ?: '{}';
$payload = json_decode($rawPayload, true);
if (!is_array($payload)) {
    json_response(['valid' => false, 'message' => INVALID_VALENCIA_ADDRESS_MESSAGE], 422);
}

$purok = trim((string) ($payload['purok'] ?? ''));
$barangay = trim((string) ($payload['barangay'] ?? ''));
$address = trim((string) ($payload['address'] ?? ''));

if ($address === '' && $purok !== '' && $barangay !== '') {
    $address = format_valencia_address($purok, $barangay);
}

if ($purok === '' || $barangay === '' || !is_valencia_address_text($address)) {
    json_response(['valid' => false, 'message' => INVALID_VALENCIA_ADDRESS_MESSAGE], 422);
}

try {
    $pdo = pdo_connection();
    $statement = $pdo->prepare(
        'SELECT 1
         FROM puroks
         WHERE LOWER(barangay) = LOWER(:barangay)
           AND LOWER(purok) = LOWER(:purok)
         LIMIT 1'
    );
    $statement->execute([
        'barangay' => $barangay,
        'purok' => $purok,
    ]);

    if (!$statement->fetchColumn()) {
        json_response(['valid' => false, 'message' => INVALID_VALENCIA_ADDRESS_MESSAGE], 422);
    }

    json_response([
        'valid' => true,
        'address' => format_valencia_address($purok, $barangay),
    ]);
} catch (Throwable $exception) {
    json_response(['message' => 'Unable to validate address.'], 500);
}

