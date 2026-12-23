-- FeedCuties projesine uygulandı (2026-12-23).
-- Bölümleri mevcut numaralar arasında yeniden sıralar. İsteğe katılan kayıtlar
-- aynı numara kümesini paylaşır, `moved` dizisindeki i. bölüm i. küçük numarayı alır.
create function public.fc_reorder(moved integer[], expected integer[])
returns integer language plpgsql security definer set search_path='' as $$
declare
  -- Geçici aralık. Birincil anahtar taşıma sırasında da benzersiz kalır.
  shift constant integer := 1000000000;
  total integer := cardinality(moved);
begin
  if not public.fc_publisher() then
    raise exception 'denied' using errcode='42501';
  end if;
  if total is null or total < 2 or total is distinct from cardinality(expected)
    or total <> (select count(distinct m.n) from unnest(moved) m(n)) then
    raise exception 'invalid order' using errcode='22023';
  end if;
  perform from public.fc_levels l where l.n = any(moved) order by l.n for update;
  if total <> (select count(*) from unnest(moved, expected) m(n, revision)
    join public.fc_levels l on l.n=m.n and l.revision=m.revision) then
    raise exception 'stale' using errcode='PT409';
  end if;
  update public.fc_levels set n=n+shift where n = any(moved);
  -- Sürüm numaraya aittir. Artınca telefonlar o numaranın dosyasını yeniden indirir.
  update public.fc_levels l
    set n=slot.n, revision=slot.revision + (slot.n<>item.n)::integer
    from unnest(moved) with ordinality item(n, place)
    join (select s.n, s.revision, row_number() over(order by s.n) place
      from unnest(moved, expected) s(n, revision)) slot on slot.place=item.place
    where l.n=item.n+shift;
  return total;
end; $$;
revoke execute on function public.fc_reorder from public,anon;
grant execute on function public.fc_reorder to authenticated;
