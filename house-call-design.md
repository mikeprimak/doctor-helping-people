# House Call — MVP Design Document

**Engine:** Godot 4 (latest stable), GDScript
**Platform:** PC (Windows first)
**Input:** Controller-first, full keyboard support
**Status:** MVP / prototype

---

## 1. Overview

**Pitch:** It's Christmas Eve in a snowy, candlelit little town. You're the town doctor, racing your horse-drawn sleigh through the streets to help everyone who's feeling poorly — a sneezing King, a lights-keeper with a sore finger, a mother about to have a baby out in the country — and get home to your family before midnight.

**Genre:** 3D arcade driving, in the spirit of Crazy Taxi: one city, a clock, fast pick-ups and drop-offs, shortcuts to learn.

**Target player for the MVP:** An 8-year-old who loves action games but not violence. The game must be:
- Exciting (speed, drifts, jumps, a ticking clock)
- Forgiving (no failure states, no damage, no game over)
- Funny and warm (silly ailments, happy endings)
- Masterable (one core skill — driving the sleigh — that gets better with practice)

**MVP goal:** One complete, replayable Christmas Eve level: 8 patients + a final "go home" mission, roughly 10–15 minutes for a first playthrough.

**Out of scope for the MVP:** Speedrun mode, ghosts, splits, leaderboards, passengers riding in the sleigh, multiple levels, horse customization, a difficulty selector. (See §15 — these must remain *easy to add later*.)

---

## 2. Core Loop

```
Call appears (illustrated card + symptom)
  → Player figures out what item(s) the patient needs
  → Drives to a shop ring, stops → item goes in the bag
  → Drives to the patient's ring, stops
  → If bag has the right items: auto-treat (~1 s), "Thank you!" card, stars awarded
    If not: patient gives a hint ("I need something for my sniffles!"), player drives off to fetch it
  → World change happens (lights turn on, gate opens, shortcut appears…)
  → Next call
After all 8 patients are helped → "Go Home!" call → ending scene
```

**Design rule:** Everything in the game is the same action — *drive into a ring and stop*. There are no menus or mini-games during play. All skill lives in driving and route choice.

---

## 3. The Sleigh & Horse (Driving)

### 3.1 Feel targets
- Slippery and swooshy, but **always controllable**. An 8-year-old should never feel the sleigh is fighting her.
- Long, satisfying drifts around corners.
- Big, readable speed: snow spray, bells jingling faster, hoofbeats speeding up, slight camera FOV widen at high speed.
- Crashes are bouncy and harmless: hit a wall → bounce off, lose some speed, a puff of snow. No damage, no health.

### 3.2 Implementation approach
- Use a **custom arcade controller** on a `CharacterBody3D` (not `VehicleBody3D`). Predictable, tunable, and deterministic.
- Horse + sleigh are **one physics body**. The horse is visual only (animated, attached in front).
- **All movement logic in `_physics_process` only.** Fixed physics tick (60 Hz). Never use `_process` delta for gameplay. (This is a speedrun foundation — see §13.)
- All tuning values as `@export` variables on the sleigh script, grouped, so they can be tweaked in the editor.

### 3.3 Controls behaviour
| Action | Behaviour |
|---|---|
| Accelerate | Horse speeds up to cruise speed |
| Brake / reverse | Slows quickly; reverse slowly when stopped |
| Steer | Turns; turn rate decreases slightly at high speed |
| Drift (hold) | Sleigh slides sideways, tighter turning, keeps most speed |
| Crack the reins (boost) | Uses stamina for a speed burst above cruise speed |

### 3.4 Horse stamina (the boost meter)
- Stamina bar, 0–100.
- Holding boost drains stamina and raises max speed.
- Not boosting regenerates stamina (faster when moving slowly or stopped).
- At 0 stamina the horse can't boost until it recovers to 25%. The horse should look/sound tired (snort, slower trot animation) — cute, not punishing.
- **Bakery gingerbread** (world change, see §7) adds a ring that instantly refills stamina.

### 3.5 Surfaces
| Surface | Effect |
|---|---|
| Packed road | Normal grip, normal speed |
| Fresh powder (off-road) | Slower top speed, more grip |
| Ice (frozen pond, icy patches) | Faster, very low grip, long slides |

Implement surfaces via physics layers or `Area3D` zones that set a surface type on the sleigh.

### 3.6 Jumps
- Snowbanks shaped as ramps around town. Sleigh goes airborne, lands with a bounce and a snow puff.
- Limited air control (slight steer). Landing never flips or stops the sleigh.

### 3.7 Starting tuning values (adjust by feel)
| Variable | Start value |
|---|---|
| Cruise max speed | 20 m/s |
| Boost max speed | 28 m/s |
| Acceleration | 10 m/s² |
| Brake deceleration | 25 m/s² |
| Steering rate (low speed) | 2.6 rad/s |
| Steering rate (top speed) | 1.6 rad/s |
| Lateral grip (road) | 6.0 |
| Lateral grip (drifting) | 1.8 |
| Lateral grip (ice) | 0.8 |
| Stamina drain while boosting | 25 / s |
| Stamina regen | 15 / s |
| Gravity | 20 m/s² (snappier than real) |

### 3.8 Camera
- Third-person chase camera (`SpringArm3D`) behind and above the sleigh.
- Slight look-ahead in the direction of travel, smooth follow, no jitter.
- FOV widens a little with speed.
- Camera reset button snaps it behind the sleigh.
- Camera must not clip through buildings (spring arm collision).

---

## 4. Rings, Bag & Treatment

### 4.1 Rings
- Every shop and patient has a **glowing ring** on the ground in front of their door (soft pillar of light, visible from far away).
- Entering a ring **and dropping below a stop-speed threshold** (start: 3 m/s) triggers the interaction.
- Rings are forgiving in size (start: 6 m radius).

### 4.2 Shops (where you get items)
Each shop ring gives exactly **one item type**. No menus.

| Shop | Item | Icon idea |
|---|---|---|
| Clinic (front door) | Bandage | white roll with red cross |
| Clinic (side door) | Warm Blanket | red plaid blanket |
| General Store | Tissues | tissue box |
| Café | Hot Cocoa | steaming mug |
| Beekeeper's Cottage | Honey | honey jar |
| Apothecary | Peppermint Tonic | green bottle with candy-cane stripe |

### 4.3 The bag
- **4 slots**, shown on the HUD.
- Duplicates are allowed (e.g., 2 bandages).
- If the bag is full when you pick up an item, the **oldest item is replaced**, with a little "poof" animation. (Predictable, and it means you can never get stuck with useless items.)

### 4.4 Treatment
- Enter the patient ring and stop.
- **If the bag contains all required items:** they're consumed, a ~1-second fixed-length hand-off animation and sound plays, and the "Thank you" card appears. Control returns immediately; the player can drive away while the voice line/card finishes.
- **If not:** the patient says a hint line naming the *symptom* (and the guide arrow then points to the right shop, see §10). No penalty except time.
- Some treatments include a non-item action (e.g., the King's tummy rub). These are automatic, part of the treatment animation, and need nothing in the bag.

---

## 5. The Town Map

### 5.1 Size & layout
- Compact: roughly 400 m × 400 m town plus one country road leading out ~300 m to a farmhouse.
- **Greybox first** using simple meshes/CSG. Art comes later.
- Streets wide enough for an easy-to-drive sleigh, with some narrow alleys as shortcuts.

### 5.2 Locations
| Location | Notes |
|---|---|
| **Doctor's Home** | Start and finish point. Edge of town, warm windows, family silhouettes |
| **Clinic** | Near the centre. Two rings (bandage / blanket) |
| **Town Square** | Big Christmas tree, festival stalls. Dark until lights are fixed |
| **General Store, Café, Apothecary** | Around the square/main street |
| **Bakery** | Main street |
| **Blacksmith's Forge** | Side street |
| **Church / Choir** | Tall steeple, visible landmark |
| **Castle** | On a hill. Gates closed at start (long road around the wall) |
| **River & Drawbridge** | Drawbridge raised at start; an old bridge farther away is the long way |
| **Frozen Pond** | Fenced at start; the road goes around it |
| **Beekeeper's Cottage** | Edge of town |
| **Forest Road** | Dark winding road toward the country |
| **Country Farmhouse** | End of the country road. The mother is here |

### 5.3 Critical rule: no hard locks
**Every patient and shop must be reachable from the very start.** World changes only create *faster* routes or helpful bonuses — they never gate progress. This lets an 8-year-old finish in any order, and creates routing depth for speedrunners later.

---

## 6. Patients (MVP: 8 + finale)

Each patient is a data resource (see §14). For each: name, location, call symptom text, required items, hint line, thank-you line, world change, and two story cards (before / after).

---

### P1 — Mr. Fizzwick, the Lights-Keeper
- **Location:** Town Square (festival stage)
- **Symptom (call):** "My finger's throbbing and the festival lights won't go up!"
- **Needs:** Bandage
- **Hint line:** "Ow ow ow — something to wrap this finger, please!"
- **Thank-you line:** "Good as new! Let there be LIGHTS!"
- **World change:** Town Square lights turn on (tree, garlands, stalls). A market alley through the square opens as a shortcut.
- **Card BEFORE:** An old man tangled in strings of unlit bulbs, his bandage-needing finger swollen big and glowing red like a reindeer's nose. Dark square behind him.
- **Card AFTER:** The square blazing with lights; the bulbs spell "THANK YOU DOC!" Mr. Fizzwick giving a big thumbs-up with his bandaged finger.

### P2 — King Bartholomew
- **Location:** Castle (front steps)
- **Symptom:** "ACHOO! The King has a royal sneeze!"
- **Needs:** Tissues (+ automatic tummy rub)
- **Hint line:** "ACHOO! Something for my royal NOSE!"
- **Thank-you line:** "Ahhh… a tummy rub fit for a King! Open the gates!"
- **World change:** Castle gates open — a fast route straight through the castle courtyard.
- **Card BEFORE:** The King mid-sneeze, crown flying off his head, guards clinging to the curtains.
- **Card AFTER:** The King lying in a mountain of tissues, getting his tummy rubbed, one leg kicking happily like a dog.

### P3 — Mrs. Maple (the baby)
- **Location:** Country Farmhouse (end of the forest road)
- **Symptom:** "The baby's coming! Hurry, Doctor!"
- **Needs:** Warm Blanket + Tissues
- **Hint line:** "Something warm for the baby! And… Mr. Maple needs something for his tears!"
- **Thank-you line:** "It's a baby girl! We'll name her after your horse!"
- **World change:** A lantern-lit sleigh path from the farmhouse back to town appears (faster return route). Plus a celebratory firework over the farm.
- **Card BEFORE:** Mrs. Maple sitting calmly, hand on her round belly, while Mr. Maple has fainted on the floor with the cat sitting on his chest.
- **Card AFTER:** Mrs. Maple holding a swaddled baby, Mr. Maple sobbing happy tears into a giant tissue.
- **Note:** Keep this gentle and funny. No medical detail.

### P4 — Bram, the Bridge-Keeper
- **Location:** Drawbridge gatehouse
- **Symptom:** "Bram has a croaky cold and can't shout 'Lower the bridge!'"
- **Needs:** Honey
- **Hint line:** "*croak*… something sweet for… *croak*… my throat…"
- **Thank-you line:** "LOWER THE BRIDGE!" (very loud)
- **World change:** Drawbridge lowers — a direct river crossing.
- **Card BEFORE:** Bram with a scarf, trying to shout but only a tiny "croak" speech bubble coming out; a frog on his hat looking concerned.
- **Card AFTER:** Bram bellowing so loudly his hat flies off; the bridge slamming down.

### P5 — Greta, the Blacksmith
- **Location:** Forge
- **Symptom:** "Greta hammered her thumb instead of the horseshoe!"
- **Needs:** Bandage
- **Hint line:** "My thumb! Something to wrap it up!"
- **Thank-you line:** "Let me sharpen those runners for you, Doc!"
- **World change:** Permanent upgrade: sleigh runners sharpened (+10% top speed, +grip on ice). Sparkle effect on the runners.
- **Card BEFORE:** Greta hopping on one foot holding a huge cartoon-throbbing thumb, horseshoe stuck on her hammer.
- **Card AFTER:** Greta grinning, sparks flying as she sharpens the sleigh's runners.

### P6 — Barnaby, the Baker
- **Location:** Bakery
- **Symptom:** "Barnaby taste-tested ALL the cookies…"
- **Needs:** Peppermint Tonic
- **Hint line:** "Ohhh my tummy… something minty, please…"
- **Thank-you line:** "Have some gingerbread for your horse — free, all night!"
- **World change:** A gingerbread ring appears at the bakery window: drive through it to instantly refill horse stamina (reusable).
- **Card BEFORE:** Round baker lying on the floor surrounded by cookie crumbs, belly huge, one cookie still in hand.
- **Card AFTER:** Barnaby feeding a gingerbread man to the delighted horse.

### P7 — Clara, the Choir Girl
- **Location:** Church steps
- **Symptom:** "Clara lost her voice right before the Christmas concert!"
- **Needs:** Honey + Hot Cocoa
- **Hint line:** "*squeak*" (her speech bubble shows a honey jar and a mug)
- **Thank-you line:** (sung) "Thaaaank youuuu, Doctooooor!"
- **World change:** Carolers appear around town; the music gains a choir layer for the rest of the night. (Cosmetic and joyful, no gameplay change.)
- **Card BEFORE:** A girl with her mouth wide open but only a tiny squeak coming out; the choir master pulling his hair out.
- **Card AFTER:** Clara singing, musical notes everywhere, the church windows glowing.

### P8 — Pip, the Skater
- **Location:** Frozen Pond edge
- **Symptom:** "Pip slipped on the pond and bumped her knee!"
- **Needs:** Bandage + Hot Cocoa
- **Hint line:** "My knee hurts… and I'm sooo cold!"
- **Thank-you line:** "Thanks Doc! The pond is open — go fast!"
- **World change:** The pond fence opens: the frozen pond becomes a super-fast ice shortcut across town.
- **Card BEFORE:** Kid sitting on the ice, skates in the air, holding her knee, a duck skating past looking smug.
- **Card AFTER:** Pip with a bandaged knee sipping cocoa, waving the sleigh across the ice.

---

### FINALE — Go Home!
- Unlocks after all 8 patients are helped.
- **Call card:** The doctor's family at a glowing window, kids in pyjamas, a stocking with the doctor's name. Caption: "Time to go home!"
- Drive to the Doctor's Home ring and stop → ending sequence (§8.3).

---

## 7. World Changes (summary)

| Patient | World change | Type |
|---|---|---|
| Fizzwick | Square lights on + market alley shortcut | Shortcut + beauty |
| King | Castle gates open | Shortcut |
| Mrs. Maple | Lantern path farm → town, firework | Shortcut + beauty |
| Bram | Drawbridge lowers | Shortcut |
| Greta | Sharper runners | Permanent upgrade |
| Barnaby | Gingerbread stamina ring | Bonus station |
| Clara | Carolers + choir music | Beauty / audio |
| Pip | Frozen pond opens | Shortcut (ice) |

**Implementation:** Each world change is identified by a string ID (e.g., `"castle_gates_open"`). Nodes in the level belong to groups or listen to a global `world_changed(id)` signal and react (open, light up, appear). This keeps patient data separate from level objects.

Every world change should be **visible and celebrated**: a short camera-free effect (sparkles, a sound sting, lights cascading on). Never take camera control away from the player.

---

## 8. Story, Clock & Pacing

### 8.1 The night
- The game clock runs from **6:00 PM to midnight**.
- Scale: 1 real second = 0.5 game minutes → 12 real minutes to midnight. Make this a tunable value.

### 8.2 Calls
- Patients are in a **fixed queue order** (data-defined, deterministic).
- **Up to 3 calls active at once.** When one is completed, the next in the queue appears.
- The player can complete active calls in any order.
- Starting queue order (tune by playtest): Fizzwick, Bram, Barnaby → Pip, King, Clara → Greta, Mrs. Maple.
- After all 8: the "Go Home!" call.

### 8.3 Kid-friendly clock (MVP)
- **There is no failure.** If midnight passes, the clock keeps running (turns soft red) and the game continues.
- Ending:
  - Home before midnight: "Home in time for Christmas!" Full celebration.
  - After midnight: "A little late… but everyone's so happy you helped!" Still a happy ending, slightly fewer stars.

### 8.4 Stars
- Each patient awards **1–3 stars** based on time from call appearing to treatment (thresholds per patient in data). Never zero.
- Home-time bonus: up to 3 stars.
- Ending screen shows: total stars, time home, and every patient's thank-you card in a row.

### 8.5 Ending sequence
- Short, skippable sequence: the sleigh pulls up, the family runs out, snow falls, the whole town lit up in the background, the bells of midnight ring.
- Then the results screen → "Play Again" / "Thank-You Album" / "Quit".

---

## 9. Story Cards & Thank-You Album

### 9.1 Cards
- Each patient has a **BEFORE** card (shown when the call appears) and an **AFTER** card (shown on treatment).
- Cards are illustrated PNG images with a caption line.

### 9.2 Display modes
- **Corner card (default during play):** slides into a screen corner for ~4 seconds while the player keeps driving. The game never pauses.
- **Full-screen card:** shown the **first time ever** a player sees that card (tracked in save data). Pauses the game; any button continues.
- **Settings option:** "Story cards: Full-screen first time / Always corner." (The second option is the future speedrun setting.)

### 9.3 Thank-You Album
- Menu screen showing all unlocked cards in a grid (locked ones as silhouettes / snowflake placeholders).
- Selecting a card shows it full-size with its caption.
- Persisted in save data.

### 9.4 Placeholder cards
- Card images live at `res://art/cards/<patient_id>_before.png` / `_after.png`.
- **If an image is missing, show an auto-generated placeholder** (coloured panel with the patient name and caption). The game must run with zero art.

---

## 10. UI & HUD

Designed for an 8-year-old: big, icon-first, minimal reading.

| Element | Position | Notes |
|---|---|---|
| **Guide arrow** | Floating above the sleigh | Points to the *selected* call's patient. **If the bag lacks a needed item, it points to the nearest shop that has it instead** (with the item icon on the arrow). |
| **Call list** | Top-left | Up to 3 portraits with item icons needed. Selected call highlighted. D-pad / Q-E to cycle. |
| **Bag** | Bottom-centre | 4 slots with item icons |
| **Clock** | Top-right | Old-fashioned clock face + "8:42 PM" |
| **Stamina** | Bottom-left | Horseshoe-shaped bar or a carrot gauge |
| **Stars** | Top-right under clock | Running total |
| **Ring markers** | In world | Glowing pillars; the selected call's ring is brighter and visible through buildings |

Also:
- Pause menu: Resume, Restart Night, Settings, Album, Quit.
- Settings: Story card mode, music/SFX volume, invert camera, guide arrow on/off (default on).
- Title screen: snowy town backdrop, "Start Christmas Eve", "Thank-You Album", "Settings", "Quit".

---

## 11. Art & Audio Direction

### 11.1 Look
- **Cozy storybook winter wonderland.** Victorian-era village, but Christmas-card cheerful, never gloomy.
- **Night is beautiful, not scary.** Deep blue sky, falling snow, warm orange window light, candles in every window, lanterns, garlands, Christmas lights.
- Soft, rounded, slightly chunky shapes. Readable at speed.
- Palette: deep navy / midnight blue for night; warm gold / amber for light; red and evergreen accents; snow white with a cool blue tint.

### 11.2 Lighting performance
- Lots of light sources are the look. Don't use hundreds of real lights.
- Use **emissive materials** for windows, candles and bulbs + glow (WorldEnvironment glow/bloom). Use a modest number of real `OmniLight3D`s only where they matter (square, ring areas, near the sleigh).
- Sleigh carries its own lantern light.
- Snow particles that follow the camera rather than covering the whole map.

### 11.3 Story card art (AI-generated)
- Use one fixed style line in every prompt for consistency, e.g.:
  > *storybook watercolor illustration, cozy Victorian Christmas village at night, warm candlelight, soft rounded characters, gentle humor, children's picture book style, deep blue and warm gold palette*
- Same framing for every card: waist-up characters, simple background, consistent border (border added in-engine).
- Use character reference images for recurring characters (doctor, horse, King).
- Card size: 1024×768 (4:3) PNG.

### 11.4 Audio
- **Music:** music-box / sleigh-ride feel; tempo or intensity rises as midnight approaches. Choir layer added after Clara (§6 P7).
- **Key SFX:** sleigh bells (rate tied to speed), hoofbeats (rate tied to speed), snow swoosh on drift, soft "fwump" on landings and bumps, item pickup chime, treatment sparkle, world-change fanfare, horse snort when tired.
- Placeholder audio is fine for the MVP; structure the code so swapping files is trivial.

---

## 12. Controls

Controller-first. Define everything in Godot's **Input Map** as named actions.

| Action name | Controller (Xbox layout) | Keyboard |
|---|---|---|
| `accelerate` | Right Trigger | W / Up |
| `brake` | Left Trigger | S / Down |
| `steer_left` / `steer_right` | Left Stick X | A / D, Left / Right |
| `boost` | A | Space |
| `drift` | Right Bumper (or B) | Shift |
| `camera` | Right Stick | Mouse (optional) |
| `camera_reset` | Right Stick click | R |
| `call_prev` / `call_next` | D-pad Left / Right | Q / E |
| `pause` | Start | Esc |
| `confirm` / `back` | A / B | Enter / Backspace |

- Analog triggers and stick should give analog control; keyboard gives digital (with a little smoothing).
- Show controller or keyboard prompt icons based on last input used.

---

## 13. Speedrun-Ready Foundations (do now, build features later)

These are **engineering rules**, not features. Follow them from day one so speedrun support is cheap later.

1. **Fixed-timestep, deterministic gameplay.** All gameplay logic in `_physics_process` at a fixed tick. Same inputs → same result regardless of framerate.
2. **No randomness in gameplay.** Call order, weather, NPC paths, anything that affects the run is fixed by data. Cosmetic-only randomness (snow particles) is fine.
3. **One authoritative run timer**, counted in physics ticks, pausing only during full-screen cards, pause menu and loading. Not shown in MVP UI (or hidden behind a debug setting).
4. **Fixed-length interactions.** Treatment and pickup animations have constant duration and never block driving longer than defined.
5. **Every cutscene / full-screen card is skippable.**
6. **Data-driven content.** Patients, items, shops, world changes are resources, not hard-coded.
7. **Event log hook.** Emit signals for key events (`call_started`, `item_picked`, `patient_treated`, `world_changed`, `run_finished`) with the tick number. Later these power splits and ghosts.
8. **Fast restart.** "Restart Night" reloads the level quickly and cleanly with no leftover state.

---

## 14. Technical Notes (for implementation)

### 14.1 Project structure (suggested)
```
res://
  scenes/
    main/          title.tscn, main.tscn, results.tscn, album.tscn
    level/         town.tscn (greybox), world-change objects
    sleigh/        sleigh.tscn (+ horse visual), sleigh.gd
    rings/         shop_ring.tscn, patient_ring.tscn
    ui/            hud.tscn, story_card.tscn, pause_menu.tscn, settings.tscn
  scripts/
    autoload/      game_state.gd, events.gd, save_data.gd, settings.gd
    data/          item_data.gd, patient_data.gd, shop_data.gd
  data/
    items/         *.tres
    patients/      *.tres
    shops/         *.tres
  art/
    cards/         <patient_id>_before.png, <patient_id>_after.png
    icons/         item icons
  audio/
    music/ sfx/
```

### 14.2 Data resources
- **`ItemData`**: `id`, `display_name`, `icon`.
- **`ShopData`**: `id`, `display_name`, `item: ItemData`.
- **`PatientData`**: `id`, `display_name`, `location_ring_id`, `symptom_text`, `required_items: Array[ItemData]`, `hint_text`, `thank_you_text`, `world_change_id`, `card_before`, `card_after`, `card_before_caption`, `card_after_caption`, `star_thresholds_seconds: Array[float]` (3-star, 2-star).
- **Level config** (resource or exported on the level): patient queue order, max active calls (3), clock start/end, time scale.

### 14.3 Autoloads
- **`Events`** — global signal bus (see §13.7, plus `world_changed(id)`, `bag_changed`, `call_list_changed`).
- **`GameState`** — current run: clock, active calls, completed patients, bag contents, stars, run tick counter, applied upgrades.
- **`SaveData`** — persisted to `user://save.json`: unlocked album cards, cards-seen flags, best stars, best home time.
- **`Settings`** — persisted options.

### 14.4 Key systems
- **Sleigh controller** (§3)
- **Ring system:** `Area3D` + speed check → emits `shop_ring_stopped(shop)` / `patient_ring_stopped(patient)`. Has a short cooldown so stopping in a ring doesn't trigger repeatedly.
- **Call manager:** reads queue from level config, keeps up to 3 active, handles selection.
- **Treatment resolver:** checks bag vs. requirements, consumes items, awards stars, fires world change.
- **World change listeners:** nodes in group `world_change` with an exported `change_id`; on signal, run their effect (open, light, show).
- **Guide arrow:** target = selected call's ring, or nearest shop ring for the first missing item.
- **Story card presenter:** corner vs. full-screen logic, placeholder generation.

### 14.5 Coding conventions
- GDScript with static typing.
- Small, single-purpose scenes and scripts.
- No gameplay logic in UI scripts; UI listens to `Events` / reads `GameState`.
- Tuning values `@export`ed, with sensible defaults from this doc.

---

## 15. Build Milestones

Build in this order. Each milestone should be playable before moving on.

### M1 — Sleigh in a box
- Greybox town (ground, blocky buildings, streets, a few ramps, an ice patch, a powder area).
- Sleigh controller with acceleration, steering, drift, boost + stamina, surfaces, jumps, bounce-off collisions.
- Chase camera.
- Input Map for controller + keyboard.
- **Done when:** driving around is fun on its own for 5 minutes.

### M2 — Rings & bag
- Shop rings (all 6), bag with 4 slots, replace-oldest rule, bag HUD.
- One test patient ring with treatment logic and hint/thank-you text.
- **Done when:** you can fetch an item and treat a patient.

### M3 — The night
- All 8 patients as data, call manager (queue, 3 active, selection), guide arrow, clock, stars.
- Finale "Go Home" call + simple results screen.
- **Done when:** a full night can be played start to finish.

### M4 — World changes
- All 8 world changes implemented and celebrated (lights, gates, bridge, pond, path, runners, gingerbread ring, carolers).
- **Done when:** helping people visibly changes the town and opens faster routes, and every patient is still reachable without them.

### M5 — Cards, menus, saving
- Story cards (corner + first-time full-screen), placeholders, Thank-You Album.
- Title screen, pause menu, settings, save data.
- Ending sequence.
- **Done when:** the game is a complete loop from title screen to album.

### M6 — Polish pass
- Lighting/glow, snowfall, emissive windows/candles, sleigh lantern.
- SFX and music hooks (bells and hooves tied to speed).
- Tuning pass on driving and star thresholds.
- **Done when:** an 8-year-old wants to play it again.

---

## 16. Future Expansion (parking lot — NOT in MVP)

- **Speedrun mode:** visible timer, splits per patient, personal bests, ghost replay of best run, "all calls open from the start" option, instant restart button, practice mode (start from any patient).
- **Passengers:** patients who ride in the sleigh (e.g., bring Mrs. Maple to the clinic), with a comfort meter for smooth driving.
- **More content:** more districts, more patients, weather nights (blizzard, fog), harder star thresholds.
- **Horse customization:** names, hats, blankets, bells; horse happiness.
- **Thank-You Album extras:** concept sketches (including the young co-designer's drawings).
- **Steam release prep:** achievements, controller glyph polish, AI-content disclosure if AI art is shipped, store page.

---

*Designed with (and for) an 8-year-old co-designer.*
