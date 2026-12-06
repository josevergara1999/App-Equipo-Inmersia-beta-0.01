-- Rotacion del codigo de la tarjeta NFC desde caja. Idempotente.
-- El codigo anterior sigue valiendo hasta nfc_prev_hasta (margen por si la escritura en la tarjeta se corta).
alter table loyalty_programs add column if not exists nfc_codigo_prev text;
alter table loyalty_programs add column if not exists nfc_prev_hasta timestamptz;
alter table loyalty_programs add column if not exists nfc_rotado_at timestamptz;
