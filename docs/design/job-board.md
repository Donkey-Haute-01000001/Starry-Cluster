# Job board

Status: **signed and built 2026-12-04** (dev) (Vishnu 2026-12-04: "this game has to be playable like Endless Sky." ES gap #1).

## Problem

After the starter run Charlie says "The board's open: pick your own runs from here." There is no board.
Jobs today are scripted one-offs: starter water, the Red Stork bounty, the weekly sealed crates, the bar captains.
Once those are done, the only money is the open market. ES never runs dry: every port always has work.

## How others do it

- **Endless Sky:** every planet has a Job Board, regenerated each time you land. Cargo runs (tons, destination, pay) and passenger runs (bunks). Pay scales with jumps and tons. Some have a deadline ("rush"), some are illegal. Abandon any time; the cargo is lost, no fee. Destinations marked on the map. Only limit: hold and bunks.
- **Mount & Blade:** lords and guildmasters give quests; a few per town, refresh over days. Each states giver, task, reward, days left. Failing costs relation with the giver, not money. Time pressure is gentle: deadlines are long.
- **Escape Velocity:** mission computer per planet, a few randomized cargo/courier runs, fixed pay table by distance, deadlines with a pay penalty.

## Genre baseline

Every game like this has:
- Work at every port, always (never an empty board)
- Pay that scales with distance, tons and danger, so a long Marcellus run beats a hop in the core
- Destination shown before you take it, and marked on the chart once taken
- Hold space as the natural limit
- Abandon a job
- Some variety: different cargo, the odd dangerous or illegal run

We have: cyan job cards with five facts + TAKE IT (`station_ui._job_cards`), pickup/delivery on dock (`Career.on_dock`), job cargo in its own HOLD column, chart arrow to the current job, journal JOBS tab.
We lack: generated jobs, a refresh rule, a pay formula, abandon.

## Proposal (small)

1. Each station posts **3-5 runs**, regenerated at the start of each week (same seed per station + week, so docking twice shows the same board).
2. Runs follow the economy rule: the cargo is something this station **makes**, going to a station that **wants** it. Loaded on TAKE IT (cargo goes straight in the hold).
3. **Pay** = tons × rate × jumps, ×1.5 if it touches Marcellus. Rate tuned so a board run beats trading the same tons by a little: certainty is the point.
4. Cards keep the five facts: WHAT (tons, good), WHERE (from, to), PAY, WHEN, RISK.
5. Taken jobs stay on top, cyan, with their next step; chart arrow + flight pin point at the next one.
6. Scripted jobs (bounty, sealed crates, bar) stay as they are, on the same card list.
7. Tests: a `Checks.check()` that every station has 3-5 runs, all fit the makes/wants rule, and pay grows with jumps.

## Open questions (cards, one at a time)

1. ~~Job types~~ **Picked: cargo + passengers.** Every hull gets bunks (crew needed + spare); spare bunks carry fares. Barracks and luxury bunk room outfits come with the outfitter. Crew affecting handling is a Crew mechanic, not this board.
2. ~~Refresh~~ **Picked: weekly** (new runs when the week ticks over).
3. ~~Deadlines~~ **Picked: some rush runs.** A few runs pay more, drop to base pay if late, never fail. Card says RUSH, no day count.
**Clock (picked 2026-12-04):** one day = 3 min of flight (was 60 s), so a week = 21 min. Loan, wages and rush timing retuned after timing real runs.
4. ~~Abandon~~ **Picked: it goes on your bill** (Vishnu: "throwing away cargo has to be punished... they tack it onto your bill"). Drop at any station: no pay, and the cargo's value (or the fare, for passengers) goes on the lien. Paid off: taken from credits.
5. ~~Who posts~~ **Picked: Charter Dispatch, everywhere.** Each card is a dispatch slip naming the shipper.

All questions answered; mock signed 2026-12-04.

## As built

- Pay per ton = good's base x 0.5 + 20 x (jumps + 1); x1.25 touching Marcellus; fares 150 x (jumps + 1); rush x1.5, window half a day per leg. Constants `Data.BOARD_*`.
- Light freighter: 4 bunks, 1 crew.
- Station page: CHARTER DISPATCH on the JOBS line (runs, best pay, OPEN); open, runs list as inset cards and the market steps aside. Held run: DROP IT shows the lien cost.
- Nothing overlaps: cards and rows tighten when the page is full, then held jobs fold into "+N MORE JOBS IN THE JOURNAL (J)". Text cut with ".." (`UIStyle.fit`).

## Later (not this build)

- **Merchant League boards** past the Wall: League stations post their own runs. Buying your way into the League = a possible positive Merchant endgame (Vishnu 2026-12-04, "maybe"). Goes with open play after the gate (ES gap #4).
