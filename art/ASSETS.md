# House Call — art asset list and image prompts

Everything the game needs from an image generator, with the file name each picture must be saved under. The game finds pictures by file name, and a `.png` replaces the placeholder `.svg` of the same name, so nothing in the code changes when art arrives.

The horse, sleigh, doctor and buildings are 3D and built in code. They are not on this list.

## How to make them

1. **Make the style anchor first.** Generate the Baker's "poorly" figure (F11 below) until one looks right. Every later prompt uses that image as its style reference (`--sref <its URL>` in Midjourney), which is what keeps 50 pictures looking like one game.
2. **For a person's second picture, start from their first**, so the Baker poorly and the Baker happy are the same man. V8 has no character or omni reference. Open the first picture, click **Edit**, and type the new pose. If Edit can't change the pose enough, put the first picture in the **Image Prompt** slot next to the style reference and use the full prompt.
3. **Cut-outs go on a plain magenta background.** Midjourney cannot make transparent images. Flat magenta appears nowhere in a winter palette, so it can be removed cleanly. Save the raw images in `art/raw/` under the file names below and I will cut them out, crop the faces for the list and map, and put them in place.
4. **Story stills need no cutting out.** Save them straight into `art/cards/`.

## The style

Paste this at the end of every prompt:

> children's picture-book illustration, cut-paper collage style, chunky rounded shapes, soft gouache texture, cozy Victorian Christmas village, warm candlelight gold against deep midnight blue, red and evergreen accents, gentle humour, friendly simple faces with dot eyes and rosy cheeks, no text

For **cut-outs** (items, people, signs) add:

> die-cut sticker with a thick white border, whole subject in frame, centred, flat lighting, isolated on a plain solid magenta background

For **story stills** add:

> waist-up character, simple uncluttered background, soft vignette

## A. Item icons — 8 pictures, square (`--ar 1:1`), cut-outs

Save in `art/raw/`, they end up in `art/items/`.

| # | File | Prompt subject |
|---|---|---|
| A1 | `bandage.png` | a roll of white bandage with a small red cross on it |
| A2 | `blanket.png` | a folded warm red tartan blanket |
| A3 | `tissues.png` | a pale blue box of tissues with one tissue pulled up |
| A4 | `cocoa.png` | a red mug of hot cocoa with a marshmallow and curls of steam |
| A5 | `honey.png` | a jar of golden honey with a wooden honey dipper |
| A6 | `tonic.png` | a green glass medicine bottle with a red-and-white candy-cane striped neck and a cork |
| A7 | `home.png` | a tiny snowy cottage with glowing yellow windows and a smoking chimney |
| A8 | `horseshoe.png` | a silver horseshoe |

## B. Shop signs — 2 pictures, square, cut-outs

Shops that give an item reuse its icon. These two do not give one. They end up in `art/signs/`.

| # | File | Prompt subject |
|---|---|---|
| B1 | `bakery.png` | a golden pretzel and a loaf of bread |
| B2 | `forge.png` | a black anvil with a hammer resting on it |

## C. People — 16 standing figures, tall (`--ar 1:2`), cut-outs

Full body, head to boots, standing, facing the viewer. These stand in the town as paper cut-outs, and I crop each face for the list, the map and the cards. Start every prompt with "full-body standing character,". They end up in `art/people/` as `<name>_sick_body.png` and `<name>_happy_body.png`.

Who they are (use the same description in both of a person's prompts):

| Person | Description |
|---|---|
| **fizzwick** — Lights-Keeper | a skinny old man with a white moustache, round glasses, a mustard flat cap and a mustard coat |
| **king** — King | a plump jolly king with a brown beard, a gold crown and a purple robe trimmed with white fur |
| **maple** — Mother | a kind young farm woman with brown hair in a bun, a red dress and a cream shawl, expecting a baby |
| **bram** — Bridge-Keeper | a big burly man in a green coat and red scarf, with a green hat that has a small frog sitting on it |
| **greta** — Blacksmith | a strong cheerful woman with red hair under a blue spotted bandana, wearing a leather apron |
| **barnaby** — Baker | a round baker with a brown moustache, a tall white baker's hat and a white apron |
| **clara** — Choir Girl | a nine-year-old girl with yellow pigtails, a pink bow and a pink winter coat, holding a song book |
| **pip** — Skater | a small child in a blue bobble hat and blue coat with freckles, wearing ice skates |

| # | File | Pose to add after the description |
|---|---|---|
| F1 | `fizzwick_sick_body.png` | looking sorry for himself, holding up one swollen glowing-red finger, tangled in a string of unlit fairy lights |
| F2 | `fizzwick_happy_body.png` | beaming, giving a thumbs-up with a neatly bandaged finger, draped in glowing fairy lights |
| F3 | `king_sick_body.png` | mid-sneeze with a bright red nose, crown knocked crooked |
| F4 | `king_happy_body.png` | laughing with his arms in the air, clutching a handful of tissues |
| F5 | `maple_sick_body.png` | calm but tired, one hand on her round belly |
| F6 | `maple_happy_body.png` | smiling down at a swaddled newborn baby in her arms |
| F7 | `bram_sick_body.png` | hoarse and miserable, hand on his throat, the frog on his hat looking worried |
| F8 | `bram_happy_body.png` | bellowing happily with one arm raised, the frog on his hat cheering |
| F9 | `greta_sick_body.png` | wincing and hopping, holding up a big throbbing red thumb, hammer in the other hand |
| F10 | `greta_happy_body.png` | grinning, bandaged thumb up, hammer over her shoulder |
| F11 | `barnaby_sick_body.png` | green in the face, clutching his very full tummy, cookie crumbs down his apron **(make this one first: the style anchor)** |
| F12 | `barnaby_happy_body.png` | jolly, holding out a gingerbread man |
| F13 | `clara_sick_body.png` | mouth wide open but no sound coming out, worried eyes, hand at her throat |
| F14 | `clara_happy_body.png` | singing joyfully with musical notes around her |
| F15 | `pip_sick_body.png` | shivering and tearful, holding a bumped knee |
| F16 | `pip_happy_body.png` | waving, a bandage on one knee, holding a mug of cocoa |

## D. Story stills — 19 pictures, landscape (`--ar 4:3`), no cutting out

One before and one after for each person: a single still of them where they live or work. Save straight into `art/cards/`. Use the person's description from section C and reference their figure.

| # | File | Scene |
|---|---|---|
| S1 | `fizzwick_before.png` | on the dark festival stage in the town square, tangled in unlit bulbs, his sore finger glowing red like a reindeer's nose |
| S2 | `fizzwick_after.png` | the square blazing with coloured lights behind him, a big thumbs-up with his bandaged finger |
| S3 | `king_before.png` | in his throne room mid-sneeze, crown flying off his head, two guards clinging to the curtains |
| S4 | `king_after.png` | lying back in a mountain of tissues getting his tummy rubbed, one leg kicking happily |
| S5 | `maple_before.png` | sitting calmly in an armchair by the farmhouse fire, hand on her belly, while her husband has fainted on the rug with the cat sitting on his chest |
| S6 | `maple_after.png` | in the armchair holding a swaddled baby, her husband sobbing happy tears into a giant tissue |
| S7 | `bram_before.png` | at the drawbridge gatehouse in a scarf, trying to shout, only a tiny puff coming out, the frog on his hat looking concerned |
| S8 | `bram_after.png` | bellowing so loudly his hat flies off, frog and all, the drawbridge coming down behind him |
| S9 | `greta_before.png` | in her forge hopping on one foot, holding a huge throbbing thumb, a horseshoe stuck on her hammer |
| S10 | `greta_after.png` | grinning at the grindstone, sparks flying as she sharpens a sleigh runner |
| S11 | `barnaby_before.png` | flat on his back on the bakery floor in a sea of cookie crumbs, belly huge, one cookie still in his hand |
| S12 | `barnaby_after.png` | at the bakery door feeding a gingerbread man to a delighted brown horse |
| S13 | `clara_before.png` | on the church steps, mouth wide open with only a tiny squeak, the choir master behind her pulling his hair out |
| S14 | `clara_after.png` | singing on the church steps, musical notes everywhere, the church windows glowing |
| S15 | `pip_before.png` | sitting on the frozen pond with skates in the air, holding a knee, a duck skating past looking smug |
| S16 | `pip_after.png` | on a bench by the pond with a bandaged knee, sipping cocoa and waving |
| S17 | `intro.png` | the doctor, a woman with long brown hair in a top hat and red scarf, setting out in a red horse-drawn sleigh from a snowy cottage at dusk, her family waving from the door |
| S18 | `home_before.png` | a family at a glowing cottage window on Christmas Eve, children in pyjamas, a stocking on the mantel, looking out into the snow |
| S19 | `ending.png` | the doctor (the same woman with long brown hair, top hat, red scarf) arriving home in her sleigh, children running out into the snow to hug her, the whole town lit up behind, midnight |

## E. Extras, when the rest is done

| # | File | What |
|---|---|---|
| E1–E3 | `caroler1_body.png` … `caroler3_body.png` | three carolers (a man in a red coat, a woman in a green coat, a child in a blue coat), each holding a song book and a candle, singing. Tall cut-outs like section C. |
| E4 | `title.png` | title-screen backdrop: the snowy town at night from a hill, church steeple, castle, lit windows, the sleigh on the road. Wide (`--ar 16:9`). |

## F. Townsfolk and animals — optional swaps, cut-outs

These already exist as code-drawn placeholders in the same sticker style (`tools/make_art.py`), so the game does not need them. A `.png` of the same name replaces one. People go in `art/people/`, animals in `art/animals/`. Townsfolk are never poorly: one calm picture and one waving picture each. Animals are side on, **facing right** (the game flips them).

| File | What |
|---|---|
| `art/townsfolk/tf_00_calm_body.png` … `tf_83_*` | 84 generated townspeople, each different; replace any one by name (look at the SVG to see who it is) |
| `art/townsfolk/twin_girls_*`, `twin_boys_*` | the two sets of twins |
| `dog_brown.png` / `dog_brown_run.png` | a floppy-eared brown dog with a red collar, standing / bounding |
| `dog_spotty.png` / `dog_spotty_run.png` | a white dog with black patches and a blue collar, standing / bounding |
| `cat_ginger.png` / `cat_ginger_run.png` | a ginger tabby cat, sitting / running |
| `cat_grey.png` / `cat_grey_run.png` | a grey tabby cat, sitting / running |
| `horse_chestnut.png`, `horse_grey.png` | a farm horse wearing a winter blanket, standing side on |

## Count

8 icons, 2 signs, 16 figures, 19 stills: **45 pictures**, plus 4 extras. A sensible order is the anchor figure (F11), then the other 15 figures, then icons and signs, then stills.
