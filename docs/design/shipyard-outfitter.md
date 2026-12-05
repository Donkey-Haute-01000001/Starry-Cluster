# Shipyard and outfitter

Status: **signed and built 2026-12-05** (dev). Vishnu: "this is fire". (ES gap #2, started 2026-12-04).

## Problem

You fly the Charter rig forever. Credits pile up with nothing to spend them on but the loan.
ES's loop is: run cargo, profit, **buy a bigger hold, bigger guns, a bigger ship.** We have no shipyard, no outfitter, no fitting.
Today: hulls carry fixed mounts in `Data.hulls`; the rig is always `liened_rig`; docking repairs for free.

## How others do it

- **Endless Sky:** shipyard on some planets, outfitter on more; stock differs by place. Ship = outfit space with weapon and engine sub-limits, plus gun ports and turret mounts. Outfitter lists by category; a side panel shows the ship's space bars filling as you install. Sell back at full price for a short grace, then the value sinks (floor 25%). You keep a fleet; extra ships need crew. Where people bounce: dozens of outfits, reactor/heat/energy balancing.
- **Starsector:** refit screen with one points pool (ordnance points). **Autofit**: pick a preset loadout ("variant") and the game fits it from what you own or can buy. Hover shows stats. This is the approachability answer.
- **Escape Velocity Nova:** buying a ship trades in your old one automatically, with its outfits, for part of its value. One flagship, no fiddly swap.
- **FTL** (approachability): a store with a handful of items, fixed slots per ship, every item does one thing you can feel.

## Genre baseline

Every game like this has:
- Buy a ship, sell or trade in the old one
- Buy, install and sell outfits; space limits shown as bars
- Compare: the new number next to the current one, before you pay
- Different stock at different stations
- Ship preview (sprite) and a plain stat sheet
- A refund for a mistake made a minute ago
- Rename your ship

We have: hulls with mounts, cargo and bunks, free repair on dock, station tabs (JOBS / MARKET / LOAN).
We lack: all of the above. Also missing, flagged: **ship storage** (park a ship at a yard) and **escort fitting** (outfit Fay's or Mersham's ship). Both proposed as later.

## Proposal (small)

1. **Two new station tabs where they exist: SHIPS and FIT.** Same neon page, same keys. No new screen.
2. **Fitting = ES space pools, cut down.** Each hull: outfit space, with a weapon and an engine sub-limit, and a count of gun mounts and turret mounts. Energy stays built-in (no reactors, no heat).
3. **About 12 outfits, each one job you can feel:**
   - Weapons: light turret, flak turret, pulse cannon (gun mounts only), ion launcher, torpedo rack.
   - Engines (thrust only): small thruster, big thruster.
   - Defence: shield booster, armour plate (hull + mass).
   - Utility: cargo pod (+tons), crew quarters (+bunks), scanner. Armory, barracks, luxury bunk room wait for Crew v1 / boarding.
4. **About 5 hulls for sale**, built from what we fly already: light freighter (the rig), salvage freighter, a bigger hauler, corvette, light gunboat. Freighters stay turrets only.
5. **Readable comparison:** every stat shows current then new, green if better, red if worse. No word verdicts, no BEST tag.
6. **Stock fit, then by hand:** every hull comes with a plain stock fit that flies fine. Changing it is hand fitting, and it's worth doing.
7. **Refund:** full price until you undock; after that 75%.
8. Tests: a `Checks.check()` that every hull's stock fit fits its own space and buy-then-sell before undocking refunds in full.

## Open questions (cards, one at a time)

1. ~~Liened rig~~ **Picked: can't sell it until the loan is paid** (Vishnu 2026-12-04). Outfits open now; a new flagship comes with owner-operator.
2. ~~Fleet~~ **Picked: full fleet** (Vishnu 2026-12-04: "you gotta have full functionality here. you can buy as many ships as you can afford."). Bought ships fly with you. So in scope now: switch flagship, park ships at a yard, fit any ship you own.
2b. ~~Who flies it~~ **Picked: ES style, crew comes with it** (2026-12-04). Each hull needs N crew, hired on purchase, wage per head per week. Crew v1 later adds names, ranks, captains on the same counts.
3. ~~Where~~ **Picked: stock by place** (Vishnu 2026-12-04: "reasons to go out and shop at various places. and unique ships and outfits and stuff in each factions zone... make sure that implementation works game wide.") Hesper March: Bones full yard, Saltgate belt hulls + armour + turrets, Amber's black-market weapons.
   Game-wide build: every hull and outfit carries a maker (faction) tag; every station lists which makers it stocks. New zones add stations and makers, no code.
3b. ~~Faction difference~~ **Picked: own hulls + 2-3 signature outfits** (2026-12-04). Common outfits sold widely; each faction adds a hull line and a few outfits only found in its zone.
4. ~~Outfit list~~ **Picked: the list below is the interim set, enough for the opening** (Vishnu 2026-12-04: "an interim version... just enough for the intro. lets get a real tree to each thing as well."):
   - Common: Light Turret, Flak Turret, Pulse Cannon, Ion Launcher, Torpedo Rack, Small Thruster, Big Thruster, Shield Booster, Armour Plate, Cargo Pod (+10 t), Crew Quarters (+4 bunks), Scanner (see a target's hold and crew).
   - Charter (Bones): Cargo Spine (+25 t, heavy), Company Shield (cheap, weak).
   - Belt (Saltgate): Slag Plate (cheap heavy armour from the smelter), Mining Laser (short-range turret, hits hard).
   - Black market (Amber's): Smuggler's Hold (cargo customs scans miss), Scrap Autocannon (pirate gun).
4b. ~~Tree shape~~ **Picked: branching, each step forks in two** (2026-12-04). Named items; later steps sold in other zones. E.g. Light Turret -> Flak line (kills fighters) or Rail line (range). Replaces the old "no tiers" line in combat-fitting.md. Full trees drafted in their own doc after this spec; the opening build only needs the interim set.
5. ~~Hulls~~ **Picked: these five for the opening** (2026-12-04). Vishnu: "we need way more ships too": a full roster (every faction's hull line) goes in the roster + trees doc, with the outfit trees:
   - Bones (Charter): Light Freighter 40,000 (40 t, 4 bunks, crew 1, 1 turret); Long Hauler 95,000 (new: 100 t, 6 bunks, crew 3, 2 turrets); Corvette 70,000 (15 t, crew 2, 1 gun + 2 turrets).
   - Saltgate (belt): Salvage Freighter 30,000 (30 t, crew 2, 1 turret, tough); Light Gunboat 32,000 (5 t, crew 1, 2 guns, fast escort).
6. ~~Quick fitting~~ **Picked: no presets, no auto-fit** (Vishnu 2026-12-04: "you have to manually fit ships if you want to change how theyre currently outfitted... beyond default. which is strongly incentivized"). Every hull is sold with a stock fit that flies fine; anything past that is by hand. Stock fits are plain on purpose, so fitting pays.
7. ~~Sell value~~ **Picked: full refund until you undock, then 75%** of what you paid (2026-12-04). Ships and outfits alike.

All questions answered. Mock signed 2026-12-05.
8. **Unpaid wages** (Vishnu 2026-12-04): if you can't cover crew wages, the Charter fronts the rest at +25% on your lien (`WAGE_LOAN_INTEREST`). A fresh wage loan isn't due till the next week.

## As built

- Data: `Data.outfits` (18, maker + cat + space + price), hull `price` / `maker` / `space` [outfit, weapon, engine], `CREW_WAGE` 120/hand/wk, `RESALE` 0.75; stations list `yard` makers (+ `items`). New hull: Long Hauler.
- Logic: `scripts/fleet.gd` (space, mounts, why it won't fit, built def per ship as `own_<uid>`); `Career.fleet` / `flagship` save with the career; buy, sell, fly this, park, take along, install, remove; full refund till undock.
- Page: `scripts/yard_page.gd`, SHIPS + FIT tabs only where a yard is. List left, picked thing right: current > new in green/red, space bars with the pick's cost in gold (red if over), the reason it won't fit on the verb.
- Flight: undock refits the flagship; ships with you fly as escorts; parked ships stay.
- Yard storage (tree audit, 2026-12-05): STORE HERE puts a fitted outfit in that yard's storage; FIT FROM STORAGE puts it on any of your ships docked there, free; SELL / SELL STORED sell it back. `Career.storage` saves.
- RENAME on any ship you own (SHIPS tab): types in place of the title, Enter keeps, Esc drops; the rig's name is on your ID too.
- Look shots: `--merchant-test --look=ships_<st>,fit_<st>,fleet_<st>`.

## Later (not this build)

- **Big fleets** (Vishnu 2026-12-05: "fleet sizes are gonna balloon so there should be simple and intuitive ways to outfit your ships while you're docked"). Ideas to put on cards: copy one hand-made fit to every ship of that hull (keeps hand fitting, ES multi-select), fit from storage across the fleet, a fleet list on the FIT tab.
- **Headquarters / base** (Vishnu 2026-12-05, "eventually"): your own storage, yard and crew home. Ties to State of Decay base building and outposts (parked).

Armory, barracks, luxury bunk room (with Crew v1 and fares); paid repair; repaint (parked low-prio).
