-- Tope: no sumar sello con la tarjeta completa. Idempotente (create or replace).
-- Suma UN sello. Devuelve json: {ok, motivo?, saldo, meta, listo, faltan_horas?}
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

  -- Reintento del mismo toque: devuelve lo que ya pasó, no suma otra vez.
  if p_idem is not null and exists (select 1 from loyalty_events where idem_key = p_idem) then
    return jsonb_build_object('ok', true, 'repetido', true, 'saldo', m.saldo, 'meta', p.meta, 'listo', m.saldo >= p.meta);
  end if;

  -- Tarjeta completa: primero se canjea el premio (si no, quedaba "9 de 8").
  if m.saldo >= p.meta then
    return jsonb_build_object('ok', false, 'motivo', 'tarjeta_completa', 'saldo', m.saldo, 'meta', p.meta);
  end if;

  if m.ultimo_sello is not null then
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
