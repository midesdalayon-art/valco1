CREATE TABLE IF NOT EXISTS puroks (
    id SERIAL PRIMARY KEY,
    barangay VARCHAR(100) NOT NULL,
    purok VARCHAR(100) NOT NULL,
    UNIQUE (barangay, purok)
);

CREATE INDEX IF NOT EXISTS idx_puroks_barangay_purok
    ON puroks (LOWER(barangay), LOWER(purok));

INSERT INTO puroks (barangay, purok) VALUES
    ('Poblacion', 'Purok 1'),
    ('Poblacion', 'Purok 2'),
    ('Poblacion', 'Purok 3'),
    ('Poblacion', 'Purok 3-B'),
    ('Poblacion', 'Purok 5'),
    ('Poblacion', 'Purok 17A'),
    ('Poblacion', 'Purok Centro'),
    ('Bagontaas', 'Purok 1'),
    ('Bagontaas', 'Purok 2'),
    ('Bagontaas', 'Purok Riverside'),
    ('Bagontaas', 'Purok Terminal'),
    ('Lumbo', 'Purok 1'),
    ('Lumbo', 'Purok 5'),
    ('Lumbo', 'Upper Lumbo'),
    ('Mailag', 'Purok 1'),
    ('Mailag', 'Purok 2'),
    ('San Carlos', 'Purok 1'),
    ('San Isidro', 'Purok 1'),
    ('Lurugan', 'Purok 1'),
    ('Mabuhay', 'Purok 1')
ON CONFLICT (barangay, purok) DO NOTHING;
