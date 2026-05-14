<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Mailgun, Postmark, AWS and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'google' => [
        'client_id' => env('GOOGLE_CLIENT_ID'),
    ],

    'facebook' => [
        'client_id' => env('FACEBOOK_APP_ID'),
        'client_secret' => env('FACEBOOK_APP_SECRET'),
    ],

    'delivery' => [
        'origin_address' => env(
            'VALCO_DELIVERY_ORIGIN_ADDRESS',
            'Andres Bonifacio Street, Poblacion, Valencia City, 8709 Bukidnon, Philippines'
        ),
        'origin_map_url' => env('VALCO_DELIVERY_ORIGIN_MAP_URL', 'https://maps.apple/p/GAzjBS7vI8_Etp'),
        'origin_latitude' => env('VALCO_DELIVERY_ORIGIN_LATITUDE', 7.9067379),
        'origin_longitude' => env('VALCO_DELIVERY_ORIGIN_LONGITUDE', 125.091239),
        'rate_per_km' => env('VALCO_DELIVERY_RATE_PER_KM', 20),
        'country_code' => env('VALCO_DELIVERY_COUNTRY_CODE', 'ph'),
        'geocoder_base_url' => env('VALCO_DELIVERY_GEOCODER_BASE_URL', 'https://nominatim.openstreetmap.org'),
    ],

    'paymongo' => [
        'base_url' => env('PAYMONGO_BASE_URL', 'https://api.paymongo.com'),
        'public_key' => env('PAYMONGO_PUBLIC_KEY'),
        'secret_key' => env('PAYMONGO_SECRET_KEY'),
        'return_url' => env('PAYMONGO_RETURN_URL'),
        'success_url' => env('PAYMONGO_SUCCESS_URL'),
        'cancel_url' => env('PAYMONGO_CANCEL_URL'),
        'webhook_secret' => env('PAYMONGO_WEBHOOK_SECRET'),
        'checkout_payment_method_types' => array_values(array_filter(array_map(
            'trim',
            explode(',', env('PAYMONGO_CHECKOUT_PAYMENT_METHOD_TYPES', 'gcash'))
        ))),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
