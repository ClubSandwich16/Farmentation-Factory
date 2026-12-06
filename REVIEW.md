# Night of 2026-12-06: sunflowers, canola, and prepress–solvent crushing

No open comments from you on the design doc. Tonight I did the next M11 line, **"Sunflower and
canola as crops; corn germ joins the same line"**, and I've ticked it in the roadmap.

(I skipped the roadmap lines above it. *Tune air freight* waits for you because you said "later".
*Bad inputs* and *Transport tiers* wait for you to pick from the options in the doc. GodotSteam
waits for the Steam App ID.)

## What's new

- **Two new crops: canola and sunflowers.** P cycles wheat → corn → soybeans → canola → sunflowers.
  - **Canola** is a cool-season crop. It grows fastest in spring, slower in summer, picks up again in
    fall, and likes moist ground. You'll see it flower in yellow clusters, then set thin tan pods.
  - **Sunflowers** like summer and take drier ground (ideal moisture 25–55%). They grow tall and open
    a big yellow head, which turns brown and nods when ripe.
- **Prepress, then solvent.** This is how real canola and sunflower plants run (from the Process
  flows tab). High-oil seeds are pressed first, then the press cake is extracted with hexane:

  seed → **Conditioner-flaker** (+ steam) → **Screw press**, which sends most of the oil out the
  front as a fluid and the **press cake** out the front onto a belt → **Solvent extractor** (cake +
  hexane) → miscella to the **Miscella stripper** (the rest of the oil, with hexane back off the
  left) and marc to the **Desolventizer-toaster** (meal, plus a little hexane back).

  | 10 seeds of… | Crude oil | Meal |
  | --- | --- | --- |
  | Soybeans (solvent only) | 20 | 7 (+1 hulls) |
  | Canola | 30 (24 pressed + 6 extracted) | 6 canola meal |
  | Sunflowers | 28 (22 + 6) | 6 sunflower meal |

- **Crude canola oil** ($0.25 a unit) and **crude sunflower oil** ($0.30) sell at the Liquids buyer.
  They also feed the same degummer → neutralizer → bleacher → deodorizer line as soy and corn oil,
  ending as RBD oil.
- **Corn germ joins the line.** A new screw press recipe, *Prepress germ flakes*, turns 4 flakes into
  12 corn oil + 3 germ press cake. Extracting the cake gives 6 more oil, so **18 oil** in all against
  16 from pressing alone, plus 2 germ meal. The old full-press recipe is still there; it's simpler
  and needs no hexane.
- **New research: Oilseeds** (after Oilseed crushing; 40 soybean meal + 40 planks, or 120 RP). It
  unlocks the 16 new recipes and **gives you 20 canola seed and 20 sunflower seed**. The toast tells
  you they're in your pockets.

## How to try it

You need a save that has **Oilseed crushing** researched. Load it with F9 (or Cmd+O), or use a late
save.

1. **T** → **Oilseeds**: the card says "Gives you: 20 Canola seed, 20 Sunflower seed". Buy it with
   points or feed the labs. Check your inventory for the seeds.
2. **H** to hoe a few tiles, then **P**, and press P/R until it says canola, and plant. Do the same with
   sunflowers. At 4x speed (+) you'll see the stages: watch for the yellow flowers.
3. **Crush tab** (Tab until "Crush"): **2 Conditioner-flaker**. Click it and set *Condition and flake
   canola seed*. Pipe steam into its back and hand it the seeds.
4. **6 Screw press**, set to *Prepress canola flakes*. Pipe its front into a tank (crude canola oil),
   and put a belt with a chute into a **3 Solvent extractor** (*Extract canola press cake with
   hexane*). Hexane goes into the back; a **Solvent tank** (Fluids tab) tops it up.
5. Extractor front → **5 Miscella stripper** (*Strip the hexane from canola oil*, steam on the right):
   oil out the front, hexane out the left, back to the extractor. Marc → **4 Desolventizer-toaster**
   (*Desolventize and toast canola meal*).
6. **B** (planner): search "Crude canola oil" and plan a rate. It traces back to canola fields.
7. Click a screw press on corn germ flakes and pick *Prepress germ flakes* to compare oil with the
   full press.

## Your calls

- **Separate lines per seed.** Every seed has its own cake, marc, miscella and crude oil, so a plant
  runs one seed at a time, as real crush plants do. You switch a machine by clicking it and picking
  a recipe. If that's too many items, I could merge the cakes and marcs into one generic "press
  cake", but the oils would then have to mix.
- **What buys the meals?** Canola and sunflower meal only sell at a market stall ($3) for now. The
  next roadmap line, *Crush orders: meal and refined oil buyers, lecithin*, is where I'd give them
  buyers. Canola meal could also go into cattle feed and sunflower meal into pig feed. Say if you
  want that.
- **Sunflower hulls.** Real plants often part-dehull sunflower seed and burn the hulls in the boiler.
  I left the hulls in the meal for now. Want a dehulling step, with hulls as boiler fuel?
- **Numbers** are game-sized guesses: oil yields roughly follow real oil content (canola about 42%,
  sunflower about 40%, soy about 19%). Canola grows about as fast as soybeans (80 s against 75 s);
  sunflowers take longer (100 s), a little slower than corn.
- P cycles to canola and sunflowers before you have their seeds. Planting just does nothing without
  seeds, as it does for soybeans today.

## Still open

The unit test run still prints "23 resources still in use" at exit (test-only, harmless, there before
tonight).
