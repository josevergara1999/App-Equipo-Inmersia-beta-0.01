-- Socios que se saltan el mínimo de horas entre sellos (pruebas del dueño). Idempotente.
alter table loyalty_members add column if not exists sin_espera boolean not null default false;

create or replace function fp_sellar(p_member uuid, p_cashier uuid, p_idem text)
returns jsonb language plpgsql as $$
declare
  m loyalty_members%rowtype;
  p loyalty_programs%rowtype;
  nuevo int;
  espera interval;
begin
  select * into m from loyalty_members where id = p_member for update;
  if not found then return jsonb_build_object('ok', false, 'motivo', 'no_existe'); end if;
  select * into p from loyalty_programs where id = m.program_id;
  if not p.activo then return jsonb_build_object('ok', false, 'motivo', 'pausado'); end if;

  if p_idem is not null and exists (select 1 from loyalty_events where idem_key = p_idem) then
    return jsonb_build_object('ok', true, 'repetido', true, 'saldo', m.saldo, 'meta', p.meta, 'listo', m.saldo >= p.meta);
  end if;

  if m.saldo >= p.meta then
    return jsonb_build_object('ok', false, 'motivo', 'tarjeta_completa', 'saldo', m.saldo, 'meta', p.meta);
  end if;

  if m.ultimo_sello is not null and not m.sin_espera then
    espera := (m.ultimo_sello + make_interval(hours => p.min_horas)) - now();
    if espera > interval '0' then
      return jsonb_build_object('ok', false, 'motivo', 'muy_pronto',
        'faltan_min', ceil(extract(epoch from espera) / 60)::int, 'saldo', m.saldo, 'meta', p.meta);
    end if;
  end if;

  nuevo := m.saldo + 1;
  insert into loyalty_events (member_id, tipo, cantidad, saldo_despues, operador, cashier_id, idem_key)
    values (m.id, 'sello', 1, nuevo, 'caja', p_cashier, p_idem);
  update loyalty_members
     set saldo = nuevo, ultimo_sello = now(), ultima_visita = now()
   where id = m.id;
  return jsonb_build_object('ok', true, 'repetido', false, 'saldo', nuevo, 'meta', p.meta,
                            'listo', nuevo >= p.meta, 'socio', m.nombre);
end $$;

update loyalty_members set sin_espera = true where id = '6ed6dff3-5339-4d1e-93b9-1ec0d74adf94';
