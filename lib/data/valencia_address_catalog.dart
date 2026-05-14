const String valenciaAddressError =
    'Please select an address within Valencia City, Bukidnon only.';

const List<Map<String, Object>> _valenciaAddressEntries = [
  {
    'label': 'Bagontaas, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Bagontaas'],
  },
  {
    'label': 'Banlag, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Banlag'],
  },
  {
    'label': 'Barobo, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Barobo'],
  },
  {
    'label': 'Batangan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Batangan'],
  },
  {
    'label': 'Catumbalon, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Catumbalon'],
  },
  {
    'label': 'Colonia, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Colonia'],
  },
  {
    'label': 'Concepcion, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Concepcion'],
  },
  {
    'label': 'Dagat-kidavao, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Dagat Kidavao'],
  },
  {
    'label': 'Guinoyuran, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Guinoyuran'],
  },
  {
    'label': 'Kahaponan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Kahaponan'],
  },
  {
    'label': 'Laligan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Laligan'],
  },
  {
    'label': 'Lilingayon, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Lilingayon'],
  },
  {
    'label': 'Lourdes, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Lourdes'],
  },
  {
    'label': 'Lumbayao, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Lumbayao'],
  },
  {
    'label': 'Lumbo, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Lumbo'],
  },
  {
    'label': 'Lurugan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Lurogan'],
  },
  {
    'label': 'Maapag, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Maapag'],
  },
  {
    'label': 'Mabuhay, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Mabuhay'],
  },
  {
    'label': 'Mailag, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Mailag'],
  },
  {
    'label': 'Mt. Nebo, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Mt Nebo'],
  },
  {
    'label': 'Nabag-o, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Nabag o'],
  },
  {
    'label': 'Pinatilan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Pinatilan'],
  },
  {
    'label': 'Poblacion, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Poblacion'],
  },
  {
    'label': 'San Carlos, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['San Carlos'],
  },
  {
    'label': 'San Isidro, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['San Isidro'],
  },
  {
    'label': 'Sinabuagan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Sinabuagan'],
  },
  {
    'label': 'Sinayawan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Sinayawan'],
  },
  {
    'label': 'Sugod, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Sugod'],
  },
  {
    'label': 'Tongantongan, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Tongantongan'],
  },
  {
    'label': 'Tugaya, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Tugaya'],
  },
  {
    'label': 'Vintar, Valencia City, Bukidnon',
    'kind': 'barangay',
    'aliases': ['Vintar'],
  },
  {
    'label': 'Sayre Highway, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['Sayre Highway', 'Sayre Hwy'],
  },
  {
    'label': 'Andres Bonifacio Street, Poblacion, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['Andres Bonifacio Street', 'Bonifacio Street'],
  },
  {
    'label': 'G. Laviña Avenue, Poblacion, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['G. Laviña Avenue', 'Laviña Avenue'],
  },
  {
    'label': 'Guinoyuran Road, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['Guinoyuran Road'],
  },
  {
    'label': 'Mabini Street, Poblacion, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['Mabini Street', 'Mabini St'],
  },
  {
    'label': 'Pulangi Riverside Boulevard, Poblacion, Valencia City, Bukidnon',
    'kind': 'street',
    'aliases': ['Pulangi Riverside Boulevard', 'Pulangi Boulevard'],
  },
  {
    'label': 'Purok 3, Poblacion, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Purok 3'],
  },
  {
    'label': 'Purok 3-B, Poblacion, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Purok 3-B', 'Purok 3 B'],
  },
  {
    'label': 'Purok 5, Poblacion, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Purok 5'],
  },
  {
    'label': 'Purok 17A, Hagkol, Poblacion, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Purok 17A', 'Hagkol'],
  },
  {
    'label': 'Centro, Poblacion, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Centro'],
  },
  {
    'label': 'Upper Lumbo, Lumbo, Valencia City, Bukidnon',
    'kind': 'purok',
    'aliases': ['Upper Lumbo', 'Centro Lumbo'],
  },
  {
    'label': 'Valencia City Public Market, Poblacion, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Valencia City Public Market', 'Public Market'],
  },
  {
    'label': "Valencia Farmer's Market, Poblacion, Valencia City, Bukidnon",
    'kind': 'landmark',
    'aliases': ["Valencia Farmer's Market", 'Farmers Market'],
  },
  {
    'label': 'Valencia City Hall, Poblacion, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Valencia City Hall', 'City Hall'],
  },
  {
    'label':
        'Valencia Integrated Transport Terminal Complex, Bagontaas, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Valencia Integrated Transport Terminal Complex', 'VITTC'],
  },
  {
    'label': 'Robinsons Place Valencia, Bagontaas, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Robinsons Place Valencia', 'Robinsons Valencia'],
  },
  {
    'label': 'Toyota Valencia, Bagontaas, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Toyota Valencia'],
  },
  {
    'label':
        'San Agustin Institute of Technology, Poblacion, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['San Agustin Institute of Technology', 'SAIT'],
  },
  {
    'label': 'Valencia Colleges (Bukidnon), Poblacion, Valencia City, Bukidnon',
    'kind': 'landmark',
    'aliases': ['Valencia Colleges', 'Valencia Colleges (Bukidnon)'],
  },
];

const List<String> _outsideMarkers = [
  'Malaybalay City',
  'Cagayan de Oro City',
  'Davao City',
  'Quezon City',
  'Maramag',
  'Lantapan',
  'San Fernando',
  'Pangantucan',
  'Talakag',
];

String normalizeValenciaAddress(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _containsAny(String haystack, Iterable<String> needles) {
  for (final needle in needles) {
    if (needle.isNotEmpty && haystack.contains(needle)) {
      return true;
    }
  }
  return false;
}

bool _hasExactEntry(String normalized) {
  for (final entry in _valenciaAddressEntries) {
    final label = normalizeValenciaAddress(entry['label'] as String);
    if (label == normalized) return true;
    final aliases = (entry['aliases'] as List).cast<String>();
    if (aliases.map(normalizeValenciaAddress).contains(normalized)) return true;
  }
  return false;
}

List<String> _needlesFor(String kind) {
  final needles = <String>[];
  for (final entry in _valenciaAddressEntries) {
    if (entry['kind'] != kind) continue;
    needles.add(normalizeValenciaAddress(entry['label'] as String));
    needles.addAll(
      (entry['aliases'] as List).cast<String>().map(normalizeValenciaAddress),
    );
  }
  return needles.toSet().toList();
}

bool isAllowedValenciaAddress(String value) {
  final normalized = normalizeValenciaAddress(value);
  if (normalized.isEmpty) return false;

  final outsideNeedles = _outsideMarkers.map(normalizeValenciaAddress).toList();
  if (_containsAny(normalized, outsideNeedles)) return false;

  if (_hasExactEntry(normalized)) return true;

  final hasValenciaContext = _containsAny(normalized, const [
    'valencia city',
    'city of valencia',
    'valencia bukidnon',
    'valencia city bukidnon',
    'valencia',
    'bukidnon',
  ]);

  if (!hasValenciaContext) return false;

  return _containsAny(normalized, _needlesFor('barangay')) ||
      _containsAny(normalized, _needlesFor('street')) ||
      _containsAny(normalized, _needlesFor('purok')) ||
      _containsAny(normalized, _needlesFor('landmark'));
}

List<String> getValenciaAddressSuggestions(String query, {int limit = 10}) {
  final normalizedQuery = normalizeValenciaAddress(query);
  const kindOrder = {'barangay': 0, 'street': 1, 'purok': 2, 'landmark': 3};

  final matches =
      _valenciaAddressEntries
          .map((entry) {
            final haystack = normalizeValenciaAddress(
              [entry['label'], ...(entry['aliases'] as List)].join(' '),
            );
            if (normalizedQuery.isNotEmpty &&
                !haystack.contains(normalizedQuery)) {
              return null;
            }
            return {
              ...entry,
              'score':
                  normalizedQuery.isEmpty ||
                      haystack.startsWith(normalizedQuery)
                  ? 0
                  : 1,
            };
          })
          .whereType<Map<String, Object>>()
          .toList()
        ..sort((left, right) {
          final scoreComparison = (left['score'] as int).compareTo(
            right['score'] as int,
          );
          if (scoreComparison != 0) return scoreComparison;
          final kindComparison = (kindOrder[left['kind']] ?? 99).compareTo(
            kindOrder[right['kind']] ?? 99,
          );
          if (kindComparison != 0) return kindComparison;
          return (left['label'] as String).compareTo(right['label'] as String);
        });

  return matches.take(limit).map((entry) => entry['label'] as String).toList();
}

List<String> getValenciaAddressOptions() {
  return _valenciaAddressEntries
      .map((entry) => entry['label'] as String)
      .toList(growable: false);
}
