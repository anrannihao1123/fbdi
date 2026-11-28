-- Run in a new dedicated Supabase project, in SQL Editor.
begin;
create schema if not exists fbdi_private;
revoke all on schema fbdi_private from public, anon, authenticated;
grant usage on schema fbdi_private to anon, authenticated;
create table if not exists fbdi_private.fbdi_results (
 token text primary key check (token ~ '^[a-f0-9]{32}$'),
 s1 smallint not null check (s1 between 0 and 24),
 s2 smallint not null check (s2 between 0 and 24),
 s3 smallint not null check (s3 between 0 and 24),
 s4 smallint not null check (s4 between 0 and 24)
);
create table if not exists fbdi_private.fbdi_admins (
 user_id uuid primary key references auth.users(id) on delete cascade
);
alter table fbdi_private.fbdi_results enable row level security;
alter table fbdi_private.fbdi_admins enable row level security;
revoke all on fbdi_private.fbdi_results, fbdi_private.fbdi_admins from public, anon, authenticated;
create or replace function fbdi_private.fbdi_submit(p_token text,p_totals integer[])
returns void language plpgsql security definer set search_path = '' as $$
begin
 if p_token is null or p_token !~ '^[a-f0-9]{32}$' or
    array_ndims(p_totals) is distinct from 1 or array_length(p_totals,1) is distinct from 4 or
    array_lower(p_totals,1) is distinct from 1 or
    exists(select 1 from unnest(p_totals) v where v is null or v not between 0 and 24)
 then raise exception 'Invalid submission'; end if;
 insert into fbdi_private.fbdi_results(token,s1,s2,s3,s4)
 values(p_token,p_totals[1],p_totals[2],p_totals[3],p_totals[4])
 on conflict(token) do update set s1=excluded.s1,s2=excluded.s2,s3=excluded.s3,s4=excluded.s4;
end; $$;
create or replace function fbdi_private.fbdi_withdraw(p_token text)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if p_token is null or p_token !~ '^[a-f0-9]{32}$' then raise exception 'Invalid token'; end if;
 delete from fbdi_private.fbdi_results where token=p_token;
end; $$;
create or replace function fbdi_private.fbdi_summary()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare n integer; counts jsonb; means jsonb;
begin
 if auth.uid() is null or not exists(select 1 from fbdi_private.fbdi_admins where user_id=auth.uid())
 then raise exception 'Not authorized' using errcode='42501'; end if;
 select count(*) into n from fbdi_private.fbdi_results;
 if n<5 then return jsonb_build_object('total',n,'counts','{}'::jsonb,'averages',null,'suppressed',true); end if;
 select coalesce(jsonb_object_agg(k,v),'{}'::jsonb) into counts from (
 select case when c<3 then 'OTHER' else code end k,sum(c) v from (
 select (case when s1>=12 then 'A' else 'O' end) ||
 (case when s2>=12 then 'Q' else 'D' end) ||
 (case when s3>=12 then 'L' else 'H' end) ||
 (case when s4>=12 then 'P' else 'F' end) code, count(*) c
 from fbdi_private.fbdi_results group by 1) g group by 1) a;
 select jsonb_build_array(round(avg(s1)*100/24),round(avg(s2)*100/24),round(avg(s3)*100/24),round(avg(s4)*100/24))
 into means from fbdi_private.fbdi_results;
 return jsonb_build_object('total',n,'counts',counts,'averages',means,'suppressed',false);
end; $$;
revoke all on function fbdi_private.fbdi_submit(text,integer[]),fbdi_private.fbdi_withdraw(text),fbdi_private.fbdi_summary() from public, anon, authenticated;
grant execute on function fbdi_private.fbdi_submit(text,integer[]),fbdi_private.fbdi_withdraw(text) to anon;
grant execute on function fbdi_private.fbdi_summary() to authenticated;

create function public.fbdi_submit(p_token text,p_totals integer[]) returns void language sql security invoker set search_path='' as 'select fbdi_private.fbdi_submit(p_token,p_totals);';
create function public.fbdi_withdraw(p_token text) returns void language sql security invoker set search_path='' as 'select fbdi_private.fbdi_withdraw(p_token);';
create function public.fbdi_summary() returns jsonb language sql security invoker set search_path='' as 'select fbdi_private.fbdi_summary();';
revoke all on function public.fbdi_submit(text,integer[]),public.fbdi_withdraw(text),public.fbdi_summary() from public, anon, authenticated;
grant execute on function public.fbdi_submit(text,integer[]),public.fbdi_withdraw(text) to anon;
grant execute on function public.fbdi_summary() to authenticated;
notify pgrst, 'reload schema';

commit;
-- After creating an admin in Authentication > Users, copy the UUID and run:
-- insert into fbdi_private.fbdi_admins(user_id) values ('REPLACE_WITH_USER_UUID') on conflict do nothing;
-- After the event: truncate fbdi_private.fbdi_results;
