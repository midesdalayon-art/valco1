<?php

declare(strict_types=1);

require __DIR__ . '/config.php';

$barangay = clean_query_param('barangay');
if ($barangay === '') {
    json_response(['data' => []]);
}

try {
    $pdo = pdo_connection();
    $statement = $pdo->prepare(
        'SELECT purok
         FROM puroks
         WHERE LOWER(barangay) = LOWER(:barangay)
         ORDER BY purok ASC'
    );
    $statement->execute(['barangay' => $barangay]);

    json_response([
        'data' => array_column($statement->fetchAll(), 'purok'),
    ]);
} catch (Throwable $exception) {
    json_response([
        'message' => 'Unable to load puroks.',
    ], 500);
}

