# Night of 2026-12-24: market prices (and the roadmap needs you)

No new comments from you on the design doc. **Every unchecked roadmap line is now waiting on you:**

- *Tune air freight* (M8): you said "later".
- *Bad inputs have consequences* (M8): pick from options 1–4 in the doc.
- *Transport tiers* (M8): pick from options 1–4 in the doc (I lean to 1, belt upkeep by length).
- *GodotSteam* (M7): needs your Steam App ID.

M9 to M13 are all ticked. So tonight I didn't start new content you hadn't asked for. Instead I built a
tool that changes no rules and that you can see: **market prices in the recipe browser and on machine
cards**. It helps players and it helps with balancing. Tell me what's next (ideas at the bottom).

## What's new

- **Recipe browser (B)**:
  - Under the item's name: *Sells for $4 each at a Market stall*, *Sells for $0.90 a unit at a Liquids
    buyer*, *Nobody buys it*, or what a supply tank charges (hexane).
  - Every recipe under *Made by* and *Used by* ends with the money it adds per craft, e.g.
    *(+$8 a craft)* or *(−$10 a craft)*.
  - Every plan ends with *At market prices, a minute: inputs $95 → $240 product + $45 by-products =
    +$190 added* (that's 60 frozen fries a minute).
- **Machine hover card**: *At market prices: +$6.20 a craft, +$93 a minute flat out* for the recipe
  it's running.
- **How it prices things:** an ingredient is worth what you could sell it for instead, so turning $10
  of corn into $8 of meal shows −$2. Ingredients nobody buys cost what a supply tank charges, or nothing
  (water, steam, process streams). Products are worth their Market stall or Liquids buyer price.
  Contracts usually pay more, so a "losing" step can still be worth it for a contract.

## How to try it

1. Press **B**, search "frozen fries". Look for the *Sells for* line, the *(+$8 a craft)* after the
   freezer recipe, and the *At market prices* line under the plan. Change *Plan for* and watch it scale.
2. Search "corn grits": the plansifter makes +$17 a craft, but the reduction rolls' *Grind grits*
   loses $10 a craft.
3. Hover any running machine: the new last-but-one line of the card is the margin.

## Your calls: 14 recipes sell for less than their ingredients

I changed no prices. This is the list, worst first (market prices, per craft):

| Loses | Recipe | Machine | Why |
| --- | --- | --- | --- |
| −$10.00 | Grind grits into corn flour | Reduction roll stand | Grits $5, corn flour $3. **Looks like a price slip**: corn flour at $5 or more would fix it |
| −$9.80 | Break whole eggs | Egg breaker | 6 eggs ($18) → 12 liquid egg (about $0.60 each) + 1 shell. **Probably a slip**: raise liquid egg to about $1.50 |
| −$4.00 | Dry germ | Dryer | Germ $3, dried germ $2 |
| −$3.50 | Press germ | Oil press | Germ $12 in, meal and crude oil $8.50 out |
| −$3.00 | Dry gluten | Dryer | 2 gluten ($8) → 1 gluten meal ($5) |
| −$3.00 | Prepress germ flakes | Screw press | Germ press cake is cheap; the extractor earns it back |
| −$2.00 | Press germ flakes | Screw press | |
| −$2.00 | Prepress canola flakes | Screw press | The extractor earns it back |
| −$2.00 | Mix cattle mash / hog mash | Batch mixer | Midway: the pellet mill and screener earn it back |
| −$1.00 | Crack and dehull soybeans | Cracker-dehuller | Midway |
| −$1.00 | Sift break stock | Plansifter | Midway: flour pays later |
| −$1.00 | Burn limestone into quicklime | Lime kiln | Midway: the sugar line earns it back |
| −$0.40 | Cook offal | Rendering cooker | Close to even |

The midway steps are fine: a whole chain still earns (the planner's *added* line shows it). The first
two are real problems: there's no reason to grind grits or break whole eggs. Say the word and I'll
re-price corn flour and liquid egg. Or tell me a rule, e.g. "every step should add at least 10%".

## Ideas for what's next (pick any, or add your own)

- **Answer one of the four waiting roadmap lines** above. That's the quickest way to unblock me.
- A **frozen-food order**: a town that buys frozen fries, cheese and egg powder by truck or train.
- A **price pass** across all 13 milestones, using tonight's report.
- **M14**: a new milestone of your choosing (e.g. brewing and malting, a cannery, a juice line).

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before). The game's smoke run is clean.
