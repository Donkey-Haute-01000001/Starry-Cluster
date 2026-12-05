# Ship roster and outfit trees

Status: **signed 2026-12-05** (structure). Names are placeholders, picked faction by faction when each zone is built (open play, ES gap #4). Follows `shipyard-outfitter.md`: every faction gets its own hull line plus 2-3 signature outfits, and every outfit gets a branching tree (each step forks in two). The opening's interim set stays as it is.

## Problem

Five hulls and eighteen outfits carry the opening. Past the Wall the player needs reasons to travel and something to want: the next hull, the fork that suits their play. Vishnu: "we need way more ships too", "remember our inspirations".

## How others do it

- **Endless Sky:** ships by size (fighter, light, medium, heavy, capital) and role (freighter, warship, interceptor, carrier). Each species or faction has its own look and doctrine. Outfits come in lines (Blaster, Heavy Blaster, Modified Blaster) found further out. Some ships need a licence (Navy, Militia).
- **Mount & Blade:** every faction has a troop tree: one recruit, branching into two or three lines, each ending in an elite. Factions differ by what they're good at (Khergit horse archers, Vaegir archers, Swadian knights). You see a faction's character through its tree.
- **Starsector:** factions have doctrines: Hegemony low-tech armour, Tri-Tachyon high-tech shields and energy, Luddic Path cheap and suicidal. Same slot rules, different style. Faction blueprints need relations to buy.
- **Sector Space:** faction fleets with distinct silhouettes and roles; fleet composition says who you're facing before the first shot.

## Genre baseline

Every game like this has:
- Size classes, so "bigger" means something (and costs crew, upkeep, handling)
- Each faction a recognisable style
- Top gear gated by standing or a licence, not just money
- A tree or line you can see ahead, so you know what you're saving for

We have: maker tags, branching picked, stock by place. We lack: size classes, doctrines, gating, the trees themselves.

## Proposal (draft)

**Size classes:** Light, Medium, Heavy, Capital. Crew, upkeep and handling grow with size.

**Roles:** Hauler, Escort, Warship, Carrier (later), Worker (mining, salvage).

**Doctrines** (one line each; real model in brackets; names are placeholders):

| Maker | Style |
| --- | --- |
| Charter | Haulers. Cheap, plentiful, plain. Company-pattern parts. |
| Federation Navy (NCR) | Disciplined. Shields and long guns. Sold to the commissioned. |
| Miners' Compact | Tough and slow. Armour, mining lasers, tow rigs. |
| Dynasty (Ottoman) | Big forward guns and marines. Boarding is their art. |
| Clan Karabey | Fast lancers. Light hulls, hard hits. |
| Merchant League (Venice) | The best haulers and fast traders, turrets everywhere. |
| Imperial Remnant (Byzantium) | Old empire make. Rare, dear, very good. Never mass-made. |
| The Faithful | Rift-touched. Ion and strange shields. Odd, not magic. |
| Free Ports / pirates | Scrap and speed. Cheap, sloppy, no serial numbers. |
| Nomad arks | Big slow arks and the skiffs that live off them. |

**Roster size:** great powers 5-6 hulls, minor powers 2-3, outlaws 2-3. About 40 hulls game-wide.

**Outfit trees:** each common outfit is the root. Step 2 forks in two (sold in neighbouring zones). Step 3 is one top item per fork (sold at a faction's heart, often gated by standing). So 5 items per tree. Example:

```
Light Turret
├─ Flak line (fighters):  Flak Turret  →  Barrage Turret
└─ Rail line (range):     Rail Turret  →  Lance Turret
```

## Open questions (cards, one at a time)

1. ~~Roster size~~ **Picked: ~40 hulls, 4 size classes** (Vishnu 2026-12-05). Light/Medium/Heavy/Capital; great powers 5-6 hulls, minor powers and outlaws 2-3.
2. ~~Doctrines~~ **Picked: the table as drafted** (2026-12-05).
3. ~~Gating~~ **Picked: standing with the maker** (2026-12-05). Top hulls and top tree steps need good standing with that faction; the Navy line also needs a commission. Flag: there is no standing system yet. It needs its own spec (M&B relations) before gated gear can ship.
4. ~~Tree depth~~ **Picked: 3 steps, root then 2 lines of 2** (2026-12-05). 5 items a tree, about 60 outfits game-wide.
5. ~~Where steps sell~~ **Picked: root anywhere, each line one faction's** (2026-12-05). Pick a line, pick a side. Top step needs standing with that faction.
6. ~~Names~~ **Picked: sign the drafts, name per zone later** (2026-12-05).

## Draft: outfit trees (26 lines)

Root (sold widely) | Line A (maker): step 2, top | Line B (maker): step 2, top
--- | --- | ---
Light Turret | Navy: Flak Turret, Barrage Turret | League: Rail Turret, Lance Turret
Pulse Cannon | Dynasty: Siege Cannon, Basilisk | Karabey: Twin Pulse, Lancer's Fang
Ion Launcher | Faithful: Rift Ion, Stillwater | Charter: Recovery Ion, Grapple Ion
Torpedo Rack | Navy: Torpedo Bay, Siege Torpedo | Pirates: Swarm Rack, Hornet Nest
Small Thruster | Karabey: Racing Burner, Steppe Burner | Nomads: Skiff Burner, Herd Drive
Big Thruster | Compact: Hauler Thrust, Tug Engine | Remnant: Imperial Drive, Throne Drive
Shield Booster | Navy: Navy Emitter, Bulwark | Faithful: Rift Veil, Quiet Veil
Armour Plate | Compact: Slag Plate, Ore Mantle | Dynasty: Boarding Plate, Fortress Hull
Cargo Pod | Charter: Cargo Spine, Freight Spine | League: Bonded Hold, Galleass Hold
Crew Quarters | Dynasty: Barracks, Marine Barracks | League: Passenger Berth, Luxury Bunk Room
Scanner | Pirates: Hold Sniffer, Black Ledger | Remnant: Imperial Eye, Augur Array
Armory (added 2026-12-05, tree audit) | Dynasty: Boarding Axes, Breach Kit | Navy: Security Station, Lockdown Grid

(12 roots x 2 lines; Armory added by the tree audit. Smuggler's Hold, Company Shield and Mining Laser stay signatures outside the trees. Lines per maker: Navy 4, Dynasty 4, League 3, the rest 1-2.)

## Draft: hull roster (42)

| Maker | Light | Medium | Heavy | Capital |
| --- | --- | --- | --- | --- |
| Charter | Courier Skiff | Light Freighter, Corvette | Long Hauler | Bulk Carrier |
| Federation Navy | Cutter, Torpedo Boat | Kestrel Frigate, Patrol Corvette | Destroyer | Cruiser |
| Dynasty | Raider | Corsair, Galley Frigate | Boarding Galleon, Siege Monitor | Throne Galleon |
| Clan Karabey | Lancer, Horse Gunboat | Clan Frigate | | |
| Merchant League | Courier | Fast Trader, Convoy Escort | Galleass, Treasure Barge | Merchant Carrier |
| Imperial Remnant | Interceptor | Legion Frigate | | Old Throne Cruiser |
| The Faithful | Pilgrim Skiff | Rift Frigate | Cathedral Ark | |
| Miners' Compact / belt | Light Gunboat | Claim Miner, Salvage Freighter | Ore Barge | |
| Free Ports / pirates | Raider | Marauder | Pirate Frigate | |
| Nomad arks | Ark Skiff | Herd Tender | | Ark |

## Roles and class words (picked 2026-12-05, Vishnu)

Every hull shows its **model name** (from its maker) on top and its **class word** on the line below. Class words never double as names. Ladders are shared game-wide; each faction adds 1-2 signature hulls with one-off names.

| Ladder | Light | Medium | Heavy | Capital |
| --- | --- | --- | --- | --- |
| Warship | Gunboat | Frigate | Destroyer | Cruiser |
| Hauler | Rig | Freighter | Bulk Freighter | Superfreighter |

- **Gunboat:** cannons only, no turrets, made to strafe; jumps alone (Fay, Mersham, Light Gunboat). Small ships lean on cannons, big ones on turrets.
- **Destroyer:** one big forward gun or torpedoes; kills big ships. Comes stock with a torpedo rack. Launchers need only weapon space, so any rung with room can fit them.
- **Hauler:** one ladder. No runner role; the Merchant League sells the fastest variants and some endgame haulers as specials.
- **Fighters:** live in bays only; launch and intercept, can't jump alone. Bays are an outfit on any frigate-size or bigger hull (1-2 fighters); dedicated carrier hulls (heavy, capital) hold many.
- **Boarders:** a fit (marine barracks + grapple outfits on frigate+), not a ladder. Dynasty sells boarding hulls as signatures.
- **Dredgers** (mining, salvage): a fit on a hauler (mining laser, tow rig, salvage arm). Miners' Compact and belt sell signature work hulls.

Today's names to change: Corvette -> a Frigate; Long Hauler -> a Bulk Freighter with a Charter model name; "skiff", "lancer", "interceptor" are model names or go. Model names are picked per zone (see above).
