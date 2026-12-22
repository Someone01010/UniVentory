# Club Inventory System: project context

_Last updated: 2026-12-22. 

## How to help me
- I'm building this myself as a fun project. Guide, explain, plan and review; don't build it for me unless I ask.
- Coding experience: _[CS major college senior]_
- Current step: _[working on first MVP draft]_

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

## Proposed design (suggested, open to change)
**Items**
- Individual: one QR per object, with its own borrower, condition and history (bike, pump).
- Counted: one QR per box or bin, with a quantity and low-stock alert (tubes, cones). Marked "used up" (no return) or "lent" (due back).
- Rule of thumb: track individually if I'd care which one went missing.

**Scanning**
- Normal scan opens the item. A counted item shows a large "Take 1" button and an option to change the amount.
- Quick take mode (switched on by hand): each scan subtracts 1, with undo. A normal scan never changes the count.
- QR rather than barcode: any phone camera can open the item's page. Print the short ID below the code.

**Screens:** Home (scan, due back, low stock/replace soon), Item (check out, return, move, edit), Inventory (search, filter, browse by location), Add item.

**Checkout:** scan > pick member > confirm. Return: scan > confirm. Bulk checkout to one person. Due date = item preset, else club default, else none; always editable.

**Members:** name and email only. Quick add at checkout. Archive people who leave; don't delete them.

**Export:** one click to the university's spreadsheet format.

## Draft tables
- clubs
- people (id, name, email)
- memberships (person_id, club_id, role, status)
- locations (nested through parent_id; can be shared by several clubs)
- items (public ID, club_id, type, location, condition, cost, replace date, loan preset)
- loans (item, person, quantity, checked out, due, returned)
- history (every checkout, return, move and count change)


## Rules from day one
- `club_id` on everything a club owns.
- Item IDs are random and permanent (e.g. `K7M4Q`), never based on club or location.
- Log every change.
- The database enforces club separation and blocks impossible states (one bike lent twice, count below zero). A double tap counts once.
- Buy a permanent domain before printing real labels, because the address is inside every QR code.
- Keep database changes as migration files in GitHub.

## Stack and hosting (recommended, not final)
- Next.js + TypeScript, Supabase (PostgreSQL, logins, photos), hosted on Vercel.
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
