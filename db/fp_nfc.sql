-- Sello por NFC: codigo del local en el programa y clave de 4 digitos por socio.
-- Idempotente.
alter table loyalty_programs add column if not exists nfc_codigo text;
update loyalty_programs set nfc_codigo = substr(md5(random()::text || clock_timestamp()::text), 1, 12) where nfc_codigo is null;
alter table loyalty_members add column if not exists nfc_pin_hash text;
alter table loyalty_members add column if not exists nfc_pin_salt text;
alter table loyalty_members add column if not exists nfc_intentos int not null default 0;
alter table loyalty_members add column if not exists nfc_bloqueo timestamptz;
