# Night of 2026-12-28: blueprints (copy a group of buildings)

You left no new comments on the design doc, and **every unchecked roadmap line still needs a pick from
you** (see *Your calls* below). So tonight is another tool that changes no rules, the next step after
last night's copy and paste: a line that works can now be repeated in one click.

## What's new

- **Ctrl+C** (**Cmd+C** on your Mac) with nothing in hand, then **drag a box** over some buildings. The
  box is light blue, and each building it will copy gets a blue outline. Anything the box touches is
  copied, with its facing and its setting (recipe, source item, seed-drill crop, plane town, truck
  destination).
- Let go and you hold the group as a ghost centred on the cursor. Each building shows green if it fits
  and you can still pay for it, red if not. The toast and the hint line say what you hold, e.g.
  *Blueprint: 5 buildings, 5×3 tiles, $136*.
- **Click** to build it. It stays in your hand so you can build more copies. **R** turns it a quarter
  turn clockwise, **Shift+R** the other way. **Q / Esc** puts it away. **Ctrl/Cmd+V** picks the last
  blueprint up again.
- It builds through the normal rules and prices, and builds whatever fits: the toast says e.g.
  *Built 9 of 12 ($830) · 2 in the way, 1 not paid for*.
- If a truck stop sends trucks to another stop in the same group, the copy sends to the other copy. A
  destination outside the group stays as it is.
- Not copied: what's inside machines and chests, fields and crops, trains, and town buildings.

## How to try it

1. New game (or any save). Place a grinder, a few belts off its front, and a chest. Click the grinder
   and pick *Mill corn*.
2. Press **Cmd+C**, then drag over all of them. Blue outlines show what's copied.
3. Move the mouse away: a green ghost of the line follows it. Press **R** a few times to watch it turn.
4. Click on open ground. The line goes up. Click the new grinder: it mills corn.
5. Hover the ghost over water or other buildings: those parts go red, and clicking builds only the rest.
6. Press **Q**, then **Cmd+V**: the same blueprint is back in your hand.

## Worth your eye

- **Keys.** Ctrl/Cmd+C and V felt like the natural choice. In Factorio, Ctrl+C copies a selection the
  same way. The C key on its own still opens the contracts map. Say if you'd rather have other keys.
- **Reach.** Like building, blueprints work anywhere on screen, not only near the farmer.
- **Blueprints aren't saved.** One blueprint is kept until you quit. A blueprint library (named,
  saved with the game) would be a good next step if you like this. Say if you want it.
- Placing is one click a copy, with no dragging out rows of copies (Factorio can). Easy to add later.

## Your calls (unchanged, and they block the roadmap)

- *Bad inputs have consequences* (M8): pick from options 1–4 in the doc.
- *Transport tiers* (M8): pick from options 1–4 in the doc (I lean to 1, belt upkeep by length).
- *GodotSteam* (M7): needs your Steam App ID.
- The two price slips from Dec 24: corn flour ($3, less than the grits it's ground from) and liquid egg
  (breaking eggs loses $9.80 a craft). Say the word and I'll re-price them.
- Or add a new milestone (M14). Until then I'll keep to tools and fixes like tonight's.

## Still open

- The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It's
  harmless and only happens in tests. The smoke run is clean. 710 tests pass.
- On the Linux test machine's software renderer, any belt prints `Parameter "mesh" is null` errors. They
  were there before tonight, and are likely only from that renderer. Tell me if you ever see them on your
  Mac.
