# Club Inventory System: project context
 
_Last updated: 2026-12-27. 
 
## How to help me
- I'm building this myself as a fun project. Guide, explain, plan and review; don't build it for me unless I ask.
- Coding experience: _[CS major college senior]_
- Current step: _[first migration written, all 8 tables]_
- Next: test data in `supabase/seed.sql`, then the triggers, then the database functions (checkout, return, take, undo, move, restock, add item)
 
## Goal
I'm president of a university sports club. I want to replace the university's inventory spreadsheet with a system where items have unique IDs and QR codes. It starts with my club and must be able to scale to all sports clubs.
 
**Now:** build an MVP over the winter and demo it with a video.
**Priorities:** 1) easy to use, 2) fast, 3) scalable.
 
## Facts
- About 30-40 different items, some in bulk (e.g. about 10 bike tubes). There is one bike in storage.
- Gear is in room 120 now and moves to the new Boyden Shed, probably after summer 2027.
- The shed will have racks and plastic bins per club. The university buys them. Space per club is unknown. Wi-Fi is likely. Only club e-board members have access.
- The club sports admin is also looking for an inventory method and is open to talking in the spring.
- Users: club officers. Possibly a university admin later. Regular members don't log in.
- University spreadsheet columns, with the club name as the title row: Item | Total Quantity | Quantity Breakdown (sizes, styles, etc.) | Where is it stored? | When do you expect to replace this item?
 
## My decisions
- Track: what we own and where, loans and due dates, condition/repairs/replacement, cost/value.
- Home screen is a hub: one-tap Scan, upcoming returns, inventory.
- No "Report a problem" feature. Officers are in charge.
- Containers nest (e.g. bin > box of tubes), each with its own QR code.
- Due-date presets per item, fully optional.
- A member list, so officers can assign loans to the right person.
- Pasting rosters from Fusion Club is parked for now.
- One item can sit in several boxes, and the inventory shows the total (10 in box one + 20 in box two = 30).
- When adding an item, the officer chooses whether gear on loan counts toward its total. The low-stock alert uses the same total.
- The university export always includes gear on loan.
- Each size is its own item with its own total (700c and 26 inch tubes are separate).
- Every member needs an email, even when added at checkout.
 
## Proposed design (suggested, open to change)
**Items**
- Individual: one QR per object, with its own borrower, condition and history (bike, pump).
- Counted: one item with a quantity in each box and a low-stock alert on its total (tubes, cones). The QR goes on the box, not the item. Marked "used up" (no return) or "lent" (due back).
- Rule of thumb: track individually if I'd care which one went missing.
 
**Scanning**
- Scanning an item's code opens the item. Scanning a box opens a list of what's inside, with a large "Take 1" button and an option to change the amount for each counted item.
- Quick take mode (switched on by hand): each scan subtracts 1, with undo. A normal scan never changes the count.
- QR rather than barcode: any phone camera can open the item's page. Print the short ID below the code.
 
**Screens:** Home (scan, due back, low stock/replace soon), Item (check out, return, move, edit), Inventory (search, filter, browse by location), Add item.
 
**Checkout:** scan > pick member > confirm. Return: scan > confirm. Bulk checkout to one person. Due date = item preset, else club default, else none; always editable.
 
**Members:** name and email only. Quick add at checkout. Archive people who leave; don't delete them.
 
**Export:** one click to the university's spreadsheet format.
 
## Database tables
Written in the first migration (`supabase/migrations/..._create_inventory_tables.sql`). The reasons are in the [design document](https://claude.ai/artifact/AmsDR2wan5d8eoDsrj33Yy).
 
- **clubs** (name, default loan days)
- **people** (name, email): one row per person across all clubs
- **memberships** (person, club, role, is_active): `is_active` false means archived
- **locations** (public ID, club, parent, name, kind, archived date): nested through the parent. An empty club means shared by all clubs
- **items** (public ID, club, name, variant, tracking, count_on_loan, low-stock level, condition, status, cost, replace date, loan days, notes): `tracking` is individual or counted. Empty loan days means use the club's default
- **stock** (item, location, quantity): how many of an item are in each box
- **loans** (item, member, location it came from, quantity, returned, lost, still out, checked out, due, closed): can be partly returned
- **history** (request ID, item, location, loan, officer, kind, quantity change, old and new values, note, undo link): rows are only ever added
- **accounts** (login, person, is_admin): not built yet, comes with logins at build step 7
 
**Already blocked by the database:** one bike stored in two places, a count below zero, returning more than was lent, lending to someone outside the club, a double tap counting twice, undoing the same thing twice.
 
**Needs the checkout function:** lending one bike twice. The function lowers the stock and creates the loan together, so a second checkout would take the stock below zero and fail. The tables alone don't stop it.
 
**Still needs triggers:** public IDs that never change, no box inside itself, no gear stored in another club's box.
 
## Rules from day one
- `club_id` on everything a club owns.
- Public IDs are random and permanent, never based on club or location: 5 characters for items (e.g. `K7M4Q`), 6 for locations. No 0, O, 1, I or L, because they look alike on a label.
- Log every change.
- The database enforces club separation and blocks impossible states (one bike lent twice, count below zero). A double tap counts once.
- Buy a permanent domain before printing real labels, because the address is inside every QR code.
- Keep database changes as migration files in GitHub. Once a migration is on the hosted project, don't edit it; add a new one.
- Change counts only through database functions, so stock, loans and history always change together.
- Row level security is on for every table. Until logins exist, only server code with the secret key reads the data. Never put that key in the browser or in GitHub.
 
## Stack and hosting (recommended, not final)
- Next.js + TypeScript, Supabase (PostgreSQL, logins, photos), hosted on Vercel.
- Local development: Supabase runs on my Mac in a Docker-compatible app. `npx supabase db reset` rebuilds the database from the migrations and `supabase/seed.sql`.
- Supabase free: pauses after a week of inactivity, no backups. Pro: $25/month with daily backups. (Checked Dec 2026.)
- Vercel free: personal, non-commercial projects only; may not fit a university-wide rollout.
 
## Fusion Club
- The club management software we use, made by InnoSoft. No public API found, no inventory seen, and no export button on my account. 
- Not needed for the MVP. Don't scrape it. Later, ask the admin for a roster file.
 
## Build order
1. One item, one page (`/i/K7M4Q`)
2. Print a QR code, stick it on the bike and scan it
3. Members, checkout, return, due dates
4. Counted items, Take 1, undo
5. Nested locations
6. Home hub and spreadsheet export
7. Logins, a second club, admin view
8. Test on 5 real items with an officer who gets no instructions, then film
 
**Not in the MVP:** university login, email reminders, cost reports, reservations, offline mode, roster paste.
 
## Video (about 90 seconds, made-up names)
Messy shelf and blank spreadsheet > add item and label > timed checkout > scan a bin > take 2 tubes, low-stock alert > admin view of 3 clubs (2 made up) > export university spreadsheet.
 
## Open questions
- What is my coding background, and is this the right stack?
- Can two clubs share a locker or bin? (The design allows it either way.)
- What is the full gear list?
- Is there a budget for a domain or hosting?
 
## Log
- 2026-12-22: Planned the MVP, chose to build it myself, compared hosting, looked into Fusion Club.
- 2026-12-26: Confirmed the table design. Set up Supabase locally and started the first migration.
- 2026-12-27: Finished the first migration with all 8 tables. Its rules were tested in a throwaway database.
 