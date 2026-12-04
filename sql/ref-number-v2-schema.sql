-- =====================================================================
-- DRS - Shorter Reference Number (v2)
-- Run ONCE in Supabase > SQL Editor. Safe to re-run.
-- Requires ref-number-schema.sql to have been run before (it already was).
--
-- New format = plant + MMYY + 3-digit sequence
--   e.g. 10081226016  (1008 / 1226 = Dec 2026 / 016)
-- One sequence per outlet per month, shared by Fresh Market AND Goods.
-- Restarts at 001 on the 1st of each month (Malaysia time).
-- Safeguard: after 999 the next number is 1001, then 1002, ...
--   e.g. 100812261001
-- Existing pending / completed / deleted records keep their old ref_no.
-- Only new entries created after this script runs use the new format.
-- =====================================================================

-- The shared counter lives in the existing drs_ref_counter table under the
-- disposal key 'ALL'. The old per-disposal rows ('01' / '02') are left alone.
create or replace function drs_next_ref(p_plant text, p_disposal text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ym  text := to_char(now() at time zone 'Asia/Kuala_Lumpur', 'MMYY');
  v_seq int;
  v_out int;
begin
  if p_plant !~ '^[0-9]{4}$' then
    raise exception 'Unknown outlet %', p_plant;
  end if;
  if p_disposal not in ('01', '02') then
    raise exception 'Unknown disposal id %', p_disposal;
  end if;

  -- Atomic upsert: two devices submitting at once never get the same number.
  insert into drs_ref_counter (plant, ym, disposal, last_seq)
  values (p_plant, v_ym, 'ALL', 1)
  on conflict (plant, ym, disposal)
  do update set last_seq = drs_ref_counter.last_seq + 1
  returning last_seq into v_seq;

  -- 1..999 -> 001..999 ; 1000+ -> 1001, 1002, ...
  v_out := case when v_seq <= 999 then v_seq else v_seq + 1 end;

  return p_plant || v_ym || case when v_out <= 999 then lpad(v_out::text, 3, '0') else v_out::text end;
end $$;

revoke all on function drs_next_ref(text, text) from public;
grant execute on function drs_next_ref(text, text) to anon, authenticated;
