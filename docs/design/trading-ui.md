# Trading screen

Status: **draft, open questions on cards** (Vishnu 2026-12-01: "a clean, coherent trading interface so players can intuitively make bread". No new mechanics, no rewrite of the economy).

## Problem

From the 2026-11-27 playtest: "the selling and buying is way more complicated than it needs to be."
Today the market is 8 rows of name + price + hold. Nothing on a row says whether it's worth buying.
To learn that, you have to remember prices from other stations. The station screen also mixes market, ledger, jobs and Charter account on one page.

As of cda0bf7: the picked good has SELL ALL / FILL HOLD and a "sells best at X (+N / t)" line.

## How others do it

- **Endless Sky:** one table per planet. Each row: commodity, price, a colour-coded "low / medium / high" word versus the system average, what you hold, buy/sell buttons. A "Sell all" button for the whole hold. Map view shows price by colour per system.
- **Elite Dangerous:** each row shows price plus a +/- against the galactic average and a supply/demand bar. Selecting a row shows the best known place to sell it.
- **Mount & Blade:** item price turns red/green when it's a bad/good deal versus average. No numbers to compare; the colour does the work.
- **Escape Velocity:** price plus a "low / med / high" tag. That alone made routes readable.

## Genre baseline

- Each row says, at a glance, if it's cheap or dear here (a word or a colour, not maths)
- Selling what you carry shows your profit on it
- One click to sell everything / fill the hold
- Somewhere, the next step: where this sells

We have: one-click trading, paid price tracked (`Career.paid`), best buyer (`Career.best_market`).
We lack: the at-a-glance verdict on every row, and profit shown on sale.

## Proposal (small)

Same screen, same 8 goods. Each market row reads left to right as one sentence:

`WATER   42   CHEAP   →  Saltgate 52   +10/t   you have 0`

1. A verdict word per row: CHEAP / FAIR / DEAR versus the March average, coloured.
2. The best buyer and margin per ton on every row (not only the picked one).
3. When you SELL: a pop line "+320 cr profit" (or loss in red).

## Open questions (cards, one at a time)

1. Row layout: verdict word only, margin column only, or both?
2. Sort: fixed order, or best margin first?
3. Profit pop on sale: yes / no?

## Jobs (Vishnu 2026-12-01: "jobs need to be shown more prominently and dealt with in a way that gives players more certainty")

Today: jobs are a small JOBS column under the market (starter run), plus notices (bounty, shady crates, navy, bar). Taking one is a notice click; what it pays, where it goes, what it costs you if you fail, isn't in one place.

- **Endless Sky:** a Job Board screen. Each job: destination, cargo tons, pay, deadline. Accept/abandon buttons. Accepted jobs show in a list with the same facts; the map marks the destination.
- **Mount & Blade:** quest log with giver, task, reward, days left; failing has a stated cost (relation drop).

Baseline: every job card states the same five facts (what, where, pay, by when, risk if you fail), lives in one place, and stays visible until done.

Open questions (after the trading cards):
4. Where jobs live: their own tab on the station screen, or the top of the station page above the market?
5. What every job card states (the five facts, or fewer)?
