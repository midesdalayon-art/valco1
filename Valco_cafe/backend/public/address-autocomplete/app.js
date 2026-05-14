const barangays = [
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

const invalidMessage = 'Please select a valid address within Valencia City, Bukidnon only.';

const form = document.querySelector('#addressForm');
const barangayInput = document.querySelector('#barangayInput');
const barangaySuggestions = document.querySelector('#barangaySuggestions');
const purokSelect = document.querySelector('#purokSelect');
const streetInput = document.querySelector('#streetInput');
const addressInput = document.querySelector('#addressInput');
const addressSuggestions = document.querySelector('#addressSuggestions');
const message = document.querySelector('#message');

let addressAbortController = null;

function normalize(value) {
  return String(value || '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function isValenciaAddress(value) {
  const normalized = normalize(value);
  const outside = [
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

  return normalized.includes('valencia city')
    && normalized.includes('bukidnon')
    && !outside.some((marker) => normalized.includes(normalize(marker)));
}

function setMessage(text, success = false) {
  message.textContent = text;
  message.classList.toggle('success', success);
}

function showDropdown(dropdown, items, onSelect) {
  dropdown.innerHTML = '';
  if (!items.length) {
    dropdown.hidden = true;
    return;
  }

  for (const item of items) {
    const button = document.createElement('button');
    button.type = 'button';
    button.innerHTML = `
      <span class="suggestion-title">${item.title}</span>
      ${item.meta ? `<span class="suggestion-meta">${item.meta}</span>` : ''}
    `;
    button.addEventListener('mousedown', (event) => {
      event.preventDefault();
      onSelect(item);
      dropdown.hidden = true;
    });
    dropdown.appendChild(button);
  }

  dropdown.hidden = false;
}

function composeAddress() {
  const purok = purokSelect.value.trim();
  const barangay = barangayInput.value.trim();
  const street = streetInput.value.trim();
  const parts = [purok, street, barangay, 'Valencia City', 'Bukidnon']
    .filter(Boolean);
  addressInput.value = parts.join(', ');
}

async function fetchJson(url, options = {}) {
  const response = await fetch(url, {
    headers: { Accept: 'application/json', ...(options.headers || {}) },
    ...options,
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(payload.message || invalidMessage);
  }
  return payload;
}

async function loadPuroks(barangay) {
  purokSelect.disabled = true;
  purokSelect.innerHTML = '<option value="">Loading puroks...</option>';

  const payload = await fetchJson(`./api/puroks.php?barangay=${encodeURIComponent(barangay)}`);
  const puroks = payload.data || [];

  purokSelect.innerHTML = '<option value="">Select purok</option>';
  for (const purok of puroks) {
    const option = document.createElement('option');
    option.value = purok;
    option.textContent = purok;
    purokSelect.appendChild(option);
  }

  purokSelect.disabled = puroks.length === 0;
}

function filterBarangays() {
  const query = normalize(barangayInput.value);
  const matches = barangays
    .filter((barangay) => normalize(barangay).includes(query))
    .slice(0, 10)
    .map((barangay) => ({
      title: barangay,
      meta: 'Barangay, Valencia City, Bukidnon',
      value: barangay,
    }));

  showDropdown(barangaySuggestions, matches, async (item) => {
    barangayInput.value = item.value;
    await loadPuroks(item.value);
    composeAddress();
  });
}

async function loadAddressSuggestions() {
  const query = addressInput.value.trim();
  const barangay = barangayInput.value.trim();

  if (addressAbortController) {
    addressAbortController.abort();
  }

  if (query.length < 2 && barangay.length < 2) {
    addressSuggestions.hidden = true;
    return;
  }

  addressAbortController = new AbortController();
  const url = new URL('./api/autocomplete.php', window.location.href);
  url.searchParams.set('q', query);
  url.searchParams.set('barangay', barangay);

  try {
    const payload = await fetchJson(url.toString(), {
      signal: addressAbortController.signal,
    });
    const items = (payload.data || []).map((entry) => ({
      title: entry.address,
      meta: [entry.purok, entry.barangay, entry.source].filter(Boolean).join(' · '),
      value: entry,
    }));

    showDropdown(addressSuggestions, items, async (item) => {
      const entry = item.value;
      if (entry.barangay) {
        barangayInput.value = entry.barangay;
        await loadPuroks(entry.barangay);
      }
      if (entry.purok) {
        purokSelect.value = entry.purok;
      }
      addressInput.value = entry.address;
    });
  } catch (error) {
    if (error.name !== 'AbortError') {
      addressSuggestions.hidden = true;
    }
  }
}

function debounce(callback, delay = 250) {
  let timer = null;
  return (...args) => {
    window.clearTimeout(timer);
    timer = window.setTimeout(() => callback(...args), delay);
  };
}

barangayInput.addEventListener('input', () => {
  filterBarangays();
  purokSelect.disabled = true;
  purokSelect.innerHTML = '<option value="">Select barangay first</option>';
});

barangayInput.addEventListener('blur', () => {
  window.setTimeout(() => {
    barangaySuggestions.hidden = true;
  }, 150);
});

barangayInput.addEventListener('change', async () => {
  if (barangays.map(normalize).includes(normalize(barangayInput.value))) {
    await loadPuroks(barangayInput.value);
  }
});

purokSelect.addEventListener('change', composeAddress);
streetInput.addEventListener('input', composeAddress);
addressInput.addEventListener('input', debounce(loadAddressSuggestions));

addressInput.addEventListener('blur', () => {
  window.setTimeout(() => {
    addressSuggestions.hidden = true;
  }, 150);
});

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  setMessage('');

  const purok = purokSelect.value.trim();
  const barangay = barangayInput.value.trim();
  const address = addressInput.value.trim();

  if (!purok || !barangay || !isValenciaAddress(address)) {
    setMessage(invalidMessage);
    return;
  }

  try {
    const payload = await fetchJson('./api/validate.php', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ purok, barangay, address }),
    });

    setMessage(`Valid address: ${payload.address}`, true);
  } catch (error) {
    setMessage(error.message || invalidMessage);
  }
});
