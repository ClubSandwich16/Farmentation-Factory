# Night of 2026-12-14: dairy, part 2 (milk powders)

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Dairy, part 2: UF and spray dryer (milk powder, whey protein concentrate)"**, and ticked it off.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Milk powders research** (after Dairy; 20 cheese + 40 planks + 30 bricks, or 120 RP).
- **Two new buildings on the Dairy tab:**
  1. **Ultrafiltration skid** (2×3, $450, key 5): 40 whey in the back → 8 **whey concentrate** out
     the **front** and 32 **permeate** out the **left side**, both by pipe. (UF pushes whey through
     membranes: the protein stays behind, water and milk sugar pass through as "permeate".)
  2. **Spray dryer** (3×3, $600, key 6): steam on its **right side**. Click it to pick:
     40 skim milk → 4 **milk powder**, or 20 whey concentrate → 2 **whey protein**. The powder
     comes out the front on a belt.
- Whey is now worth processing: the cheese vat's whey can go all the way to whey protein.

## How to try it

On a save with Dairy (F9 / Cmd+O), press **T** and research **Milk powders**, then **Tab** to **Dairy**.

1. **Milk powder:** pipe milk into a **Cream separator**. Pipe its front (skim) into the back of a
   **Spray dryer**, pipe steam from a **Boiler** into the dryer's right side (R before placing to turn
   it), and put a belt on its front. Pipe the separator's cream (left side) to a Butter churn or a
   Liquids buyer so the separator doesn't stop.
2. **Whey protein:** pipe a **Cheese vat**'s whey into an **Ultrafiltration skid**. Pipe its front
   (concentrate) into a second Spray dryer, click the dryer and pick *Spray-dry whey concentrate*.
   Pipe the skid's left side (permeate) to a Liquids buyer.

Look for: the skid's row of white membrane tubes between a gauge and a sight glass; the dryer's round
chamber with its atomizer wheel, a duct to a small cyclone, and three powder bags. **B** (search
"powder" or "whey") shows the routes; **L** shows rates.

## Your calls

- **Permeate is nearly worthless ($0.05).** In real dairies it is lactose, which gets crystallised
  or fermented. It could feed the fermenters later (lactose → ethanol or lactic acid) so it isn't just
  a drain. Say if you want that.
- **A separate research.** I made Milk powders its own technology after Dairy, paid in cheese, so it
  is a step up rather than more buttons in the same tech. Easy to fold into Dairy if you'd rather.
- **No evaporator.** Real plants concentrate milk in an evaporator before the spray dryer. I left it
  out to keep the chain short; the dryer's steam stands in for both.
- **The Dairy tab now has six buildings.** The Eggs line (next on the roadmap) would make it eight if
  it shares the tab ("Dairy & eggs"), or a 16th tab if not. Your preference?
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
