-- ---------------------------------------------------------------------------
-- clubs
-- ---------------------------------------------------------------------------
create table clubs (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  default_loan_days int check (default_loan_days >= 0), -- empty = no default due date
  created_at timestamptz not null default now()
);

alter table clubs enable row level security;

-- ---------------------------------------------------------------------------
-- people: one row per person, even if they are in several clubs
-- ---------------------------------------------------------------------------
create table people (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  email text not null,
  created_at timestamptz not null default now()
);

alter table people enable row level security;

-- Sam@x.edu and sam@x.edu count as the same email.
create unique index people_email_unique on people (lower(email));

-- ---------------------------------------------------------------------------
-- memberships: one person in one club
-- ---------------------------------------------------------------------------
create table memberships (
  person_id uuid not null references people (id),
  club_id uuid not null references clubs (id),
  role text not null default 'member' check (role in ('member', 'officer')),
  is_active boolean not null default true, -- false = archived
  created_at timestamptz not null default now(),

  primary key (person_id, club_id)
);

alter table memberships enable row level security;

create index memberships_club_id_idx on memberships (club_id);

-- ---------------------------------------------------------------------------
-- locations: rooms, racks, bins and boxes, nested through parent_id
-- ---------------------------------------------------------------------------
create table locations (
  id uuid primary key default gen_random_uuid(),
  -- Printed on the label. 6 characters, without 0, O, 1, I and L.
  public_id text not null unique check (public_id ~ '^[2-9A-HJ-KM-NP-Z]{6}$'),
  club_id uuid references clubs (id), -- empty = shared by all clubs
  parent_id uuid references locations (id), -- empty = not inside anything
  name text not null,
  kind text not null check (kind in ('room', 'rack', 'bin', 'box', 'other')),
  archived_at timestamptz, -- empty = still in use
  created_at timestamptz not null default now()
);

alter table locations enable row level security;

create index locations_club_id_idx on locations (club_id);
create index locations_parent_id_idx on locations (parent_id);

-- ---------------------------------------------------------------------------
-- items: what the club owns. Where it is and how many live in stock.
-- ---------------------------------------------------------------------------
create table items (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references clubs (id),
  -- Printed on the label. 5 characters, so it can't be mistaken for a location.
  public_id text not null unique check (public_id ~ '^[2-9A-HJ-KM-NP-Z]{5}$'),
  name text not null,
  variant text, -- size or style, e.g. 700c
  tracking text not null default 'individual' check (tracking in ('individual', 'counted')),
  count_on_loan boolean not null default true, -- does gear on loan count toward the total?
  low_stock_at int check (low_stock_at >= 0),
  condition text not null default 'good'
    check (condition in ('good', 'worn', 'needs repair', 'needs replacement')),
  status text not null default 'active' check (status in ('active', 'lost', 'retired')),
  unit_cost_cents int check (unit_cost_cents > 0), -- empty = unknown
  replace_on date,
  loan_days int check (loan_days >= 0), -- empty = use the club's default
  notes text,
  created_at timestamptz not null default now(),

  constraint items_low_stock_only_if_counted
    check (tracking <> 'individual' or low_stock_at is null),

  -- id is already unique. These two exist so other tables can point to the
  -- combination and be sure the club and tracking match the real item.
  unique (club_id, id),
  unique (club_id, id, tracking)
);

alter table items enable row level security;

-- ---------------------------------------------------------------------------
-- stock: how many of one item are in one place
-- ---------------------------------------------------------------------------
create table stock (
  item_id uuid not null,
  location_id uuid not null references locations (id),
  club_id uuid not null references clubs (id),
  tracking text not null, -- copied from the item, kept honest by the foreign key
  quantity int not null,
  created_at timestamptz not null default now(),

  primary key (item_id, location_id),
  foreign key (club_id, item_id, tracking) references items (club_id, id, tracking),

  constraint stock_quantity_not_negative check (quantity >= 0),
  constraint stock_individual_at_most_one check (tracking <> 'individual' or quantity <= 1)
);

alter table stock enable row level security;

-- A bike can't be in two places. Counted items are ignored by this index.
create unique index stock_one_place_per_individual_item
  on stock (item_id) where tracking = 'individual';

create index stock_location_id_idx on stock (location_id);

-- ---------------------------------------------------------------------------
-- loans: one item, from one place, to one member of the club that owns it
-- ---------------------------------------------------------------------------
create table loans (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null,
  item_id uuid not null,
  person_id uuid not null references people (id),
  location_id uuid not null references locations (id), -- where it was taken from
  quantity int not null check (quantity > 0),
  quantity_returned int not null default 0 check (quantity_returned >= 0),
  quantity_lost int not null default 0 check (quantity_lost >= 0),
  quantity_out int generated always as (quantity - quantity_returned - quantity_lost) stored,
  checked_out_at timestamptz not null default now(),
  due_on date, -- empty = no due date
  closed_at timestamptz, -- empty = something is still out

  foreign key (club_id, item_id) references items (club_id, id),
  foreign key (club_id, person_id) references memberships (club_id, person_id),

  constraint loans_not_over_returned
    check (quantity_returned + quantity_lost <= quantity),
  constraint loans_closed_when_nothing_out
    check ((closed_at is null) = (quantity_returned + quantity_lost < quantity))
);

alter table loans enable row level security;

create index loans_item_id_idx on loans (item_id);
create index loans_person_id_idx on loans (person_id);
create index loans_location_id_idx on loans (location_id);

-- ---------------------------------------------------------------------------
-- history: every change. Rows are only ever added.
-- ---------------------------------------------------------------------------
create table history (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null, -- made by the page, so a double tap counts once
  club_id uuid references clubs (id), -- empty only for shared locations
  item_id uuid,
  location_id uuid references locations (id),
  loan_id uuid references loans (id),
  actor_id uuid references people (id), -- the officer; empty until logins exist
  kind text not null check (kind in (
    'created', 'taken', 'restocked', 'corrected', 'checked_out', 'returned',
    'lost', 'moved', 'edited', 'retired', 'undone'
  )),
  quantity_change int not null default 0,
  changes jsonb, -- old and new values for edits
  note text,
  undoes_id uuid unique references history (id), -- unique: undo works only once
  created_at timestamptz not null default now(),

  foreign key (club_id, item_id) references items (club_id, id),

  constraint history_about_item_or_location
    check (item_id is not null or location_id is not null),
  constraint history_count_change_names_item_and_location
    check (quantity_change = 0 or (item_id is not null and location_id is not null)),
  constraint history_item_needs_club
    check (item_id is null or club_id is not null),
  constraint history_one_per_request
    unique nulls not distinct (request_id, kind, item_id, location_id)
);

alter table history enable row level security;

create index history_item_id_idx on history (item_id);
create index history_location_id_idx on history (location_id);
create index history_loan_id_idx on history (loan_id);
