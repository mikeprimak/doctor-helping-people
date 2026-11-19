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

Frame rate (a window opens; drives through town, square, south road and forest):

```
... --path . -- --fps [--novsync]          avg fps, worst frames, draw calls, render CPU/GPU ms per area
        switches for finding costs or trying looks: --noglow --noshadow --nosnow --nolights --nofog --moon=0.3 --amb=0.2
        (the light switches also work with --shot)
```

On the Intel UHD 630 this measured ~86-95 fps uncapped on 19 November 2026 (GPU ~10 ms). The engine's glow pass cost ~4 ms, so it is off: lamp halos and pools of light on the snow are drawn by the town instead. Lighting numbers on this renderer read much brighter than they look in the editor's Forward+ preview.

If scripts with a new `class_name` are added outside the editor, run `... --headless --path . --import` once so Godot registers them.

## Sound

Sounds live in `audio/sfx/<id>.ogg` and play by name (`scripts/autoload/sfx.gd`; per-sound loudness in its `VOLUME` table). The originals Mike downloaded are kept in `sfx/` (ignored by Godot via `.gdignore`); they were converted and renamed with ffmpeg on 19 November 2026.

| id | from | plays |
|---|---|---|
| hooves | horse-galloping (trimmed to loop between hoofbeats) | loops while moving, faster and louder with speed, quiet in the air (`scenes/sleigh/sleigh_audio.gd`) |
| neigh, neigh_short | horse-neigh x2 | boosting (at most every 4 s), and setting off at the start |
| snort | horse-snort | the horse tiring, or a hard bump |
| pickup | item-pick-up | an item picked up |
| hint | harp alert | meeting someone who needs help |
| treated | treated | someone helped |
| world_change | world-change | a world change happening |
| home_call | glockenspiel treasure | everyone helped, time to go home |
| home | ambient flute | home: the ending |
| card | bubble pop (leading silence trimmed) | closing a story card |
| bells | sleigh-bells-shaking (0.5-7.8 s, crossfaded into a loop, levelled) | loops with speed, keeps ringing in jumps |
| runners | sledding-on-snow (1-14.5 s, crossfaded loop, levelled) | loops with speed, louder drifting, silent in the air |
| reins | reins (one crack cut out at 1.38 s) | every boost (neigh on about half of them) |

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
- **Bigger town (18 November 2026).** The streets are about 1.75 times longer (town about 700 m across, farm about 1 km from home); each place keeps its own size. The Cafe moved to the South Road and the Apothecary to the North Road, so only the General Store is left on the square.
- **Forest loop.** A loop road leaves the forest road and swings south through the trees, rejoining it near the farm, with a jump and an icy patch. Four empty clearings sit beside it, each marked by a lantern post (`FOREST_CLEARINGS` in `town.gd`); a forest scene goes in `_build_forest_scene()`. About 64 fps on this machine after the change (71 before).

## Second session, 18 November 2026

Mike's daughter played it and finished the night first try in about 20 minutes. Her and Mike's feedback, and what was done about it:

- **A map in the corner** (`scenes/ui/minimap.gd`), top-right, whole town, north up, with the sleigh as an arrow. Like the list, it is the doctor's memory: an item shows once it has been driven through, a person once met (they turn into a smiling face when helped), shortcuts when they open. Home is always shown. `show_everything` on the map marks everything from the start instead; which is better is for Mike and his daughter to say.
- **Messages stay until dismissed.** Everything anyone says is now a story card in the middle of the screen with a button at the bottom (Enter, Space, gamepad A or a click). The night stops while a card is up. The button ignores presses for 0.4 s so a held driving key cannot close a card unread. This replaces the timed speech line and corner card, and overrides "treatment never takes control away" below.
- **Before and after cards for everyone**: what is wrong and what they need; then the thank-you and what changed in town. A full illustration at `art/cards/<id>_before.png` or `_after.png` is shown in place of the face when it exists.
- **Steering is gentler**: turn rates down from 2.6 / 1.6 to 1.9 / 1.15 rad/s (slow / fast), and a turn key eases in over a quarter of a second, so a tap is a nudge. All still exported on the sleigh.
- **The horse turns standing still** (`steer_standing`), so nose-first against a wall you can hold go and a turn key and drive away without backing up. The automated check now tests this.
- **The sled is a loose, towed thing** (Mike: give up the rigid speedrun body for fun look and feel). The horse is still the easy arcade controller, so it stays simple to drive; the sled behind it is simulated on springs in `sleigh_visual.gd`: it trails the hitch like a trailer, fishtails on ice and in a drift, leans out of turns, squats and dives, bounces and whips its tail on bumps and landings; the horse leans and looks into turns, gallops and rears under the reins; the doctor sways. It is not a real rigid body with joints. That is the next step if this does not feel loose enough, at some cost to how predictable it is to drive.
- **It runs on the low-end PC.** Measured on this machine (Intel UHD 630, 1600x900, driving through the square): 27 fps as it was, 71 fps now. Changes: Compatibility (OpenGL) renderer in place of Forward+, MSAA off, moonlight shadow map 2048 with hard edges. One more lever if needed: `rendering/scaling_3d/scale=0.75` took it to 94 fps, slightly blurrier. To re-measure: `... --path . --disable-vsync -- --fps`.
- **Art is deferred** (Mike). Final art will come from an AI image generator once the game is stable: item icons, and one still per person before and one after. When Mike says so, the job is an asset list, a style, and prompts. Until then the pictures are rough generated placeholders (`python tools/make_art.py` writes `art/items/` and `art/people/`); `scripts/systems/art.gd` finds pictures by file name, a `.png` beating the `.svg` of the same name, so real art drops in with no code change. The whole-figure `_body` files are not used yet.
- New screenshot option: `--card=king` or `--card=king:after` puts that card up.

Later the same day, after Mike played it ("it's good") and chose the look: **paper cut-out people in a toy-town of properly shaped buildings**, and the map stays "only once met".

- **The horse, sleigh and doctor are remodelled** (`sleigh_visual.gd`), still in code but from rounded shapes: a chestnut horse with mane, blaze, socks, Christmas blanket and a collar of bells; a red and gold sleigh with curled runners, a wreath, the doctor's bag and a hanging lantern; the doctor in top hat and scarf holding the reins. Scarf and tail stream out with speed. It is a toy-like model, not a sculpted one; a modelled and rigged horse would need a 3D asset.
- **Buildings look like buildings** (`town.gd`): pitched roofs deep in snow, gables, chimneys, stone footings, front doors with a lamp. Named places have their own mark: red cross on the clinic, striped awnings and hanging picture signs on the shops, barrels, cafe tables, the bakery's oven stack, the forge's glowing hearth and anvil, battlements on the gatehouse, beehives, a wreath and a snowman at home, a silo at the farm. Roofs, chimneys, doors and footings are each one multimesh, so the frame rate is unchanged (71 fps).
- **People are paper cut-outs** standing in the snow (`scenes/level/paper_figure.gd`), drooping while poorly and bouncing once helped; items are floating pictures. Both use the placeholder art until real art arrives. The carolers are still box people.
- **`art/ASSETS.md` is the asset list and prompt sheet** for the image generator: 45 pictures, the shared style, and where each file goes. Raw cut-out images go in `art/raw/` on a magenta background for me to cut out.
- New screenshot option: `--look=degrees,distance,height` for a close look at the sleigh.

Third round, same day (Mike):

- **Big words on screen after a card closes**, while you drive away: the to-do ("Bring the Mother a warm blanket for her baby...") after meeting someone, "Person Helped! ... Hooray!" after helping them, and one at the start and at the go-home call. They fade after about seven seconds. The sentences are `todo_text` and `helped_text` in each patient file.
- **Picking up an item is an event**: the screen flashes the item's colour, the item bursts up huge in the middle with its name and flies into the bag, the floating item swells and settles, and sparks fountain up from it.
- **The doctor is a woman with long brown hair** that streams out behind her with speed.

Not done from the feedback, waiting on Mike: the real art (Mike generates it from `art/ASSETS.md`), a title screen, sound.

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

## Townsfolk, 19 November 2026

The town has ordinary people and animals in it now (`scenes/level/townsfolk.gd`, placed by `_build_townsfolk()` in `town.gd`):

- **People** stroll up and down the pavements or stand about, and pairs chat in the square. They wave as the sleigh passes and leap out of the way if it comes right at them.
- **Dogs** bound after the sleigh for a few seconds, then trot home. **Cats** bolt when it comes close and wander back later. **Horses** graze in a new fenced paddock east of the barn.
- **They cannot be mistaken for patients:** smaller (2.3 m against 3 m), no glowing circle, no name, not on the map, and never within 16 m of any ring (`FOLK_CLEARANCE`).
- **Cost:** none measurable. All are paper cut-outs run by one node; anything over 150 m from the camera is hidden and still. About +10 draw calls; the frame rate matched `--nofolk` within noise.
- **Everyone looks different.** `make_art.py` generates 84 looks (`folk_specs()`: age, skin, hair, hat, coat, extras, fixed seed, no two alike) into `art/townsfolk/tf_NN_*`; each is used at most once (61 are placed now, 23 spare). The only matching pairs are two sets of twins (`twin_girls`, `twin_boys`) standing together in the square.
- Animal pictures are in `art/animals/`; swaps are listed in `art/ASSETS.md` section F.
- `bark` and `meow` sounds are already called; drop `audio/sfx/bark.ogg` / `meow.ogg` in and they play.
- Dev switch `--nofolk` removes them, for comparing frame rates.

**Chimney smoke** (`scenes/level/chimney_smoke.gd`): a faint wisp from one chimney in three, and only the 10 smoking chimneys nearest the camera puff at all. Every puff is one instanced draw; frame rate matched `--nosmoke` within noise.

**Winning screen** (`scenes/ui/celebration.gd`): after everyone is helped and the doctor gets home, a full-screen celebration with confetti, the happy doctor hopping, the eight helped faces popping in with chimes, the night's time, and Play again. Screenshot it with `--shot=... --win`.

## What is built, file by file

| File | What it does |
|---|---|
| `scenes/main/main.gd` | Builds a night: sky and light, town, sleigh, camera, rules, HUD, snowfall. Restart reloads it. |
| `scenes/level/town.gd` | The whole map: roads and surfaces, buildings, castle, river and bridges, pond, forest, rings, world-change pieces. |
| `scenes/level/townsfolk.gd` | Townspeople, dogs, cats and horses: placement API and all their behaviour in one `_process`. |
| `scenes/level/world_change_object.gd` | A node whose children appear, sink away or lower when a world change happens. |
| `scenes/sleigh/sleigh.gd` | The sleigh controller. Tuning values are the exported variables at the top. |
| `scenes/sleigh/sleigh_visual.gd` | Box horse and the towed, sprung sled; snow spray, lantern. |
| `scenes/sleigh/chase_camera.gd` | Spring-arm chase camera. |
| `scripts/systems/guide.gd` | The rule for where to go next (used by the automated check). |
| `scenes/rings/ring.gd` | Patient and home rings (stop inside), and item pickups and the gingerbread ring (drive through). |
| `scripts/systems/call_manager.gd` | The call queue, the Go Home call. |
| `scripts/systems/treatment.gd` | Bag pickup, treat or hint, stars, world change, finishing. |
| `scenes/ui/hud.gd` | The list, bag, horse energy, story cards with their button, pause menu, ending. |
| `scenes/ui/minimap.gd` | The map in the corner. |
| `scripts/systems/art.gd` | Finds a picture by file name. |
| `tools/make_art.py` | Writes the placeholder pictures. |
| `scripts/autoload/` | `controls` (bindings), `events` (signal bus), `game_state` (the run), `sfx` (sound hook). |
| `scripts/data/`, `data/` | Item, shop, patient and level resource types, and the resources. |
| `scripts/dev/dev_runner.gd` | The automated check and screenshots. |

Speedrun foundations (doc §13) are followed: gameplay only in physics ticks, no gameplay randomness (the town layout uses a fixed seed), one tick counter in `GameState`, tick-stamped events on `Events`, restart by scene reload.

To add art later: a card image at `res://art/cards/<patient_id>_before.png` or `_after.png` shows up in the corner card with no code change. A sound at `res://audio/sfx/<name>.ogg` plays for `pickup`, `treated`, `world_change`, `hint`, `home` and `fwump`.

## Known rough edges

- **The new steering and the sled's swing have only been checked by numbers and stills.** They need driving. The numbers to change are the Steering group on the sleigh and the constants in `sleigh_visual.gd`.
- **Never tested on a physical gamepad.**
- **Nothing points the way any more.** With no arrow, beams or pillars, a far-off person (the Mother at the farm, across the river) may be hard to find. Worth watching when it is played.
- **The hand-off animation is only a burst of sparks**; the tummy rub is not shown.
- **Lamp posts are not solid.** Trees are.
- **Building rows are random** (fixed seed) and can leave odd gaps or block a cut-through that would be fun.
- **The run timer does not pause for full-screen cards** because there are none yet.
- **No sound.**

## What comes next

1. Mike (and the co-designer) drive it and say what feels wrong. Expect tuning of grip, drift, steering rate and camera.
2. Tune the map by play: where shortcuts and jumps want to be, star limits, the call order.
3. M5: full-screen first-time cards, Thank-You Album, title screen, pause menu, settings, save data, ending sequence.
4. M6: item icons, card art, audio, the castle hill.

## Housekeeping

- This folder is a git repository (local only, no remote). Each round of changes is a commit.
