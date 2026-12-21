# TripleWare: 3 Operating System Slots for Cyberpunk 2077

A Cyberpunk 2077 (2.x) mod that raises the number of **Operating System (OS) cyberware slots from 1 to 3**,
so you can run, for example, a **Cyberdeck + Sandevistan + Berserk** at the same time.

## Features

- **3 OS slots** at the ripperdoc. All of them are unlocked, no perk needed.
- **One key per slot.** Each key activates whatever is installed in its slot. Keys can be rebound
  in **Settings → Controls**.
- **HUD:** every OS icon shows the key of the slot it is installed in. The icons are hidden while
  controlling drones/cameras and during Johnny sequences.
- **Militech Canto Mk.6 (Legendary++)** also gets the abilities of the **Arasaka Shadow Mk.5**,
  so one deck gives you both Blackwall Gateway and the Arasaka features (see below).

## Requirements

| Mod | Purpose |
|---|---|
| [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380) | Plugin loader |
| [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511) | Compiles the mod scripts |
| [TweakXL](https://www.nexusmods.com/cyberpunk2077/mods/4197) | Edits the game database |
| [Input Loader](https://www.nexusmods.com/cyberpunk2077/mods/4575) | Adds the new keys |
| [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) *(optional)* | Console and diagnostic log |

## Installation

1. Install the requirements.
2. Download this repository (**Code → Download ZIP**) and copy the `r6` folder into your game folder, e.g.

   ```
   C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077
   ```

   You should end up with:

   ```
   r6\scripts\TripleWare\Activation.reds
   r6\scripts\TripleWare\Equipment.reds
   r6\scripts\TripleWare\Hud.reds
   r6\scripts\TripleWare\Tweaks.reds
   r6\tweaks\TripleWare\TripleWare.yaml
   r6\input\TripleWare.xml
   ```

3. If you used **DoubleWare** before, delete it. The two mods cannot be installed together:

   ```
   r6\scripts\DoubleWare\
   r6\tweaks\DoubleWare\
   r6\input\DoubleWare.xml
   ```

4. Start the game. The first launch takes a little longer while scripts compile.

### Showing the keys in Settings → Controls (optional)

The keys work without this step (defaults **6** and **7**), but to rebind them from the menu,
back up `r6\config\settings\platform\pc\options.json`, find the block containing `"name": "iconic"`
and add this right after it:

```json
                {
                    "name": "dw_secondOS",
                    "display_name": "2nd Operating System (TripleWare)",
                    "order": 24,
                    "is_input": true
                },
                {
                    "name": "tw_thirdOS",
                    "display_name": "3rd Operating System (TripleWare)",
                    "order": 24,
                    "is_input": true
                },
```

A game update or a Steam file verification resets this file; repeat the step if the entries disappear.

## Usage

| Slot | Key |
|---|---|
| 1st slot | The game's normal cyberware key (default **E** / LB+RB) |
| 2nd slot | Default **6** |
| 3rd slot | Default **7** |

Pressing a slot's key activates what is installed there:

- **Cyberdeck** → Overclock (requires the Overclock perk in the Intelligence tree)
- **Sandevistan** → Sandevistan
- **Berserk** → Berserk (not in vehicles)

You **cannot install two items of the same type** (two Sandevistans, two cyberdecks).
A new item replaces an installed item of the same type; otherwise it goes to a free slot.

> Want Overclock on **E**? Put your cyberdeck in the **1st slot**.

### Militech Canto Mk.6 + Arasaka abilities

The game is built around a single active cyberdeck, so two decks cannot be installed together.
Instead, the **Arasaka Shadow Mk.5** abilities are added to the **Canto Mk.6 Legendary++** only:

- Extended scan/reveal duration
- Reduced covert quickhack cost
- RAM regeneration after stealth takedowns
- Overclock ignores awareness cost
- The Arasaka Mk.5 stat package

Add the deck with the game's own command (a deck added with a save editor could not slot quickhacks).
Open the CET console and run:

```lua
Game.AddToInventory("Items.HauntedCyberdeck_LegendaryPlusPlus", 1)
```

## Troubleshooting

| Problem | What to do |
|---|---|
| "REDScript compilation has failed" on startup | Check the `ERROR` line in `r6\logs\redscript_rCURRENT.log` |
| New keys do nothing | Is Input Loader installed? `red4ext\logs\input_loader.log` should list `DW_SecondOS_Button` and `TW_ThirdOS_Button` |
| Keys are missing from Settings → Controls | Repeat the `options.json` step above |
| Overclock does not turn on | Press the key of the slot your cyberdeck is in. Some quests block quickhacks |
| Cannot slot quickhacks | Was the deck added with a save editor? Re-add it with the CET command |
| Installing an OS removes another | Are they the same type? That is blocked on purpose |

With CET installed, the mod logs what it does to
`bin\x64\plugins\cyber_engine_tweaks\gamelog.log` (lines starting with `[TripleWare]`).

## Uninstalling

1. **First remove the OS items from the 2nd and 3rd slots** at a ripperdoc, or they may be lost from your save.
2. Delete `r6\scripts\TripleWare\`, `r6\tweaks\TripleWare\` and `r6\input\TripleWare.xml`.
3. Optionally restore your `options.json` backup.

## Compatibility

- **Do not use with [Cyberware-EX](https://github.com/psiberx/cp2077-cyberware-ex)** or DoubleWare: they change the same game functions.
- Existing saves: the 2nd slot keeps the DoubleWare record name, so an OS installed there with DoubleWare is kept.

## Legacy: DoubleWare

[`legacy/DoubleWare`](legacy/DoubleWare) holds the older 2-slot version (2nd slot on key **6**).
It is no longer developed; use TripleWare instead.

## Credits and license

The approach is adapted from psiberx's [Cyberware-EX](https://github.com/psiberx/cp2077-cyberware-ex) (MIT).
This mod is released under the [MIT License](LICENSE).

Code comments are in Turkish.
