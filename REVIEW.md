# Night of 2026-12-13: dairy, first part

No new comments from you on the design doc. Tonight I started the next open line in the roadmap,
**"Dairy: separator, HTST pasteurizer, cheese vat and whey, butter churn, UF and spray dryer"**.
It was too big for one night, so I did the separator, pasteurizer, cheese vat and butter churn, ticked
that part off, and added **"Dairy, part 2: UF and spray dryer (milk powder, whey protein)"** as a new
unchecked line right under it.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Dairy research** (after Livestock; 60 corn + 40 planks + 30 bricks, or 100 RP).
- **A new Dairy tab** after Rendering. Tab buttons are a little narrower again so all 15 fit across
  1600 px.
- **Four buildings**, all taking milk by pipe at the back:
  1. **Cream separator** (2×2, $350, key 1): 20 milk → 16 **skim milk** out the **front** and 4
     **cream** out the **left side**. Pure liquids, no belts.
  2. **HTST pasteurizer** (2×3, $400, key 2): 20 milk + 2 steam on its **right side** → 20
     **pasteurized milk**. (HTST = "high temperature, short time": 72 °C for 15 seconds.)
  3. **Cheese vat** (3×3, $500, key 3): 40 pasteurized milk → 4 **cheese** on a belt and 36
     **whey** in a pipe, both at the front. Slow: 30 s a batch. It refuses raw milk.
  4. **Butter churn** (2×2, $300, key 4): 20 cream → 5 **butter** on a belt and 15 **buttermilk**
     in a pipe, both at the front.
- Every dairy liquid sells at the Liquids buyer; cheese and butter ($28 each) sell at a Market stall.

## How to try it

On a save with Livestock (F9 / Cmd+O), press **T** and research **Dairy**, then **Tab** to **Dairy**.

1. Give a **Cattle barn** water and feed and set it to milk; pipe the milk from its front.
2. **Butter:** pipe milk into the back of a **Cream separator**. Put a pipe on its **left side**
   (as it faces; R before placing) into the back of a **Butter churn**; a belt at the churn's front
   takes the butter, a pipe takes the buttermilk to a **Liquids buyer**. Pipe the separator's
   front (skim) to a buyer too, or it stops when the skim has nowhere to go.
3. **Cheese:** pipe milk into an **HTST pasteurizer**, steam from a **Boiler** into its right side,
   and its front into a **Cheese vat**. Belt the cheese off the front; pipe the whey to a buyer.

Look for: the separator's disc stack with a cream spout and a skim spout; the pasteurizer's plate pack,
coiled holding tube and green diversion valve; the vat's two curd wells with knives and a row of
cheese wheels; the churn drum with butter blocks. **B** (search "cream" or "cheese") shows the routes;
**L** shows rates.

## Your calls

- **Raw milk into the separator.** Real plants usually separate warm raw milk, then pasteurize cream
  and skim separately. I kept one pasteurizer recipe (whole milk) so the cheese chain is short. Say if
  you want the pasteurizer to also take cream or skim.
- **No rennet or culture.** The cheese vat runs on milk alone. Rennet is a nice tie-in (most of it is
  now made by fermentation, so it could come from the Enzymes line), but that would put cheese behind
  the whole fermentation tree. Easy to add as a small item input if you'd like.
- **Whey and buttermilk are cheap for now** ($0.20, $0.50). Tomorrow's UF and spray dryer are what
  make whey worth something (whey protein concentrate, milk powder), as in real dairies.
- **Own tab.** I gave Dairy its own tab rather than crowding Animals. The remaining Eggs line could
  share it later ("Dairy & eggs") so the tab count stops growing.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
