-- FeedCuties projesine uygulandı. Yeni kurulumda yetkili adresi ayrıca ekle.
begin;
create table public.fc_publishers(email text primary key);
alter table public.fc_publishers enable row level security;
revoke all on public.fc_publishers from anon, authenticated;

create function public.fc_publisher() returns boolean
language sql stable security definer set search_path='' as $$
  select exists(
    select from auth.users u join public.fc_publishers p on p.email=lower(u.email)
    where u.id=auth.uid() and u.email_confirmed_at is not null
  );
$$;

create table public.fc_levels(
  n integer primary key check(n>0),
  title text not null check(length(trim(title)) between 1 and 120),
  revision integer not null default 1,
  path text unique not null,
  published boolean not null default true
);
alter table public.fc_levels enable row level security;
revoke all on public.fc_levels from anon, authenticated;
grant select on public.fc_levels to anon, authenticated;
create policy fc_catalog on public.fc_levels for select
using (published or (select public.fc_publisher()));

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('fc-levels','fc-levels',false,5242880,array['application/json']);
create policy fc_upload on storage.objects for insert to authenticated
with check (bucket_id='fc-levels' and (select public.fc_publisher())
  and name ~ '^[0-9a-f]{32}[.]json$');
create policy fc_download on storage.objects for select
using (bucket_id='fc-levels' and (public.fc_publisher() or exists(
  select from public.fc_levels l where l.path=objects.name and l.published
)));

create function public.fc_publish(num integer, expected integer, label text, object_name text)
returns integer language plpgsql security definer set search_path='' as $$
begin
  if not public.fc_publisher() then
    raise exception 'denied' using errcode='42501';
  end if;
  if object_name is null then
    update public.fc_levels set published=false,revision=revision+1
      where n=num and revision=expected and published;
  elsif not exists(select from storage.objects where bucket_id='fc-levels'
    and name=object_name and owner_id=auth.uid()::text) then
    raise exception 'missing object';
  elsif expected=0 then
    insert into public.fc_levels(n,title,path) values(num,label,object_name)
      on conflict do nothing;
  else
    update public.fc_levels set title=label,path=object_name,published=true,revision=revision+1
      where n=num and revision=expected;
  end if;
  if not found then raise exception 'stale' using errcode='PT409'; end if;
  return expected+1;
end; $$;
revoke execute on function public.fc_publish from public,anon;
grant execute on function public.fc_publish to authenticated;
commit;
