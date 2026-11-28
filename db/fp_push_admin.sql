-- Avisos push al celular del administrador (p. ej. cuando se canjea un premio). Solo crea una tabla nueva.
create table if not exists fp_push_admin (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references loyalty_programs(id) on delete cascade,
  endpoint text not null unique,
  p256dh text not null,
  auth text not null,
  ua text,
  created_at timestamptz not null default now()
);
create index if not exists fp_push_admin_prog on fp_push_admin(program_id);
alter table fp_push_admin enable row level security;
