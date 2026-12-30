create function codes_never_change() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'code % cannot be changed', old.public_id;
end;
$$;

create trigger codes_never_change
before update on items
for each row
when (old.public_id is distinct from new.public_id)
execute function codes_never_change();

create trigger codes_never_change
before update on locations
for each row
when (old.public_id is distinct from new.public_id)
execute function codes_never_change();


create function history_never_changes() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'history cannot be edited or deleted';
end;
$$;

create trigger history_never_changes
before update or delete on history
for each row
execute function history_never_changes();


create function dont_steal_space() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  box_owner uuid;
begin
  select club_id into box_owner
  from public.locations
  where id = new.location_id;

  if box_owner is not null and box_owner != new.club_id then
    raise exception 'cannot store in another club space';
  end if;

  return new;
end;
$$;

create trigger dont_steal_space
before insert or update on stock
for each row
execute function dont_steal_space();



create function no_box_inside_itself() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  parent_box uuid := new.parent_id;
begin
  while parent_box is not null loop
    if parent_box = new.id then
      raise exception 'cannot store box inside itself';
    end if;

    select parent_id into parent_box
    from public.locations
    where id = parent_box;
  end loop;

  return new;
end;
$$;

create trigger no_box_inside_itself
before insert or update on locations
for each row
execute function no_box_inside_itself();
