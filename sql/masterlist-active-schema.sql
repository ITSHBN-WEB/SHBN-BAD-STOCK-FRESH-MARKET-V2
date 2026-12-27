-- =====================================================================
-- DRS - Deactivate a masterlist code (Admin > Fresh Market / Goods)
-- Run ONCE in Supabase > SQL Editor, BEFORE publishing the new app files.
-- Safe to re-run.
--
-- active = true  : normal item (default, all existing rows)
-- active = false : item is hidden from New Entry scanning and lookups.
--                  Existing records keep their data. An admin can
--                  Reactivate it any time.
-- =====================================================================
alter table masterlist       add column if not exists active boolean not null default true;
alter table goods_masterlist add column if not exists active boolean not null default true;
