# Night of 2026-12-17: flour mill

No new comments from you on the design doc. Tonight I did the next open line in the roadmap, M13's
**"Wheat flour mill: tempering, break and reduction rolls with sifters, millfeed"**. All of it is in, and
I ticked it off.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- **Flour mill research** (after Pipes and pumps; 60 flour + 40 planks + 30 bricks, or 80 RP).
- A new **Mills** tab (after Crush) with four buildings, keys 1 to 4:
  1. **Tempering bin** (2×2, $200): 10 wheat + 5 water → 10 tempered wheat. Water by pipe at the back.
     Damp wheat has tougher bran, which peels off in big flakes instead of shattering into the flour.
  2. **Break roll stand** (2×2, $300): fluted rolls crack the tempered wheat into break stock.
  3. **Plansifter** (2×2, $250): click it to pick one of two jobs.
     - Break stock: 9 **middlings** come out the front and 1 bran out the back.
     - Reduced stock: 8 **flour** comes out the front and 1 **millfeed** out the back.
  4. **Reduction roll stand** (2×2, $300): smooth rolls grind middlings into reduced stock.
- From 10 wheat the mill makes **8 flour + 1 bran + 1 millfeed**. The Grinder makes 7.5 flour and
  2.5 bran from the same wheat, so the mill is worth building.
- **Millfeed feeds cows:** click a Cattle barn and pick *Feed the cows millfeed* (8 millfeed + 20 water →
  20 milk). It's cheaper than corn gluten feed but gives the same milk.
- The tab row was too wide with 16 tabs. Storage fell off the right edge of a 1600 px window. The tab
  buttons are a little narrower now, so all of them fit.

## How to try it

Press **T** and research **Flour mill** (or press F9 / Cmd+O to load a save that has Pipes). Then press
**Tab** until you reach **Mills**.

1. **Temper:** place a **Tempering bin** (1). Pipe water into one back tile and put a belt with a Chute
   into the other back tile. Belt your wheat in.
2. **Break:** belt the bin's front through a Chute into a **Break roll stand** (2), and its front into a
   **Plansifter** (3) the same way. Put a belt on the sifter's back to catch the bran.
3. **Reduce:** belt the middlings into a **Reduction roll stand** (4), then into a second **Plansifter**.
   Click the second sifter and pick *Sift reduced stock into flour*.
4. Flour comes out the front, ready for the Oven or a flour contract. Belt the millfeed off the back to a
   Cattle barn and click the barn to pick *millfeed*.

Look for: the bin's blue spray ring over damp grain; the ridged rolls on the break stand and the shiny
smooth ones on the reduction stand; the sifter's nested sieve frames and corner hanging rods. **B**
(search "flour" or "middlings") shows the routes; **L** shows rates.

## Your calls

- **80 % flour is generous.** Real roller mills get about 72–76 % flour from wheat. I used 80 % so the
  mill clearly beats the Grinder's 75 %. Another way to reward the mill would be a better flour (e.g.
  "bread flour" that bakes more bread), keeping real yields. Tell me if you'd prefer that.
- **One sifter building, two jobs.** You click the second Plansifter to switch it to flour, the same way
  you set up the feed-mill line. If you'd rather sifters pick their job from whatever arrives, that
  change would fit both mills.
- **A new Mills tab.** I didn't use Production because it would go past ten buildings. The plan is to
  put the corn dry mill (the next roadmap line) here too. To fit 16 tabs across the window I made the tab
  buttons narrower (80 px, 12 pt text). On a narrow window it may be time for two rows of tabs or a dropdown.
- **Already there before tonight:** on the Logistics tab, the building row plus the Hoe and Plant buttons
  are wider than the window. The Airport button reaches the edge and Hoe/Plant go past it. I left that
  alone, but it's worth a look.
- **Gated behind Pipes, not Livestock**, so bakers can build the mill before they have animals.
  Millfeed only matters once you have a Cattle barn. Until then it sells at a Market stall.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests and
is harmless (it was there before tonight). The game's smoke run is clean.
