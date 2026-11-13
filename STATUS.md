# House Call — where things stand

Stopping point: end of the first session, 12 November 2026. The design lives in `house-call-design.md`; this file records what is built, how to run it, what was decided along the way, and what comes next.

## What it is right now

A greybox of the whole Christmas Eve night, playable start to finish. Milestones M1 to M4 of the design doc are in, in first-pass form; M5 (full-screen cards, album, title screen, settings, saving) and M6 (polish, audio) are not started.

You can:

- Drive the sleigh: accelerate, brake and reverse, steer, drift, boost on horse stamina, bounce off walls, jump snowbanks and the humped old bridge, and feel road, powder and ice.
- Drive through an item floating outside its shop to put it in the four-slot bag (a fifth item pushes out the oldest).
- Find the eight people who need help, each standing by a glowing circle on the ground, in any order. Stop in the circle: they say what is wrong, and go on the list at the top-left with what they need.
- Come back with the right things in the bag and stop in the circle again to help them.
- Help all eight, then get the "Go Home!" call and a short ending screen.
- See all eight world changes happen: square lights and market alley, castle gates, lantern path and fireworks, drawbridge, sharper runners, gingerbread ring, carolers, pond fence.

Everything is built in code, with no art or sound files yet. Item icons, portraits and story cards are coloured placeholder tiles.

## How to run it

- Engine: Godot 4.7.1, at `C:\Godot\Godot_v4.7.1-stable_win64.exe` (the same one Golf Cart Maniac uses).
- Open it, import `project.godot` from this folder (first time only), press **F5**.

### Automated check

From this folder, in Git Bash:

```
/c/Godot/Godot_v4.7.1-stable_win64_console.exe --headless --path . -- --smoke
```

About a minute. It drives with simulated input, checks that every shop and patient can be reached from the start with no world change (design rule 5.3), plays the whole night, checks each shortcut opens, and prints `SMOKE PASS` or the failures. It passed at this stopping point.

Screenshots (a window opens briefly):

```
... --path . -- --shot=C:/some/file.png                      the start
... --path . -- --shot=C:/some/file.png --at=0,60,0          from x=0, z=60, facing north (third number is degrees)
        add --drive=2.5 to accelerate for 2.5 s first, --changes to apply every world change,
        --top=420 for a straight-down map 420 m across
```

If scripts with a new `class_name` are added outside the editor, run `... --headless --path . --import` once so Godot registers them.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Accelerate | W / Up | X (left face button) |
| Brake, reverse | S / Down | A (bottom face button) |
| Steer | A / D, Left / Right | D-pad or left stick |
| Boost (crack the reins) | Space | B (right face button) |
| Drift (hold) | Shift | Right bumper or Y |
| Camera | | Right stick; click it to reset (keyboard R) |
| Pause | Esc | Start |

No triggers are used. Accelerate, brake and steer are Mike's layout; boost and drift were placed around them and are not yet confirmed.

While paused: Enter or Start resumes, Backspace or B restarts the night. On the results screen, Enter or A plays again.

## The map

+X is east, +Z is south; everything is flat apart from ramps.

- Three east-west streets (North Road, Main Street, South Road) and four north-south ones, with the square and its tree at the middle crossroads.
- Home is in the south-west corner, the beekeeper in the north-west, the church at the south end of Centre Avenue.
- The castle sits across the North Road. Gates shut, the way past is the loop round its back wall.
- The pond is in the block north-west of the square, fenced until Pip is helped.
- The river runs down the east side. The drawbridge is on Main Street; the old humped bridge is at the far south end.
- The forest road winds east from the drawbridge to Maple Farm. The lantern path is the straight way back, over its own little bridge to the North Road.
- Ring positions are the `RING_POS` table at the top of `scenes/level/town.gd`.

## Decisions made so far

**The game as it now stands (Mike, 12 Nov, late in the first session). Where anything below or in the design doc disagrees with this, this wins:**

- **The mission is just: help everyone.** No stars, no clock, no time pressure, no speedrunning, no taxi-style calls. The fun is exploring, learning who needs what and where things are.
- **Everyone who needs help is on the map from the start**, to be helped in any order (`max_active_calls = 8` in `data/level/christmas_eve.tres`).
- **No light up to the sky for anyone.** People have a glowing circle on the ground; items are a spinning box with a name. Nothing shows through buildings.
- **People are called by their job or a descriptor** (Baker, Blacksmith, Mother...), not by name. The label is `display_name` in each file in `data/patients/`; the file names still use the old names.
- **The list at the top-left is the doctor's memory.** Someone appears on it only after being met, with what they need. This was not asked for; the other choice is to show nobody, or everybody from the start.
- **Going home is still the ending**, once all eight are helped. Kept from the doc, not confirmed.
- Left over in the files and unused: the clock settings in the level resource, `star_thresholds_seconds` on each patient, the call-selection keys (Q / E), and the tick stamps on events.

Earlier decisions, some of them overtaken by the above:

- **Direction: exploration over speed** (Mike, 12 Nov, after the first build). The fun is his daughter exploring the town, learning where things are (the beekeeper has the honey), then helping people. Less focus on racing the clock. Buildings will later be detailed enough to be recognised without signs. The clock, the time-based stars and the speedrun groundwork from the doc are still in the code and have not been changed yet; whether to keep them is open.
- **Items have no beam** (Mike, 12 Nov). Only the next person has a light up to the sky. An item is a spinning box with its name over it, found by exploring.

- **One call at a time, in a set order** (Mike, 12 Nov; overrides the doc's three at once). Only the current patient's ring exists and is lit. This is `max_active_calls = 1` in `data/level/christmas_eve.tres`; the order is the `patients` list there.
- **Items are picked up by driving through them** (Mike, 12 Nov; overrides the doc's stop-in-a-ring shops). Each floats outside its shop. Driving through one already in the bag does nothing, so passing a shop twice cannot push something useful out; that rule was not asked for.
- **No guide arrow** (Mike, 12 Nov). The big arrow and its text over the sleigh are gone. The player finds the patient by the lit pillar, which shows through buildings, and items by exploring. `scripts/systems/guide.gd` still works out where to go next; only the automated check uses it now.
- **Gamepad layout** as in the table above (Mike, 12 Nov; overrides the doc's triggers).

- **Built in code, like Golf Cart Maniac**, rather than hand-made scenes, so the layout is quick to change. Scenes are one-node stubs with a script. The sleigh's tuning values are still exported and editable in the Inspector on `sleigh.tscn`.
- **Sleigh physics written new.** Golf Cart Maniac's cart is a rigid body on springs; the doc asks for a predictable `CharacterBody3D` controller. From Golf Cart Maniac came the controls autoload, the code-built HUD approach and the automated check.
- **Input actions are registered in code** (`scripts/autoload/controls.gd`), not in the Project Settings Input Map, so all bindings are in one readable file. They are still named actions.
- **Surfaces are rectangles looked up by position**, not `Area3D` zones: simpler and exactly repeatable. Anything not road or ice is powder.
- **The market alley and the lantern path "appear"**: before the world change that ground is ordinary powder, after it is packed snow at full speed. The castle gates, drawbridge and pond fence are real barriers.
- **The data files are the source of truth.** The `.tres` files in `data/` were generated once from the doc's tables and are now edited directly, in the editor or as text.
- **Boost also accelerates**, so a child only needs one button to go fast.
- **Treatment never takes control away.** The sleigh can drive off the moment it is done.
- **The castle is not on a hill** yet; the whole map is flat.

Starting values not from the doc, all first guesses: powder top speed 70% of road, ice 115%; star time limits per patient (in each patient's `.tres`); home stars 3 before midnight, 2 within half an hour after, else 1.

## What is built, file by file

| File | What it does |
|---|---|
| `scenes/main/main.gd` | Builds a night: sky and light, town, sleigh, camera, rules, HUD, snowfall. Restart reloads it. |
| `scenes/level/town.gd` | The whole map: roads and surfaces, buildings, castle, river and bridges, pond, forest, rings, world-change pieces. |
| `scenes/level/world_change_object.gd` | A node whose children appear, sink away or lower when a world change happens. |
| `scenes/sleigh/sleigh.gd` | The sleigh controller. Tuning values are the exported variables at the top. |
| `scenes/sleigh/sleigh_visual.gd` | Box horse and sleigh, trot, fishtail, tilt, snow spray, lantern. |
| `scenes/sleigh/chase_camera.gd` | Spring-arm chase camera. |
| `scripts/systems/guide.gd` | The rule for where to go next (used by the automated check). |
| `scenes/rings/ring.gd` | Patient and home rings (stop inside), and item pickups and the gingerbread ring (drive through). |
| `scripts/systems/call_manager.gd` | The call queue, the Go Home call. |
| `scripts/systems/treatment.gd` | Bag pickup, treat or hint, stars, world change, finishing. |
| `scenes/ui/hud.gd` | Call list, bag, clock, stars, stamina, speech line, corner card, pause, results. |
| `scripts/autoload/` | `controls` (bindings), `events` (signal bus), `game_state` (the run), `sfx` (sound hook). |
| `scripts/data/`, `data/` | Item, shop, patient and level resource types, and the resources. |
| `scripts/dev/dev_runner.gd` | The automated check and screenshots. |

Speedrun foundations (doc §13) are followed: gameplay only in physics ticks, no gameplay randomness (the town layout uses a fixed seed), one tick counter in `GameState`, tick-stamped events on `Events`, restart by scene reload.

To add art later: a card image at `res://art/cards/<patient_id>_before.png` or `_after.png` shows up in the corner card with no code change. A sound at `res://audio/sfx/<name>.ogg` plays for `pickup`, `treated`, `world_change`, `hint`, `home` and `fwump`.

## Known rough edges

- **The driving feel has only been checked by numbers and stills.** Nobody has driven it. All tuning is the doc's starting values. This is the first thing to play.
- **Never tested on a physical gamepad.**
- **Nothing points the way any more.** With no arrow, beams or pillars, a far-off person (the Mother at the farm, across the river) may be hard to find. Worth watching when it is played.
- **The hand-off animation is only a burst of sparks**; the tummy rub is not shown.
- **Lamp posts are not solid.** Trees are.
- **Building rows are random** (fixed seed) and can leave odd gaps or block a cut-through that would be fun.
- **The pause screen is a line of text**, not the menu from the doc.
- **The run timer does not pause for full-screen cards** because there are none yet.
- **No sound.**

## What comes next

1. Mike (and the co-designer) drive it and say what feels wrong. Expect tuning of grip, drift, steering rate and camera.
2. Tune the map by play: where shortcuts and jumps want to be, star limits, the call order.
3. M5: full-screen first-time cards, Thank-You Album, title screen, pause menu, settings, save data, ending sequence.
4. M6: item icons, card art, audio, the castle hill.

## Housekeeping

- This folder is a git repository (local only, no remote). Each round of changes is a commit.
