-- Menghapus fitur Kebun (farm) dan Peringkat (leaderboard) sepenuhnya.
-- Trigger dihapus lebih dulu agar absensi tetap berjalan tanpa tabel farm.

drop trigger if exists farm_grant_attendance on public.attendance;

drop function if exists public.app_farm_steal(text, uuid, int);
drop function if exists public.app_farm_targets(text);
drop function if exists public.app_farm_boost(text, int, text);
drop function if exists public.app_farm_harvest(text, int);
drop function if exists public.app_farm_plant(text, int, text);
drop function if exists public.app_farm_state(text);
drop function if exists public.app_leaderboard(text, text);
drop function if exists public.farm_grant_from_attendance();
drop function if exists public.farm_steal_points(int);
drop function if exists public.farm_state_json(uuid);
drop function if exists public.farm_ensure_user(uuid);
drop function if exists public.farm_plot_count(int);
drop function if exists public.farm_next_level_xp(int);
drop function if exists public.farm_level_xp(int);
drop function if exists public.farm_level_for_xp(int);

drop table if exists public.farm_steals cascade;
drop table if exists public.farm_harvests cascade;
drop table if exists public.farm_grants cascade;
drop table if exists public.farm_plots cascade;
drop table if exists public.farm_profiles cascade;
drop table if exists public.farm_seeds cascade;

notify pgrst, 'reload schema';
