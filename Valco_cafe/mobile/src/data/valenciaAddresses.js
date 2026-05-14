const INVALID_ADDRESS_MESSAGE = 'Please select an address within Valencia City, Bukidnon only.';

const addressEntries = [
  { label: 'Bagontaas, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Bagontaas'] },
  { label: 'Banlag, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Banlag'] },
  { label: 'Barobo, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Barobo'] },
  { label: 'Batangan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Batangan'] },
  { label: 'Catumbalon, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Catumbalon'] },
  { label: 'Colonia, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Colonia'] },
  { label: 'Concepcion, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Concepcion'] },
  { label: 'Dagat-kidavao, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Dagat Kidavao'] },
  { label: 'Guinoyuran, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Guinoyuran'] },
  { label: 'Kahaponan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Kahaponan'] },
  { label: 'Laligan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Laligan'] },
  { label: 'Lilingayon, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Lilingayon'] },
  { label: 'Lourdes, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Lourdes'] },
  { label: 'Lumbayao, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Lumbayao'] },
  { label: 'Lumbo, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Lumbo'] },
  { label: 'Lurugan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Lurogan'] },
  { label: 'Maapag, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Maapag'] },
  { label: 'Mabuhay, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Mabuhay'] },
  { label: 'Mailag, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Mailag'] },
  { label: 'Mt. Nebo, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Mt Nebo'] },
  { label: 'Nabag-o, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Nabag o'] },
  { label: 'Pinatilan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Pinatilan'] },
  { label: 'Poblacion, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Poblacion'] },
  { label: 'San Carlos, Valencia City, Bukidnon', kind: 'barangay', aliases: ['San Carlos'] },
  { label: 'San Isidro, Valencia City, Bukidnon', kind: 'barangay', aliases: ['San Isidro'] },
  { label: 'Sinabuagan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Sinabuagan'] },
  { label: 'Sinayawan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Sinayawan'] },
  { label: 'Sugod, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Sugod'] },
  { label: 'Tongantongan, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Tongantongan'] },
  { label: 'Tugaya, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Tugaya'] },
  { label: 'Vintar, Valencia City, Bukidnon', kind: 'barangay', aliases: ['Vintar'] },
  { label: 'Sayre Highway, Valencia City, Bukidnon', kind: 'street', aliases: ['Sayre Highway', 'Sayre Hwy'] },
  { label: 'Andres Bonifacio Street, Poblacion, Valencia City, Bukidnon', kind: 'street', aliases: ['Andres Bonifacio Street', 'Bonifacio Street'] },
  { label: 'G. Laviña Avenue, Poblacion, Valencia City, Bukidnon', kind: 'street', aliases: ['G. Laviña Avenue', 'Laviña Avenue'] },
  { label: 'Guinoyuran Road, Valencia City, Bukidnon', kind: 'street', aliases: ['Guinoyuran Road'] },
  { label: 'Mabini Street, Poblacion, Valencia City, Bukidnon', kind: 'street', aliases: ['Mabini Street', 'Mabini St'] },
  { label: 'Pulangi Riverside Boulevard, Poblacion, Valencia City, Bukidnon', kind: 'street', aliases: ['Pulangi Riverside Boulevard', 'Pulangi Boulevard'] },
  { label: 'Purok 3, Poblacion, Valencia City, Bukidnon', kind: 'purok', aliases: ['Purok 3'] },
  { label: 'Purok 3-B, Poblacion, Valencia City, Bukidnon', kind: 'purok', aliases: ['Purok 3-B', 'Purok 3 B'] },
  { label: 'Purok 5, Poblacion, Valencia City, Bukidnon', kind: 'purok', aliases: ['Purok 5'] },
  { label: 'Purok 17A, Hagkol, Poblacion, Valencia City, Bukidnon', kind: 'purok', aliases: ['Purok 17A', 'Hagkol'] },
  { label: 'Centro, Poblacion, Valencia City, Bukidnon', kind: 'purok', aliases: ['Centro'] },
  { label: 'Upper Lumbo, Lumbo, Valencia City, Bukidnon', kind: 'purok', aliases: ['Upper Lumbo', 'Centro Lumbo'] },
  { label: 'Valencia City Public Market, Poblacion, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Valencia City Public Market', 'Public Market'] },
  { label: "Valencia Farmer's Market, Poblacion, Valencia City, Bukidnon", kind: 'landmark', aliases: ["Valencia Farmer's Market", 'Farmers Market'] },
  { label: 'Valencia City Hall, Poblacion, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Valencia City Hall', 'City Hall'] },
  { label: 'Valencia Integrated Transport Terminal Complex, Bagontaas, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Valencia Integrated Transport Terminal Complex', 'VITTC'] },
  { label: 'Robinsons Place Valencia, Bagontaas, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Robinsons Place Valencia', 'Robinsons Valencia'] },
  { label: 'Toyota Valencia, Bagontaas, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Toyota Valencia'] },
  { label: 'San Agustin Institute of Technology, Poblacion, Valencia City, Bukidnon', kind: 'landmark', aliases: ['San Agustin Institute of Technology', 'SAIT'] },
  { label: 'Valencia Colleges (Bukidnon), Poblacion, Valencia City, Bukidnon', kind: 'landmark', aliases: ['Valencia Colleges', 'Valencia Colleges (Bukidnon)'] },
];

const outsideMarkers = [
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

export function normalizeValenciaAddress(value = '') {
  return String(value)
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function containsAny(haystack, needles) {
  return needles.some((needle) => needle && haystack.includes(needle));
}

function needlesFor(kind) {
  return addressEntries
    .filter((entry) => entry.kind === kind)
    .flatMap((entry) => [entry.label, ...(entry.aliases || [])])
    .map(normalizeValenciaAddress);
}

function hasExactEntry(normalized) {
  return addressEntries.some((entry) => {
    if (normalizeValenciaAddress(entry.label) === normalized) {
      return true;
    }
    return (entry.aliases || []).some((alias) => normalizeValenciaAddress(alias) === normalized);
  });
}

export function isAllowedValenciaAddress(value) {
  const normalized = normalizeValenciaAddress(value);
  if (!normalized) return false;

  const outsideNeedles = outsideMarkers.map(normalizeValenciaAddress);
  if (containsAny(normalized, outsideNeedles)) {
    return false;
  }

  if (hasExactEntry(normalized)) {
    return true;
  }

  const hasValenciaContext = containsAny(normalized, [
    'valencia city',
    'city of valencia',
    'valencia bukidnon',
    'valencia city bukidnon',
    'valencia',
    'bukidnon',
  ]);

  if (!hasValenciaContext) {
    return false;
  }

  return containsAny(normalized, needlesFor('barangay'))
    || containsAny(normalized, needlesFor('street'))
    || containsAny(normalized, needlesFor('purok'))
    || containsAny(normalized, needlesFor('landmark'));
}

export function getValenciaAddressSuggestions(query = '', limit = 10) {
  const normalizedQuery = normalizeValenciaAddress(query);
  const kindOrder = { barangay: 0, street: 1, purok: 2, landmark: 3 };

  const scored = addressEntries
    .map((entry) => {
      const haystack = normalizeValenciaAddress([entry.label, ...(entry.aliases || [])].join(' '));
      if (normalizedQuery && !haystack.includes(normalizedQuery)) {
        return null;
      }

      return {
        ...entry,
        score: !normalizedQuery || haystack.startsWith(normalizedQuery) ? 0 : 1,
      };
    })
    .filter(Boolean)
    .sort((left, right) => {
      if (left.score !== right.score) return left.score - right.score;
      if (kindOrder[left.kind] !== kindOrder[right.kind]) {
        return kindOrder[left.kind] - kindOrder[right.kind];
      }
      return left.label.localeCompare(right.label);
    });

  return scored.slice(0, limit).map(({ score, ...entry }) => entry);
}

export const VALENCIA_ADDRESS_ERROR = INVALID_ADDRESS_MESSAGE;
