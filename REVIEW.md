# Night session — 2026-12-01 (playtest round 1)

Thanks for playing! Your notes are now milestone **M8 Playtest round 1** in the design doc's
Roadmap, one line each. Tonight I did the quick, clear-cut ones. The earlier review notes
(main menu, tutorial, achievements, builds) are in git history: `git log REVIEW.md`.

## 1. Tutorial card no longer covers the crafting panel

When you open hand crafting (E), the tutorial card slides to the right of it, and back when you
close it.

## 2. Inserters: turning and seeing which way they work

- **It looked turned 90° when placed:** the preview drew the arm mid-swing (pointing sideways), but a
  placed inserter rests with its arm on the pick-up side. The preview now matches.
- **Clear direction:** while you hold an inserter, or hover one with nothing in hand, an **amber box**
  shows where it takes from and a **green arrow** shows where it drops to.
- **R turns a placed one:** with nothing in hand (Q), hover any 1-tile building (inserter, belt…) and
  press **R** (Shift+R the other way). It has to be within your farmer's reach.

**Try it:** place a chest, an inserter and the hand mill in a row; hover the inserter, press R a few
times and watch the arrow.

## 3. Getting things back off belts and buildings

- **Hold F** over a belt (nothing in hand) to pick its items up into your pockets.
- **Removing** something (right click) now gives you what it held: items on that belt tile, a
  machine's ingredients and products, a chest's contents, an inserter's hand. If your pockets are full,
  what doesn't fit is lost (I'd like your view: should removal be refused instead?).

## 4. Wildlife and defences: back as they were

I took them out, then put them back after your second message: boars and deer, fences, gates, traps,
scare turrets and the sprayer are all as before. Saves from the in-between build load fine.

The scare turret is gone (your call). Old saves just lose any they had.

## 5. The hand mill needs turning (water wheel and shafts)

The hand mill no longer works on its own. Two ways to turn it:

- **Crank it:** stand right next to it, hover it and **hold G**. A yellow arrow circles it while you crank.
- **Water power:** build a **Water wheel** (Production tab) on a river or lake shore with its **back to
  the water** (R to turn it before placing; it won't place otherwise). Lay **Drive shafts** from the wheel
  to the mill. The rods show sliding marks and the wheel spins when it's working.

Numbers: a wheel gives **2**, a hand mill uses **1**, so one wheel runs two mills at full speed; a third
mill makes all three slow to 2/3. Two mills touching don't pass power to each other: use shafts.
Hover a mill or shaft to see how it's powered.

**Try it:** New game, find water near the start (M for the map), build wheel → shafts → mill, put wheat in.

**Your call:** "turning line": I called it a *drive shaft*. Should it be something else (line shaft,
belt drive)? Should later machines (the grinder, wet mill) also need shaft power, or move on to
something like steam or electricity?

## 6. Drag items into machines and chests

Click a machine: its panel now shows **Ingredients** and **Products** as slots (chests show
**Contents**). **Drag** a stack from your inventory onto the slots to put it in, drag back out to take
it, or **Shift+click** a stack to send the whole stack across. Machines only accept what their recipe
uses. The old "Put ingredients in" / "Take out" buttons are gone.

**Try it:** click your hand mill, drag wheat in, crank it (G), drag the flour out.

## 7. Belts straight in and out of machines; inserters come later

- **Out:** every machine now has an **output side**, the side it faces, marked with a **pale notch**.
  Anything it makes goes onto a belt touching that side by itself.
- **In:** the new **Chute** (Logistics tab, available from the start) sits at the end of a belt and
  drops items into the machine it points at, only what that machine uses (so a mixed belt is fine:
  the rest waits). Chutes also feed chests, labs and the contract board.
- **Inserters** are now locked behind a new research, **Mechanical arms** (after Co-product
  recovery), for handling final products.
- The tutorial's inserter step is now *Belts and chutes*.

**Try it:** belt → chute → hand mill (facing a belt) → belt. Crank it or add a wheel and watch flour
come out onto the belt.

**Second outputs:** the hand mill, grinder and wet grinder now send the main product out of the
front (pale notch) and **co-products out of the back** (tan notch): flour one way, bran the other.
If nothing takes the bran at the back, it fills up and the mill stops, so co-products still need a
plan. Other machines have one product and use the front only.

## 8. Irrigation trenches

**Trench** (Farming tab, available from the start): place a line of trench tiles starting right next to
a river, lake or pond. Water runs along it (it turns blue), up to **24 tiles** from the water, and
slowly wets fields within **2 tiles** of it, up to 75% moisture. It's free but gentle; sprinklers on
pipes (later) water harder. You can walk over trenches.

**Try it:** find water near your farm (M), dig a trench to the field, press **O** to watch the moisture
go up over a day or so. Hover a trench to see whether water reaches it.

**Your call:** should trenches cost something (dig time, like gathering), or need the hoe? Right now
you place them like any building.

## 9. Contracts map (C)

Press **C**. Contracts are now a **tree**: green = done, amber = open, grey = locked; the yellow
outline is the one you're working on. Click a box for details, **Work on this one**, and **Hand over
from your inventory**: no building needed. (The Contract board still works if you want to feed
contracts automatically with a belt and a chute.)

What contracts open:

- **Farmer upgrades:** First harvest → longer reach; Flour → faster walking; Bakery → faster hand
  crafting; Nothing goes to waste → faster gathering.
- **Research:** Pipes need the Bakery order; Wet milling needs Corn meal; Roads need the Bran for the
  pigs; Railways need Nothing goes to waste. The research panel (T) says which contract opens each.
- **More contracts:** First harvest opens Flour and Corn meal; Flour opens Bakery and Bran for the
  pigs; Corn meal opens The first wet mill; that opens Nothing goes to waste.

Your old save loads with the contracts you'd done (in the old order) still done.

**Your call:** the tree and which contract unlocks what are my first guess. Tell me what should open
what, and what other farmer upgrades you'd like (bigger pockets, a cart, a bike…). Delivery by
truck/train/boat/air is on the roadmap for later.

## 10. Money and research points

As you described: **contracts pay money and research points (RP)**, and **building costs money**.

- Money and RP are shown **top right**. A new game starts with **$250**.
- Every building has a price on its toolbar button (belt $2, chute $5, hand mill $30, water wheel $50,
  lab $80, steep tank $150, locomotive $600 …). Removing a building gives the full price back. If you
  can't afford it, the ghost goes red and a message says what it costs.
- Contracts pay from $150 (First harvest) to $1,200 (Nothing goes to waste), plus 10–60 RP. The
  contracts map shows each one's pay.
- **Research (T):** each technology has a **Buy: N RP** button. Labs still work as the other way in
  (feed them items).
- **The backup income:** a **Market stall** (Storage tab, $50). Drop goods in by hand or with a belt and
  chute and it sells them for a little money each (wheat $1, flour $3, bread $6, starch $6 …).

Your existing save gets $250 plus what its finished contracts would have paid.

**Your call:** all the numbers are first guesses: starting money, prices, contract pay, RP costs, market
prices. Play a bit and tell me where it feels too tight or too loose.

## What's next in M8 (bigger ones, need some design first)

- Inserters much later; transport tiers (belts short, trucks medium, trains long).

**Housekeeping note:** the unit test run prints a "298 ObjectDB instances were leaked at exit" warning.
It's been there since the sound work (harmless, test-only; the game itself exits clean). I'll track it
down on a quiet night.
