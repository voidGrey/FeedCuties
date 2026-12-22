create table public.fc_economy (
    singleton boolean primary key default true check (singleton),
    price integer not null default 50 check (price between 1 and 1000000),
    seconds integer not null default 600 check (seconds between 1 and 86400),
    easy integer not null default 20 check (easy between 20 and 100),
    normal integer not null default 40 check (normal between 20 and 100),
    hard integer not null default 70 check (hard between 20 and 100),
    extreme integer not null default 100 check (extreme between 20 and 100)
);
insert into public.fc_economy default values;
alter table public.fc_economy enable row level security;
revoke all on public.fc_economy from public, anon, authenticated;
grant select on public.fc_economy to anon, authenticated;
create policy read_economy on public.fc_economy for select to anon, authenticated using (true);
