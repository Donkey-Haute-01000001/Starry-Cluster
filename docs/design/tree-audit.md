# Audit: tech tree and marine tree vs Endless Sky and Mount & Blade

2026-12-05. What we have: `roster-trees.md` (signed), `shipyard-outfitter.md` (built), Crew v1 in `combat-fitting.md` (scope locked, not built), boarding (built).

## Tech tree (hulls + outfits)

| Area | Endless Sky | Mount & Blade | Ours | Verdict |
| --- | --- | --- | --- | --- |
| Lines | Outfit lines found further out (Blaster, then Heavy, then Modified) | Gear tiers by culture, town shops vary | 11 roots, each forks into 2 faction lines of 2 steps | Good. Richer choice than ES |
| Gating | Licences for some ships (Navy, Militia), rep-based | Noble gear and troops need relation | Standing with the maker; Navy needs commission | Good. **Needs the standing system** |
| Trade-off per step | Bigger outfit = more space, energy, heat | Better gear = more cost, weight | Space and price only (no energy/heat by design) | **Gap 1**: no rule yet that a top step costs more space, so it could just be strictly better |
| Moving outfits | Uninstall to cargo or yard storage; fit on any of your ships | Inventory shared across the party | Removing an outfit sells it (75% after undock) | **Gap 2 (big)**: can't move an outfit between your own ships without losing 25% |
| Prize ships | Board and capture: the ship joins with its outfits; needs a prize crew | Capture prisoners, not gear | Boarding pays bounty / prize court, ship not kept | **Gap 3**: no keeping a captured ship. Ties to roadmap 6 (piracy) |
| Ammo | Missiles bought as ammo | Arrows bought | Torpedoes restock free at dock | Fine for approachability. Flag only |
| Roster size | ~200 ships, ~40 human | n/a | 42 hulls, 4 classes | Good |
| Carriers | Fighters in bays | n/a | Capital carriers on the roster, fighters designed but parked | Flag: carriers need sorties built first |
| Random modifiers | None | Item modifiers (rusty, masterwork) | None, by pick | Good |

## Marine tree (crew, Crew v1 + boarding)

| Area | Endless Sky | Mount & Blade | Ours | Verdict |
| --- | --- | --- | --- | --- |
| Shape | Crew is a number; no tree | Faction troop tree: recruit, branches at tier 2-3, 5-6 tiers | Spacer trains into Gunner / Engineer / Marine / Pilot; green, veteran, elite | Good, approachable. 13 troop types |
| Faction flavour | n/a | Each culture its own tree (the core of M&B identity) | One shared tree; origins add flavour | **Gap 4**: no faction-specific troops. M&B's identity lives here |
| Upgrading | n/a | XP from fights + gold per upgrade (+ a horse for cavalry) | Not specified | **Gap 5**: how a Spacer earns rank, and what it costs |
| Elite / noble line | Licences | Noble troops from notables, need relation | Open question (named elite crew) | **Gap 6**: tie elites to standing, like M&B nobles |
| Party cap | Bunks per ship | Party size from Leadership | Bunks + Crew Quarters | Good |
| Wages | Flat per crew per day | Scale by tier | x1/x2/x4 by rank; shipyard hands 120/wk = green Spacer | Good. Matches |
| Boarding strength | Crew count + hand-to-hand outfits (rifles, security stations) | Troop tier | Marines count + plan card; Armory deferred | **Gap 7**: no boarding gear in the tech tree. Armory should be a 12th root |
| Casualties | Crew die in boarding | Wounded vs killed, Surgery skill | Wounded (a week) or killed | Good. Flag: no medic/sickbay |
| Prisoners | Captured crew can be taken | Recruit or ransom | Recruit or ransom | Good |
| Morale | n/a | Food variety, pay, wins | Pay, wins, loot, losses | Idea: rations in the hold feed morale (M&B food). Flag only |
| Captains | n/a | Companions lead parties | Named captains (Fay, Mersham, Dez); bought ships have nameless hands | Good. Crew v1 assigns captains to ships |

## Fix list (each a card, one at a time)

1. **Outfit storage** **Picked: yard storage** (Vishnu 2026-12-05). REMOVE puts it in that yard's storage; SELL is separate; fit it on any of your ships docked there.
2. **Step trade-off rule** **Picked: more space and price** (2026-12-05). Step 2 about +50% effect for +30% space; top step about +100% for +60%.
3. **Armory as the 12th root** **Picked: attack + defence lines** (2026-12-05). Root: Armory (marines hit harder). Dynasty: boarding gear. Navy: security stations that hold off boarders.
4. **Faction troops** **Picked: shared trunk, faction elites** (2026-12-05). Spacer, roles and ranks shared; each origin's elite rank is its own troop (e.g. a Dynasty marine elite), hired or trained only with standing.
5. **How rank is earned** **Picked: XP from action + a fee at a dock** (2026-12-05). Fights, boardings and runs give XP; promote at any station for a fee; you pick the role at the Spacer step.
6. **Prize ships** **Picked: yes, if you can crew it** (2026-12-05). Split off a prize crew from your hands; it joins your fleet as fitted, damaged. Built with piracy (roadmap 6); lawful players sell prizes at court.

All six picked. Buildable now: 1 (yard storage). The rest wait on Crew v1, the standing system, or piracy.

Flags only: standing system (needed by 1-4 gating), carriers need sorties, sickbay, rations for morale.
