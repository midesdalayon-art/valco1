<?php

namespace App\Support;

final class ValenciaAddressCatalog
{
    public const INVALID_MESSAGE = 'Please select an address within Valencia City, Bukidnon only.';

    /**
     * @return array<int, array{label: string, kind: string, aliases: array<int, string>}>
     */
    public static function suggestions(string $query = '', int $limit = 12): array
    {
        $needle = self::normalize($query);
        $entries = self::entries();

        if ($needle === '') {
            return array_slice($entries, 0, $limit);
        }

        $matches = [];

        foreach ($entries as $entry) {
            $haystack = self::normalize(implode(' ', array_merge([$entry['label']], $entry['aliases'])));
            if (! str_contains($haystack, $needle)) {
                continue;
            }

            $score = str_starts_with($haystack, $needle) ? 0 : 1;
            $matches[] = [$score, $entry];
        }

        usort($matches, static function (array $left, array $right): int {
            [$leftScore, $leftEntry] = $left;
            [$rightScore, $rightEntry] = $right;
            $kindOrder = ['barangay' => 0, 'street' => 1, 'purok' => 2, 'landmark' => 3];

            return $leftScore <=> $rightScore
                ?: ($kindOrder[$leftEntry['kind']] ?? 99) <=> ($kindOrder[$rightEntry['kind']] ?? 99)
                ?: strcasecmp($leftEntry['label'], $rightEntry['label']);
        });

        return array_slice(array_map(static fn (array $match): array => $match[1], $matches), 0, $limit);
    }

    public static function isAllowedAddress(string $address): bool
    {
        $normalized = self::normalize($address);
        if ($normalized === '') {
            return false;
        }

        if (self::containsAny($normalized, self::outsideMarkers())) {
            return false;
        }

        if (self::containsExactEntry($normalized)) {
            return true;
        }

        $hasCityContext = self::containsAny($normalized, [
            'valencia city',
            'city of valencia',
            'valencia bukidnon',
            'valencia city bukidnon',
            'valencia',
            'bukidnon',
        ]);

        if (! $hasCityContext) {
            return false;
        }

        return self::containsAny($normalized, self::barangayNeedles())
            || self::containsAny($normalized, self::streetNeedles())
            || self::containsAny($normalized, self::purokNeedles())
            || self::containsAny($normalized, self::landmarkNeedles());
    }

    /**
     * @return array<int, array{label: string, kind: string, aliases: array<int, string>}>
     */
    private static function entries(): array
    {
        $barangays = [
            'Bagontaas',
            'Banlag',
            'Barobo',
            'Batangan',
            'Catumbalon',
            'Colonia',
            'Concepcion',
            'Dagat-kidavao',
            'Guinoyuran',
            'Kahaponan',
            'Laligan',
            'Lilingayon',
            'Lourdes',
            'Lumbayao',
            'Lumbo',
            'Lurugan',
            'Maapag',
            'Mabuhay',
            'Mailag',
            'Mt. Nebo',
            'Nabag-o',
            'Pinatilan',
            'Poblacion',
            'San Carlos',
            'San Isidro',
            'Sinabuagan',
            'Sinayawan',
            'Sugod',
            'Tongantongan',
            'Tugaya',
            'Vintar',
        ];

        $barangayEntries = array_map(static function (string $barangay): array {
            return [
                'label' => "{$barangay}, Valencia City, Bukidnon",
                'kind' => 'barangay',
                'aliases' => self::barangayAliases($barangay),
            ];
        }, $barangays);

        $streetEntries = [
            [
                'label' => 'Sayre Highway, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['Sayre Highway', 'Sayre Hwy'],
            ],
            [
                'label' => 'Andres Bonifacio Street, Poblacion, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['Andres Bonifacio Street', 'Bonifacio Street', 'Andres Bonifacio'],
            ],
            [
                'label' => 'G. Laviña Avenue, Poblacion, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['G. Laviña Avenue', 'Laviña Avenue', 'Laviña Ave'],
            ],
            [
                'label' => 'Guinoyuran Road, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['Guinoyuran Road', 'Guinoyuran Rd'],
            ],
            [
                'label' => 'Mabini Street, Poblacion, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['Mabini Street', 'Mabini St'],
            ],
            [
                'label' => 'Pulangi Riverside Boulevard, Poblacion, Valencia City, Bukidnon',
                'kind' => 'street',
                'aliases' => ['Pulangi Riverside Boulevard', 'Pulangi Boulevard'],
            ],
        ];

        $purokEntries = [
            [
                'label' => 'Purok 3, Poblacion, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Purok 3'],
            ],
            [
                'label' => 'Purok 3-B, Poblacion, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Purok 3-B', 'Purok 3 B'],
            ],
            [
                'label' => 'Purok 5, Poblacion, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Purok 5'],
            ],
            [
                'label' => 'Purok 17A, Hagkol, Poblacion, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Purok 17A', 'Purok 17-A', 'Hagkol'],
            ],
            [
                'label' => 'Centro, Poblacion, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Centro'],
            ],
            [
                'label' => 'Upper Lumbo, Lumbo, Valencia City, Bukidnon',
                'kind' => 'purok',
                'aliases' => ['Upper Lumbo', 'Centro Lumbo'],
            ],
        ];

        $landmarkEntries = [
            [
                'label' => 'Valencia City Public Market, Poblacion, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Valencia City Public Market', 'Public Market'],
            ],
            [
                'label' => "Valencia Farmer's Market, Poblacion, Valencia City, Bukidnon",
                'kind' => 'landmark',
                'aliases' => ["Valencia Farmer's Market", "Farmer's Market"],
            ],
            [
                'label' => 'Valencia City Hall, Poblacion, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Valencia City Hall', 'City Hall'],
            ],
            [
                'label' => 'Valencia Integrated Transport Terminal Complex, Bagontaas, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Valencia Integrated Transport Terminal Complex', 'VITTC', 'Valencia Terminal'],
            ],
            [
                'label' => 'Robinsons Place Valencia, Bagontaas, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Robinsons Place Valencia', 'Robinsons Valencia'],
            ],
            [
                'label' => 'Toyota Valencia, Bagontaas, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Toyota Valencia'],
            ],
            [
                'label' => 'San Agustin Institute of Technology, Poblacion, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['San Agustin Institute of Technology', 'SAIT'],
            ],
            [
                'label' => 'Valencia Colleges (Bukidnon), Poblacion, Valencia City, Bukidnon',
                'kind' => 'landmark',
                'aliases' => ['Valencia Colleges (Bukidnon)', 'Valencia Colleges'],
            ],
        ];

        $entries = array_merge($barangayEntries, $streetEntries, $purokEntries, $landmarkEntries);

        usort($entries, static function (array $left, array $right): int {
            $kindOrder = ['barangay' => 0, 'street' => 1, 'purok' => 2, 'landmark' => 3];

            return ($kindOrder[$left['kind']] ?? 99) <=> ($kindOrder[$right['kind']] ?? 99)
                ?: strcasecmp($left['label'], $right['label']);
        });

        return $entries;
    }

    /**
     * @return array<int, string>
     */
    private static function barangayNeedles(): array
    {
        return self::entryNeedles('barangay');
    }

    /**
     * @return array<int, string>
     */
    private static function streetNeedles(): array
    {
        return self::entryNeedles('street');
    }

    /**
     * @return array<int, string>
     */
    private static function purokNeedles(): array
    {
        return self::entryNeedles('purok');
    }

    /**
     * @return array<int, string>
     */
    private static function landmarkNeedles(): array
    {
        return self::entryNeedles('landmark');
    }

    /**
     * @return array<int, string>
     */
    private static function entryNeedles(string $kind): array
    {
        $needles = [];

        foreach (self::entries() as $entry) {
            if ($entry['kind'] !== $kind) {
                continue;
            }

            $needles[] = self::normalize($entry['label']);
            foreach ($entry['aliases'] as $alias) {
                $needles[] = self::normalize($alias);
            }
        }

        return array_values(array_unique(array_filter($needles)));
    }

    /**
     * @return array<int, string>
     */
    private static function barangayAliases(string $barangay): array
    {
        return match ($barangay) {
            'Dagat-kidavao' => ['Dagat Kidavao', 'Dagat Kidaviao'],
            'Lurugan' => ['Lurogan'],
            'Mt. Nebo' => ['Mt Nebo', 'Mt Nebo'],
            'Nabag-o' => ['Nabag o', 'Nabago'],
            default => [$barangay],
        };
    }

    /**
     * @return array<int, string>
     */
    private static function outsideMarkers(): array
    {
        return array_map(
            static fn (string $marker): string => self::normalize($marker),
            [
                'Malaybalay City',
                'Cagayan de Oro City',
                'Davao City',
                'Quezon City',
                'Maramag',
                'Lantapan',
                'San Fernando',
                'Pangantucan',
                'Talakag',
            ],
        );
    }

    private static function containsExactEntry(string $normalized): bool
    {
        foreach (self::entries() as $entry) {
            if (self::normalize($entry['label']) === $normalized) {
                return true;
            }

            foreach ($entry['aliases'] as $alias) {
                if (self::normalize($alias) === $normalized) {
                    return true;
                }
            }
        }

        return false;
    }

    /**
     * @param array<int, string> $needles
     */
    private static function containsAny(string $haystack, array $needles): bool
    {
        foreach ($needles as $needle) {
            if ($needle !== '' && str_contains($haystack, $needle)) {
                return true;
            }
        }

        return false;
    }

    private static function normalize(string $value): string
    {
        $normalized = mb_strtolower(trim($value));
        $normalized = preg_replace('/[^a-z0-9]+/u', ' ', $normalized) ?: $normalized;

        return trim(preg_replace('/\s+/', ' ', $normalized) ?: $normalized);
    }
}
