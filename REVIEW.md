# Night of 2026-12-27: copy and paste for buildings

You left no new comments on the design doc, and **every unchecked roadmap line still needs a pick from
you** (see *Your calls* below). So tonight is another tool that changes no rules: setting up a row of
machines no longer means opening each one's panel.

## What's new

- **Pipette (Q).** With nothing in hand, point at a building and press **Q**. You now hold the same
  building, facing the same way, with the same setting. The building menu jumps to its tab, and the hint
  line says what it will be set to, e.g. *Grinder (Mill corn) · Click/drag place*. Each one you place
  gets that setting. Q again (or Esc) puts it away, as before. Esc over a building does **not** pipette.
- **Copy settings: Shift+right-click** a building. A toast says what you copied, e.g.
  *Copied Fermenter: Ferment molasses*.
- **Paste: Shift+left-click** another building, or hold Shift and drag across a row. A toast says how
  many changed. While you hold Shift, the building under the cursor gets a green ring if the setting
  fits and a red ring if it doesn't.
- What counts as a "setting": a machine's recipe, an item source's item, a seed drill's crop, an
  airstrip's or airport's town, and a truck stop's destination.
- A recipe pastes onto any machine that can run it (a hand mill's *Mill corn* onto a grinder), but only
  once that recipe is researched. A truck stop's destination never pastes onto that stop itself.
- Pasting a new recipe works exactly like picking it in the panel: a craft under way is lost, and
  ingredients the new recipe doesn't use move to the output.

## How to try it

1. New game (or any save). Place three grinders. Click one and pick *Mill corn*.
2. Shift+right-click that grinder. Hold Shift and move over the others: green rings. Hover a belt: red.
3. Shift+drag across the other two. The toast says *Pasted Grinder: Mill corn onto 2 building(s)*.
   Click one to check.
4. With nothing in hand, point at a grinder and press **Q**. Place a few more: they all mill corn.
   Point at a fermenter or a cattle barn and press Q: the menu jumps to its tab.

## Worth your eye

- **Keys.** Q and Shift+click are what Factorio uses, so they should feel familiar. Q only picks a
  building when your hand is empty, so it still puts things away as before. Shift+right-click no longer
  removes a building (it copies instead). Say if you'd rather have other keys.
- **Reach.** Copy and paste work anywhere on screen, like the building panel, not only within the
  farmer's reach. Tell me if you'd rather limit it.
- With a building panel open, the first Q may just close the panel; press it again to pick up the building.

## Your calls (unchanged, and they block the roadmap)

- *Bad inputs have consequences* (M8): pick from options 1–4 in the doc.
- *Transport tiers* (M8): pick from options 1–4 in the doc (I lean to 1, belt upkeep by length).
- *GodotSteam* (M7): needs your Steam App ID.
- The two price slips from Dec 24: corn flour ($3, less than the grits it's ground from) and liquid egg
  (breaking eggs loses $9.80 a craft). Say the word and I'll re-price them.
- Or add a new milestone (M14). Until then I'll keep to tools and fixes like tonight's.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It's
harmless and only happens in tests. The smoke run is clean. 697 tests pass.
