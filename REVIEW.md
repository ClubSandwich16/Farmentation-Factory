# Night of 2026-12-08: animals as products

No new comments from you on the design doc. M11 is finished, so tonight I did the next open line in
the roadmap, the first M12 task: **"Animals as products: barns raise live cattle, hogs and broilers
that go to a processing plant"**. It's ticked in the roadmap.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Live animals.** Barns now raise animals instead of handing out meat:

  | Building | New recipe | In | Out | Time |
  | --- | --- | --- | --- | --- |
  | Pig barn | Raise a hog (replaces "feed the pigs") | 4 corn + 4 soybean or germ meal + 10 water | 1 market hog + 2 manure | 30 s |
  | Cattle barn | Finish a steer on distillers grains | 10 DDGS + 40 water | 1 fed steer + 6 manure | 60 s |
  | Cattle barn | Finish a steer on corn and gluten feed | 6 corn + 6 gluten feed + 40 water | 1 fed steer + 6 manure | 60 s |
  | Chicken coop | Raise broilers | 4 corn + 2 soybean meal + 5 water | 1 crate of broilers + 1 manure | 20 s |

  Milk and eggs are unchanged and stay the default recipes for the cattle barn and coop.
- **Packing plant** (3×3, $600, white building with carcasses on a rail and a cold room). It
  processes 1 hog → 2 pork (6 s), 1 steer → 6 beef (12 s), or 1 crate of broilers → 6 chicken (4 s).
  It starts on hogs. This is the simple, one-building route. The beef, pork and poultry lines
  later in M12 will add the real unit operations with hides, offal and feathers.
- **Manure goes out the back** of barns and coops, the way mills send co-products out the back.
  Before tonight it shared the front belt with the product, and it jammed the chute into the
  packing plant.
- **Animals tab** in the build menu (Tab cycles to it after Crush). It holds the barns, the coop,
  the manure spreader and the packing plant. Everything comes with **Livestock**, so a save that
  already has Livestock gets the packing plant right away.
- New items: Fed steer ($70), Market hog ($20), Crate of broilers ($14), Beef ($15), Chicken ($3),
  with new icons. Pork is unchanged ($12). Processing always pays more than selling the animal live.

## How to try it

Use a save that has Livestock researched (F9 or Cmd+O to load), or research it with T.

1. **Tab** to the **Animals** tab. Place a **Pig barn** with water piped into its back edge, and
   chute corn and soybean meal in.
2. Run a belt from the barn's **front** into a **Chute** pointing into a **Packing plant**. Hogs (pink,
   four legs) ride the belt; pork comes out the plant's front.
3. Put a second belt on the barn's **back** edge, beside the water pipe, to carry manure to a
   **Manure spreader**.
4. Click a **Cattle barn** and pick *Finish a steer…*, or a **Chicken coop** and pick *Raise
   broilers*. Then click the packing plant and pick the matching recipe.
5. **B** (planner): search "Beef" or "Chicken" to see the chain back to the fields.

## Your calls

- **Existing pig barns now make hogs, not pork.** On your current save, pork stops until you build
  a packing plant after the pig barns. The Farm shop order still works the same way after that. If
  you'd rather keep direct pork as an early shortcut, I can bring it back as a second, slower recipe.
- **Manure out the back may change your layouts.** If you had manure riding the front belt to a
  spreader, move that belt to the back edge. A barn with nowhere to put its manure fills up and stops.
- **One packing plant does all three animals**, and you switch recipes by clicking it. Real plants are
  one species each. Should I split it into a beef plant, a pork plant and a poultry plant? The
  coming beef, pork and poultry lines would do that anyway.
- **Broilers come from the chicken coop** (layers' house) for now. Should they get their own
  broiler house?
- The amounts and prices are first guesses. Should the meat go somewhere besides the market stall?
  A meat order, say a butcher's counter in Millbrook, would make a natural next step.

## Still open

The unit test run still prints a "resources still in use" / leaked-instances warning at exit. It
only happens in tests, it's harmless, and it was there before tonight. The game's smoke run is clean.
