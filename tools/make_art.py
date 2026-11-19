"""Draws the game's paper-cutout art as SVG files.

    python tools/make_art.py

writes art/items/*.svg (bag icons), art/people/<id>_<mood>.svg (heads, for
the list, the map and the story cards) and art/people/<id>_<mood>_body.svg
(whole figures, for the cut-outs standing in town). Mood is "sick" or
"happy". Everything is one flat style: chunky shapes, a dark blue outline,
and a white paper edge all round, like a sticker.

Any of these files can be replaced by a hand-drawn one of the same name
(.svg or .png); the game only looks at the file names.
"""
import os

INK = "#1b2140"
PAPER = "#ffffff"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")


class Art:
    """A list of shapes, drawn twice: once fat and white (the paper edge),
    once for real."""

    def __init__(self):
        self.shapes = []  # (tag, attrs, fill, outlined, in_edge)

    def add(self, tag, attrs, fill, outline=True, edge=True, width=5):
        self.shapes.append((tag, attrs, fill, outline, edge, width))
        return self

    def circle(self, cx, cy, r, fill, **k):
        return self.add("circle", f'cx="{cx}" cy="{cy}" r="{r}"', fill, **k)

    def ellipse(self, cx, cy, rx, ry, fill, rot=0, **k):
        t = f' transform="rotate({rot} {cx} {cy})"' if rot else ""
        return self.add("ellipse", f'cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"{t}', fill, **k)

    def rect(self, x, y, w, h, fill, r=6, rot=0, **k):
        t = f' transform="rotate({rot} {x + w / 2} {y + h / 2})"' if rot else ""
        return self.add("rect", f'x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"{t}', fill, **k)

    def path(self, d, fill, **k):
        return self.add("path", f'd="{d}"', fill, **k)

    def line(self, d, color=INK, width=5):
        """A stroke with no fill (mouths, brows, steam). Not part of the edge."""
        self.shapes.append(("path", f'd="{d}"', None, color, False, width))
        return self

    def extend(self, other, dx=0.0, dy=0.0, scale=1.0):
        self.shapes.append(("group", (other, dx, dy, scale), None, None, None, None))
        return self

    def _draw(self, edge_pass):
        out = []
        for tag, attrs, fill, outline, edge, width in self.shapes:
            if tag == "group":
                other, dx, dy, scale = attrs
                inner = other._draw(edge_pass)
                if inner:
                    out.append(f'<g transform="translate({dx} {dy}) scale({scale})">{inner}</g>')
                continue
            if edge_pass:
                if edge:
                    out.append(f'<{tag} {attrs} fill="{PAPER}" stroke="{PAPER}" stroke-width="17" stroke-linejoin="round"/>')
            elif fill is None:
                out.append(f'<{tag} {attrs} fill="none" stroke="{outline}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
            elif outline:
                out.append(f'<{tag} {attrs} fill="{fill}" stroke="{INK}" stroke-width="{width}" stroke-linejoin="round"/>')
            else:
                out.append(f'<{tag} {attrs} fill="{fill}"/>')
        return "".join(out)

    def save(self, folder, name, view_w, view_h, pixels_w):
        os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
        pixels_h = round(pixels_w * view_h / view_w)
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{pixels_w}" height="{pixels_h}" '
               f'viewBox="0 0 {view_w} {view_h}">{self._draw(True)}{self._draw(False)}</svg>\n')
        with open(os.path.join(ROOT, folder, name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)


# --- Items ------------------------------------------------------------------------

def items():
    a = Art()  # bandage: a white roll with a red cross
    a.rect(22, 44, 84, 52, "#f4f1ea", r=12)
    a.ellipse(100, 70, 16, 26, "#e2ddd2")
    a.ellipse(100, 70, 6, 10, "#b9b2a4", outline=False, edge=False)
    a.path("M22 96 L14 110 L44 104 Z", "#f4f1ea")
    a.rect(46, 60, 30, 10, "#e23b3b", r=2, outline=False, edge=False)
    a.rect(56, 50, 10, 30, "#e23b3b", r=2, outline=False, edge=False)
    a.save("items", "bandage", 128, 128, 256)

    a = Art()  # blanket: folded red plaid
    a.rect(16, 34, 96, 64, "#d23c3c", r=14)
    for x in (40, 64, 88):
        a.rect(x - 4, 37, 8, 58, "#8f1f2a", r=0, outline=False, edge=False)
    for y in (54, 76):
        a.rect(19, y - 3, 90, 6, "#f2c94c", r=0, outline=False, edge=False)
    a.path("M16 84 Q64 100 112 84 L112 90 Q112 98 100 98 L28 98 Q16 98 16 90 Z", "#a82a33")
    a.save("items", "blanket", 128, 128, 256)

    a = Art()  # tissues: a box with one pulled up
    a.path("M46 52 Q40 22 60 16 Q70 28 80 18 Q94 30 84 52 Z", "#ffffff")
    a.rect(16, 50, 96, 56, "#6fb4ee", r=10)
    a.ellipse(64, 54, 24, 7, "#2f5f9e", outline=False, edge=False)
    a.circle(34, 84, 5, "#ffffff", outline=False, edge=False)
    a.circle(64, 88, 5, "#ffffff", outline=False, edge=False)
    a.circle(94, 84, 5, "#ffffff", outline=False, edge=False)
    a.save("items", "tissues", 128, 128, 256)

    a = Art()  # cocoa: a steaming mug with a marshmallow
    a.path("M92 62 Q120 60 118 80 Q116 98 90 96", "#e8503f")
    a.path("M92 70 Q108 69 107 80 Q106 89 91 88", "#16223f", outline=False, edge=False)
    a.path("M24 52 L96 52 L90 104 Q88 112 78 112 L42 112 Q32 112 30 104 Z", "#e8503f")
    a.ellipse(60, 52, 36, 9, "#6b3d24")
    a.rect(50, 44, 18, 12, "#fff7ec", r=4, rot=-12, width=4)
    a.line("M44 34 Q36 26 44 18 Q52 10 44 4", "#ffffff", 5)
    a.line("M70 34 Q62 26 70 18 Q78 10 70 4", "#ffffff", 5)
    a.save("items", "cocoa", 128, 128, 256)

    a = Art()  # honey: a jar with a dipper
    a.rect(84, 8, 8, 50, "#b9793a", r=3, rot=24)
    a.rect(28, 40, 72, 72, "#ffbe2e", r=18)
    a.rect(24, 28, 80, 18, "#f4e3b5", r=7)
    a.rect(42, 62, 44, 30, "#fff3cf", r=6, width=4)
    a.path("M64 68 L72 73 L72 82 L64 87 L56 82 L56 73 Z", "#f0a020", width=3, edge=False)
    a.save("items", "honey", 128, 128, 256)

    a = Art()  # peppermint tonic: a green bottle with a candy-cane neck
    a.rect(52, 6, 24, 16, "#c98a4b", r=5)
    a.rect(50, 20, 28, 30, "#ffffff", r=3)
    for y in (24, 34, 44):
        a.path(f"M52 {y + 4} L76 {y - 4} L76 {y + 1} L52 {y + 9} Z", "#e23b3b", outline=False, edge=False)
    a.path("M50 48 Q26 56 26 80 L26 104 Q26 118 40 118 L88 118 Q102 118 102 104 L102 80 Q102 56 78 48 Z", "#35b56a")
    a.rect(40, 74, 48, 30, "#eafff1", r=6, width=4)
    a.path("M64 78 Q76 82 72 94 Q64 100 56 94 Q52 82 64 78 Z", "#35b56a", width=3, edge=False)
    a.save("items", "tonic", 128, 128, 256)

    a = Art()  # home: a snowy house with a lit window
    a.rect(30, 58, 68, 52, "#c9544a", r=6)
    a.path("M18 64 L64 20 L110 64 Z", "#f4f7ff")
    a.rect(78, 26, 12, 22, "#8a4a3a", r=2)
    a.rect(54, 78, 20, 32, "#6b3d24", r=4, width=4)
    a.rect(38, 70, 14, 14, "#ffd66b", r=2, width=3)
    a.rect(78, 70, 14, 14, "#ffd66b", r=2, width=3)
    a.save("items", "home", 128, 128, 256)

    a = Art()  # horseshoe, for the horse's energy
    a.path("M30 108 L30 60 Q30 22 64 22 Q98 22 98 60 L98 108 L78 108 L78 62 Q78 42 64 42 Q50 42 50 62 L50 108 Z", "#c9ccd6")
    for x, y in ((40, 96), (40, 72), (48, 46), (64, 32), (80, 46), (88, 72), (88, 96)):
        a.circle(x, y, 3.2, INK, outline=False, edge=False)
    a.save("items", "horseshoe", 128, 128, 256)

    a = Art()  # the sleigh, seen from above, for the map
    a.path("M64 14 L96 96 L64 80 L32 96 Z", "#ffd66b")
    a.save("items", "you", 128, 128, 128)


# --- People -------------------------------------------------------------------------

def face(a, skin, mood, nose=None, cheeks="#ff9aa2", small_mouth=False, drop=False):
    """The shared head: ears, face, then eyes and mouth for the mood."""
    shade = nose or "#e3a583"
    a.circle(44, 112, 12, skin)
    a.circle(156, 112, 12, skin)
    a.circle(100, 108, 58, skin)
    if mood == "calm":  # townsfolk: dot eyes and a little smile
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.circle(80, 106, 6.5, INK, outline=False, edge=False)
        a.circle(120, 106, 6.5, INK, outline=False, edge=False)
        a.circle(82, 104, 2, "#ffffff", outline=False, edge=False)
        a.circle(122, 104, 2, "#ffffff", outline=False, edge=False)
        a.line("M84 138 Q100 150 116 138", INK, 5)
    elif mood == "happy":
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.line("M68 106 Q80 92 92 106", INK, 6)
        a.line("M108 106 Q120 92 132 106", INK, 6)
        a.path("M76 128 Q100 160 124 128 Z", "#8a2231", width=4, edge=False)
        a.path("M86 144 Q100 152 114 144 Q100 138 86 144 Z", "#ff8a8a", outline=False, edge=False)
    else:
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.circle(80, 106, 6.5, INK, outline=False, edge=False)
        a.circle(120, 106, 6.5, INK, outline=False, edge=False)
        a.circle(82, 104, 2, "#ffffff", outline=False, edge=False)
        a.circle(122, 104, 2, "#ffffff", outline=False, edge=False)
        a.line("M66 94 L90 86", INK, 5)
        a.line("M110 86 L134 94", INK, 5)
        if small_mouth:
            a.ellipse(100, 142, 6, 8, "#8a2231", width=4, edge=False)
        else:
            a.line("M80 144 Q90 134 100 142 Q110 150 120 140", INK, 5)
        if drop:
            a.path("M146 74 Q156 90 148 96 Q138 96 140 86 Z", "#7cc8ff", width=3, edge=False)
    a.ellipse(100, 122, 9, 7, shade, outline=nose is not None, edge=False, width=3)


# --- Townsfolk: every one a different person ---------------------------------------
#
# Each townsperson is generated from a spec (age, skin, hair, hat, coat,
# extras). The specs come from a fixed seed and no two are alike, apart from
# the twins, who share a spec and stand side by side in town. Files go in
# art/townsfolk/ as tf_NN_calm_body and tf_NN_wave_body (twins: twin_*).

SKINS = [("#fbd9c0", "#e8a98a"), ("#f6cfae", "#e3a583"), ("#f2c9a6", "#e0a07c"), ("#eeb48c", "#d48e66"),
         ("#d9a27a", "#b77a55"), ("#a8714f", "#8a5638"), ("#8d5a3c", "#6e4128"), ("#6b4430", "#4f2e1e")]
HAIR = {"black": "#1f1a24", "dark": "#4a2e1c", "brown": "#7a4a2a", "auburn": "#8a3a22",
        "ginger": "#d9542b", "blonde": "#f6cf4a", "grey": "#9a9aa6", "white": "#e8e8ee"}
COAT_COLOURS = ["#5a5f73", "#2f6b5a", "#7a4f8a", "#8a5a34", "#3aa0a0", "#2e4a8a", "#b8402e", "#c98a2e",
                "#6a3a4a", "#4a7a3a", "#3d6fb8", "#8a8f9c", "#c95a7a", "#2a2a36", "#a86a4a", "#5a8a8a"]
BRIGHT = ["#d8402e", "#ffd23c", "#ffffff", "#4a9be8", "#7ed957", "#ff6fa5", "#f4e3b5", "#e8933a", "#9a5ad0"]
LEGS = ["#3a3a48", "#26304f", "#4a4a5a", "#5a4a3a", "#3a4a7a", "#2a2a36"]
BOOTS = ["#16182a", "#2a2a36", "#3a2a1a", "#4a3426", "#6a2a2a"]

HATS = {  # who may wear what
    "man": ["top", "bowler", "cap", "bobble", "ushanka", "none", "none", "beret"],
    "woman": ["bonnet", "bobble", "earmuffs", "beret", "ushanka", "none", "none", "hood"],
    "oldman": ["top", "bowler", "cap", "ushanka", "none"],
    "oldwoman": ["bonnet", "hood", "beret", "none", "none"],
    "boy": ["bobble", "cap", "earmuffs", "ushanka", "none"],
    "girl": ["bobble", "earmuffs", "beret", "hood", "none"],
}
HAIRDOS = {
    "man": ["short", "short", "curly", "long"],
    "woman": ["bun", "long", "bob", "curly", "plait"],
    "oldman": ["tufts", "short"],
    "oldwoman": ["bun", "curly"],
    "boy": ["short", "curly", "short"],
    "girl": ["pigtails", "bob", "long", "plait"],
}
EXTRAS = {
    "man": ["scarf", "scarf", "satchel", "parcel", "none", "none", "lantern", "apron"],
    "woman": ["scarf", "shawl", "parcel", "basket", "none", "muff"],
    "oldman": ["scarf", "cane", "none", "lantern"],
    "oldwoman": ["shawl", "shawl", "basket", "cane", "scarf"],
    "boy": ["scarf", "sled", "none", "scarf"],
    "girl": ["scarf", "muff", "none", "doll"],
}
HEIGHTS = {"man": (0.96, 1.0), "woman": (0.91, 0.96), "oldman": (0.86, 0.92), "oldwoman": (0.84, 0.88),
           "boy": (0.72, 0.8), "girl": (0.72, 0.8)}
AGES = ["man", "woman", "man", "woman", "oldman", "oldwoman", "boy", "girl", "man", "woman"]


def folk_specs(count, seed=1224):
    import random
    rng = random.Random(seed)
    specs = {}
    seen = set()
    i = 0
    while len(specs) < count:
        age = AGES[i % len(AGES)]
        i += 1
        skin = rng.choice(SKINS)
        if age.startswith("old"):
            hair = rng.choice(["grey", "white", "white"])
        else:
            hair = rng.choice(["black", "dark", "brown", "auburn", "ginger", "blonde"])
        spec = {
            "age": age, "skin": skin, "hair": hair, "hairdo": rng.choice(HAIRDOS[age]),
            "hat": rng.choice(HATS[age]), "hat_colour": rng.choice(BRIGHT + COAT_COLOURS),
            "coat": rng.choice(COAT_COLOURS), "trim": rng.choice(BRIGHT), "legs": rng.choice(LEGS),
            "boots": rng.choice(BOOTS), "extra": rng.choice(EXTRAS[age]),
            "glasses": rng.random() < (0.55 if age.startswith("old") else 0.15),
            "whiskers": rng.choice(["moustache", "beard", "whiskers", "none", "none"]) if age in ("man", "oldman") else "none",
            "tall": rng.uniform(*HEIGHTS[age]),
        }
        # Nobody alike: no two share a coat and hat, or a face and hair.
        keys = [("coat", age, spec["coat"], spec["hat"]), ("face", spec["skin"], spec["hair"], spec["hairdo"], spec["hat"])]
        if any(k in seen for k in keys):
            continue
        seen.update(keys)
        specs[f"tf_{len(specs):02d}"] = spec
    # Twins: one spec each, used for two people standing together.
    specs["twin_girls"] = {"age": "girl", "skin": SKINS[1], "hair": "blonde", "hairdo": "pigtails", "hat": "none",
                           "hat_colour": "#ff6fa5", "coat": "#ff8fbb", "trim": "#ffffff", "legs": "#ffffff",
                           "boots": "#8a3a4a", "extra": "scarf", "glasses": False, "whiskers": "none", "tall": 0.74}
    specs["twin_boys"] = {"age": "boy", "skin": SKINS[6], "hair": "black", "hairdo": "short", "hat": "bobble",
                          "hat_colour": "#7ed957", "coat": "#2f6b5a", "trim": "#d8402e", "legs": "#3a4a7a",
                          "boots": "#16182a", "extra": "scarf", "glasses": False, "whiskers": "none", "tall": 0.76}
    return specs


FOLK = folk_specs(84)


def _hat(a, hat, colour):
    if hat == "top":
        a.rect(62, 0, 76, 66, "#22222e", r=5)
        a.rect(62, 44, 76, 10, colour, r=0, outline=False, edge=False)
        a.rect(38, 60, 124, 14, "#22222e", r=7)
    elif hat == "bowler":
        a.path("M52 74 Q52 22 100 20 Q148 22 148 74 Z", "#2a2a36")
        a.rect(34, 66, 132, 14, "#2a2a36", r=7)
        a.rect(54, 58, 92, 8, colour, r=0, outline=False, edge=False)
    elif hat == "cap":
        a.path("M40 84 Q42 38 100 36 Q158 38 160 84 Q100 70 40 84 Z", colour)
        a.path("M60 84 Q100 74 150 84 L166 98 Q100 90 52 96 Z", "#2a2a36")
    elif hat == "bobble":
        a.path("M40 86 Q42 34 100 32 Q158 34 160 86 Q100 70 40 86 Z", colour)
        a.rect(34, 76, 132, 20, "#f4f1ea", r=10)
        a.circle(100, 26, 15, "#f4f1ea")
    elif hat == "ushanka":
        a.rect(30, 80, 30, 64, "#8a6a4a", r=14)
        a.rect(140, 80, 30, 64, "#8a6a4a", r=14)
        a.path("M42 80 Q44 30 100 28 Q156 30 158 80 Z", colour)
        a.rect(34, 66, 132, 24, "#8a6a4a", r=12)
    elif hat == "beret":
        a.ellipse(96, 54, 66, 26, colour, rot=-8)
        a.circle(96, 26, 6, colour)
    elif hat == "bonnet":
        a.path("M30 120 Q24 30 100 26 Q176 30 170 120 Q150 70 100 66 Q50 70 30 120 Z", colour)
        a.path("M40 128 L60 170 L70 160 Z", "#f4f1ea", width=4)
        a.path("M160 128 L140 170 L130 160 Z", "#f4f1ea", width=4)
    elif hat == "hood":
        a.path("M24 150 Q14 20 100 18 Q186 20 176 150 Q164 66 100 62 Q36 66 24 150 Z", colour)
        a.line("M30 146 Q22 28 100 26 Q178 28 170 146", "#f4f1ea", 7)  # fur trim
    elif hat == "earmuffs":
        a.line("M40 100 Q40 30 100 30 Q160 30 160 100", INK, 8)
        a.circle(38, 108, 20, colour)
        a.circle(162, 108, 20, colour)


def townsfolk_head(who, mood):
    """Townsfolk are never poorly: "calm" walking about, "wave" waving."""
    f = FOLK[who]
    a = Art()
    m = "happy" if mood == "wave" else "calm"
    hair = HAIR[f["hair"]]
    hat = f["hat"]
    do = f["hairdo"]
    skin, nose = f["skin"]
    covered = hat in ("hood", "bonnet", "ushanka")
    # Hair that shows behind the head.
    if not covered:
        if do == "long":
            a.path("M40 100 Q34 60 100 56 Q166 60 160 100 L170 186 Q150 198 132 190 L140 110 L60 110 L68 190 Q50 198 30 186 Z", hair)
        elif do == "bob":
            a.path("M38 120 Q32 50 100 46 Q168 50 162 120 L162 160 L138 160 L140 100 L60 100 L62 160 L38 160 Z", hair)
        elif do == "pigtails":
            a.ellipse(30, 120, 18, 30, hair, rot=14)
            a.ellipse(170, 120, 18, 30, hair, rot=-14)
        elif do == "plait":
            a.path("M140 120 Q176 150 160 196 Q150 200 146 190 Q160 150 132 128 Z", hair)
        elif do == "bun" and hat in ("none", "earmuffs"):
            a.circle(100, 40, 22, hair)
        elif do == "curly":
            for x, y in ((42, 96), (158, 96), (46, 130), (154, 130)):
                a.circle(x, y, 18, hair)
        elif do == "tufts":
            a.path("M44 96 Q40 130 54 146 L60 100 Z", hair)
            a.path("M156 96 Q160 130 146 146 L140 100 Z", hair)
        if do in ("short", "curly", "bob", "long", "plait", "bun") and hat == "none":
            a.path("M42 108 Q34 48 100 44 Q166 48 158 108 Q140 80 100 80 Q60 80 42 108 Z", hair)
    face(a, skin, m, nose=nose)
    if f["whiskers"] == "beard":
        a.path("M52 128 Q60 176 100 178 Q140 176 148 128 Q124 150 100 134 Q76 150 52 128 Z", hair, edge=False)
    elif f["whiskers"] == "moustache":
        a.path("M100 130 Q84 124 72 134 Q86 142 100 136 Q114 142 128 134 Q116 124 100 130 Z", hair, width=4, edge=False)
    elif f["whiskers"] == "whiskers":
        a.path("M46 110 Q44 150 70 156 L64 122 Z", hair, edge=False)
        a.path("M154 110 Q156 150 130 156 L136 122 Z", hair, edge=False)
    if f["glasses"]:
        a.line("M66 106 A13 13 0 1 0 92 106 A13 13 0 1 0 66 106", INK, 4)
        a.line("M108 106 A13 13 0 1 0 134 106 A13 13 0 1 0 108 106", INK, 4)
        a.line("M92 106 L108 106", INK, 4)
    # A fringe in front, when no hat hides it.
    if hat in ("none", "earmuffs") and do != "tufts":
        a.path("M46 100 Q52 60 100 58 Q148 60 154 100 Q126 78 100 84 Q74 78 46 100 Z", hair, edge=False)
    if do == "pigtails" and not covered:
        a.circle(36, 96, 7, f["trim"], width=3, edge=False)
        a.circle(164, 96, 7, f["trim"], width=3, edge=False)
    _hat(a, hat, f["hat_colour"])
    return a


def folk_extras(b, f, happy):
    """Things a townsperson wears or carries, drawn over the coat."""
    e = f["extra"]
    if e == "scarf":
        b.path("M60 166 Q100 186 140 166 L144 188 Q100 206 56 188 Z", f["trim"], width=4)
        b.rect(116, 180, 20, 46, f["trim"], r=5, width=4)
    elif e == "shawl":
        b.path("M58 172 Q100 150 142 172 L150 236 Q100 214 50 236 Z", f["trim"], width=4, edge=False)
    elif e == "satchel":
        b.path("M62 176 L150 290 L136 298 L56 188 Z", "#6a4a2a", width=4, edge=False)
        b.rect(118, 250, 50, 40, "#8a6a3a", r=6, width=4)
    elif e == "apron":
        b.path("M76 196 L124 196 L132 296 Q100 304 68 296 Z", "#f4f1ea", width=4, edge=False)
    elif e == "parcel" and not happy:
        b.rect(66, 222, 68, 50, "#c9483f", r=4)
        b.rect(94, 222, 12, 50, "#ffd23c", r=0, width=3, edge=False)
        b.rect(66, 240, 68, 12, "#ffd23c", r=0, width=3, edge=False)
    elif e == "basket" and not happy:
        b.line("M140 252 Q166 214 190 252", "#8a6a3a", 6)
        b.path("M134 250 L196 250 L188 290 L142 290 Z", "#b8864a", width=4)
    elif e == "muff" and not happy:
        b.ellipse(100, 250, 40, 22, "#f4f1ea")
    elif e == "lantern" and not happy:
        b.line("M162 258 L162 272", INK, 4)
        b.rect(148, 272, 28, 34, "#ffd23c", r=5, width=4)
    elif e == "cane" and not happy:
        b.line("M164 258 L176 352", "#6a4a2a", 8)
    elif e == "sled" and not happy:
        b.line("M150 256 L190 330", "#8a6a3a", 4)
        b.rect(160, 330, 40, 12, "#d8402e", r=4, width=4)
    elif e == "doll" and not happy:
        b.circle(52, 236, 12, "#f6cfae", width=3)
        b.rect(42, 246, 20, 26, f["trim"], r=6, width=3)
    if f["age"] in ("woman", "oldwoman", "girl"):  # a skirt to the boots
        b.path("M50 290 Q100 304 150 290 L160 334 Q100 348 40 334 Z", f["coat"], edge=False)
    if e not in ("scarf", "shawl", "apron"):
        for y in (196, 226, 256):
            b.circle(100, y, 5, f["trim"], width=3, edge=False)


def head(who, mood):
    if who in FOLK:
        return townsfolk_head(who, mood)
    a = Art()
    sick = mood == "sick"
    if who == "fizzwick":  # old lights-keeper: flat cap, glasses, white moustache
        a.path("M46 90 Q40 120 52 140 L60 100 Z", "#e8e8ee")
        a.path("M154 90 Q160 120 148 140 L140 100 Z", "#e8e8ee")
        face(a, "#f0c4a0", mood, drop=sick)
        a.line("M65 106 A15 15 0 1 0 95 106 A15 15 0 1 0 65 106", INK, 4)
        a.line("M105 106 A15 15 0 1 0 135 106 A15 15 0 1 0 105 106", INK, 4)
        a.line("M95 106 L105 106", INK, 4)
        a.path("M100 130 Q84 124 70 136 Q84 146 100 136 Q116 146 130 136 Q116 124 100 130 Z", "#f4f4f8", width=4, edge=False)
        a.path("M40 78 Q44 36 100 34 Q156 36 160 78 Q100 64 40 78 Z", "#c9972e")
        a.path("M36 80 Q70 66 104 74 Q72 92 36 92 Z", "#a87a1e")
    elif who == "king":  # crown, beard, and a very red nose when sneezy
        a.path("M44 110 Q40 176 100 180 Q160 176 156 110 Z", "#8a5a34")
        face(a, "#f2c9a6", mood, nose="#ff4d4d" if sick else "#f0a58c", drop=sick)
        a.path("M52 128 Q60 172 100 174 Q140 172 148 128 Q124 150 100 132 Q76 150 52 128 Z", "#8a5a34", edge=False)
        a.path("M44 70 L40 22 L66 48 L100 14 L134 48 L160 22 L156 70 Z", "#ffd23c")
        a.rect(42, 62, 116, 16, "#ffd23c", r=4)
        a.circle(100, 70, 6, "#e23b3b", width=3, edge=False)
        a.circle(70, 70, 5, "#4aa3ff", width=3, edge=False)
        a.circle(130, 70, 5, "#4aa3ff", width=3, edge=False)
    elif who == "maple":  # mother: brown hair in a bun
        a.circle(100, 36, 22, "#7a4a2a")
        a.path("M40 120 Q30 50 100 46 Q170 50 160 120 Q160 150 150 160 L150 100 Q100 70 50 100 L50 160 Q40 150 40 120 Z", "#7a4a2a")
        face(a, "#f6cfae", mood, drop=sick)
        a.path("M46 96 Q60 56 110 54 Q146 60 154 96 Q124 74 96 78 Q70 80 46 96 Z", "#7a4a2a", edge=False)
    elif who == "bram":  # bridge-keeper: green hat with a frog on it, scarf
        face(a, "#e9b991", mood, nose="#ff7a6a" if sick else None)
        a.path("M60 150 Q100 170 140 150 L146 176 Q100 196 54 176 Z", "#d84a3a")
        a.rect(118, 160, 20, 34, "#d84a3a", r=5)
        a.path("M38 82 Q40 40 100 38 Q160 40 162 82 Q100 66 38 82 Z", "#3f7d4f")
        a.rect(32, 74, 136, 16, "#2f6140", r=8)
        a.ellipse(100, 30, 22, 15, "#7ed957")
        a.circle(88, 18, 8, "#7ed957")
        a.circle(112, 18, 8, "#7ed957")
        a.circle(88, 18, 3, INK, outline=False, edge=False)
        a.circle(112, 18, 3, INK, outline=False, edge=False)
        a.line("M90 34 Q100 40 110 34", INK, 3)
    elif who == "greta":  # blacksmith: red hair, bandana, a smudge of soot
        a.path("M38 120 Q34 60 100 50 Q166 60 162 120 Q168 160 150 170 L148 110 L52 110 L50 170 Q32 160 38 120 Z", "#d9542b")
        face(a, "#eeb48c", mood, drop=sick)
        a.ellipse(128, 132, 9, 5, "#5a4a44", rot=-20, outline=False, edge=False)
        a.path("M42 92 Q46 48 100 46 Q154 48 158 92 Q100 72 42 92 Z", "#3d6fb8")
        a.path("M156 74 L182 60 L176 82 L186 98 L158 90 Z", "#3d6fb8")
        a.circle(74, 72, 4, "#ffffff", outline=False, edge=False)
        a.circle(100, 62, 4, "#ffffff", outline=False, edge=False)
        a.circle(126, 72, 4, "#ffffff", outline=False, edge=False)
    elif who == "barnaby":  # baker: tall white hat, moustache, green about the gills
        face(a, "#f4c9a4", mood, cheeks="#a9d98a" if sick else "#ff9aa2", drop=sick)
        a.path("M100 128 Q86 122 74 132 Q86 142 100 134 Q114 142 126 132 Q114 122 100 128 Z", "#6b3d24", width=4, edge=False)
        a.path("M52 70 Q20 60 34 34 Q44 12 70 22 Q84 2 108 12 Q132 2 142 26 Q172 30 166 54 Q164 68 148 70 Z", "#ffffff")
        a.rect(50, 62, 100, 22, "#f0f0f4", r=6)
    elif who == "clara":  # choir girl: yellow pigtails, a pink bow
        a.ellipse(30, 120, 18, 30, "#f6cf4a", rot=14)
        a.ellipse(170, 120, 18, 30, "#f6cf4a", rot=-14)
        a.path("M40 108 Q36 46 100 44 Q164 46 160 108 Q150 80 100 78 Q50 80 40 108 Z", "#f6cf4a")
        face(a, "#fbd9c0", mood, small_mouth=sick)
        a.path("M44 100 Q54 56 100 54 Q146 56 156 100 Q130 70 100 84 Q70 70 44 100 Z", "#f6cf4a", edge=False)
        a.path("M100 44 L66 24 L70 58 Z", "#ff6fa5")
        a.path("M100 44 L134 24 L130 58 Z", "#ff6fa5")
        a.circle(100, 44, 9, "#ff8fbb")
    elif who == "pip":  # skater: blue bobble hat, freckles
        a.path("M42 110 Q40 150 56 156 L58 104 Z", "#5a3a26")
        a.path("M158 110 Q160 150 144 156 L142 104 Z", "#5a3a26")
        face(a, "#f3c39c", mood, drop=sick)
        for x, y in ((72, 118), (80, 122), (120, 122), (128, 118)):
            a.circle(x, y, 2.2, "#b9734a", outline=False, edge=False)
        a.path("M40 86 Q42 34 100 32 Q158 34 160 86 Q100 70 40 86 Z", "#4a9be8")
        a.rect(34, 76, 132, 20, "#ffffff", r=10)
        a.circle(100, 26, 15, "#ffffff")
    elif who == "doctor":  # the doctor: a woman with long brown hair, top hat, red scarf
        a.path("M40 100 Q34 60 100 56 Q166 60 160 100 L170 186 Q150 198 132 190 L140 110 L60 110 L68 190 Q50 198 30 186 Z", "#6b3d1e")
        face(a, "#f2c7a2", "happy")
        a.path("M46 104 Q52 70 100 68 Q148 70 154 104 Q128 84 100 88 Q72 84 46 104 Z", "#6b3d1e", edge=False)
        a.path("M58 156 Q100 176 142 156 L146 180 Q100 198 54 180 Z", "#d84a3a")
        a.rect(58, 6, 84, 62, "#26304f", r=6)
        a.rect(58, 46, 84, 12, "#d84a3a", r=0, outline=False, edge=False)
        a.rect(34, 62, 132, 14, "#26304f", r=7)
    return a


COATS = {
    # who: (coat, trim, legs, boots, height of the figure 0..1)
    "fizzwick": ("#c9972e", "#8a6418", "#4a4a5a", "#2a2a36", 0.95),
    "king": ("#8a3fb0", "#ffffff", "#8a3fb0", "#3a2a1a", 1.0),
    "maple": ("#c9483f", "#f4e3b5", "#7a8fb8", "#4a3426", 0.97),
    "bram": ("#4f8a5e", "#d84a3a", "#5a4a3a", "#2a2a36", 1.0),
    "greta": ("#6a4a3a", "#d9d2c4", "#4a4a5a", "#2a2a36", 1.0),
    "barnaby": ("#f4f1ea", "#d9d2c4", "#5a6a8a", "#3a2a1a", 0.97),
    "clara": ("#ff8fbb", "#ffffff", "#ffffff", "#8a3a4a", 0.82),
    "pip": ("#4a9be8", "#ffffff", "#3a4a7a", "#e8e8ee", 0.82),
    "doctor": ("#26304f", "#d84a3a", "#26304f", "#16182a", 1.0),
}


def body(who, mood):
    """A whole standing figure, 200 wide by 380 tall, feet at the bottom."""
    if who in FOLK:
        f = FOLK[who]
        coat, trim, legs, boots, tall = f["coat"], f["trim"], f["legs"], f["boots"], f["tall"]
    else:
        coat, trim, legs, boots, tall = COATS[who]
    a = Art()
    happy = mood in ("happy", "wave")
    top = 380 - 380 * tall
    b = Art()  # drawn as if full height, then squashed to `tall`
    b.rect(72, 286, 22, 62, legs, r=6)
    b.rect(106, 286, 22, 62, legs, r=6)
    b.ellipse(80, 356, 20, 12, boots)
    b.ellipse(120, 356, 20, 12, boots)
    # Arms: down and droopy when poorly, up and waving when happy.
    if happy:
        b.rect(20, 132, 26, 82, coat, r=12, rot=-28)
        b.rect(154, 132, 26, 82, coat, r=12, rot=28)
        b.circle(16, 130, 14, trim)
        b.circle(184, 130, 14, trim)
    else:
        b.rect(34, 170, 26, 86, coat, r=12, rot=12)
        b.rect(140, 170, 26, 86, coat, r=12, rot=-12)
        b.circle(38, 258, 14, trim)
        b.circle(162, 258, 14, trim)
    b.path("M62 172 Q100 158 138 172 L154 300 Q100 316 46 300 Z", coat)
    if who == "barnaby":
        b.path("M76 196 L124 196 L132 296 Q100 304 68 296 Z", "#ffffff", width=4, edge=False)
    elif who == "king":
        b.path("M48 286 Q100 302 152 286 L154 300 Q100 316 46 300 Z", "#ffffff", width=4, edge=False)
        b.rect(92, 166, 16, 124, "#ffd23c", r=3, width=4, edge=False)
    elif who in FOLK:
        folk_extras(b, FOLK[who], happy)
    elif who == "greta":
        b.path("M74 190 L126 190 L134 298 Q100 306 66 298 Z", "#8a8f9c", width=4, edge=False)
    else:
        for y in (196, 226, 256):
            b.circle(100, y, 5, trim, width=3, edge=False)
    b.extend(head(who, mood), 5, 0, 0.95)
    a.extend(b, 100 - 100 * tall, top, tall)
    return a


# --- Animals: side view, facing right -------------------------------------------------

def dog(fur, patch, collar, run):
    """300 x 200, paws at the bottom."""
    a = Art()
    if run:  # stretched out mid-bound
        a.rect(56, 120, 20, 56, fur, r=8, rot=40)
        a.rect(92, 124, 20, 52, fur, r=8, rot=-30)
        a.rect(176, 124, 20, 52, fur, r=8, rot=34)
        a.rect(212, 120, 20, 56, fur, r=8, rot=-44)
        a.path("M60 112 Q34 90 28 64 Q40 70 70 100 Z", fur)  # tail up
    else:
        for x in (70, 104, 178, 212):
            a.rect(x - 10, 128, 22, 58, fur, r=8)
        a.path("M62 110 Q30 100 26 70 Q42 78 70 98 Z", fur)
    a.ellipse(142, 118, 92, 40, fur)
    a.ellipse(120, 110, 30, 22, patch, outline=False, edge=False)
    a.rect(198, 72, 36, 22, collar, r=8, rot=-30)
    a.circle(232, 70, 40, fur)
    a.ellipse(266, 84, 26, 18, fur)
    a.circle(288, 80, 9, INK, outline=False, edge=False)
    a.circle(240, 60, 6.5, INK, outline=False, edge=False)
    a.circle(242, 58, 2, "#ffffff", outline=False, edge=False)
    a.line("M262 98 Q272 104 282 98", INK, 4)
    if run:
        a.path("M270 98 Q276 120 266 120 Q260 116 264 100 Z", "#ff7a8a", width=3, edge=False)
    a.ellipse(214, 66, 14, 30, patch, rot=20)  # floppy ear
    return a


def cat(fur, stripe, run):
    """240 x 200."""
    a = Art()
    if run:
        a.path("M40 90 Q14 70 20 40 Q30 60 50 80 Z", fur)
        a.rect(56, 124, 16, 50, fur, r=7, rot=40)
        a.rect(150, 124, 16, 50, fur, r=7, rot=-40)
        a.ellipse(110, 118, 70, 28, fur)
        for x in (90, 112, 134):
            a.line(f"M{x} 94 L{x - 6} 110", stripe, 6)
        hx, hy = 180, 98
    else:  # sitting
        a.path("M56 180 Q10 176 20 140 Q30 160 70 168 Z", fur)
        a.ellipse(104, 140, 52, 46, fur)
        a.rect(116, 140, 18, 50, fur, r=8)
        a.rect(140, 140, 18, 50, fur, r=8)
        for y in (116, 136, 156):
            a.line(f"M68 {y} L84 {y + 4}", stripe, 6)
        hx, hy = 148, 84
    a.path(f"M{hx - 30} {hy - 14} L{hx - 26} {hy - 52} L{hx - 4} {hy - 26} Z", fur)
    a.path(f"M{hx + 30} {hy - 14} L{hx + 26} {hy - 52} L{hx + 4} {hy - 26} Z", fur)
    a.circle(hx, hy, 36, fur)
    a.circle(hx + 8, hy - 4, 5.5, INK, outline=False, edge=False)
    a.circle(hx + 26, hy - 4, 5.5, INK, outline=False, edge=False)
    a.path(f"M{hx + 14} {hy + 8} L{hx + 22} {hy + 8} L{hx + 18} {hy + 13} Z", "#ff8a9a", width=2, edge=False)
    a.line(f"M{hx + 34} {hy + 10} L{hx + 52} {hy + 6}", INK, 3)
    a.line(f"M{hx + 34} {hy + 16} L{hx + 52} {hy + 18}", INK, 3)
    return a


def horse(coat, mane, blanket):
    """360 x 300, standing."""
    a = Art()
    for x in (90, 124, 236, 270):
        a.rect(x - 11, 170, 24, 112, coat, r=8)
        a.rect(x - 13, 268, 28, 18, INK, r=5, outline=False)
    a.path("M70 120 Q30 140 40 220 Q54 180 76 150 Z", mane)  # tail
    a.ellipse(180, 150, 120, 52, coat)
    a.path("M120 108 Q180 96 230 108 L236 176 Q180 190 116 176 Z", blanket, width=4)
    a.rect(120, 140, 116, 8, "#ffd23c", r=3, outline=False, edge=False)
    a.path("M258 130 Q262 70 288 40 L318 52 Q300 100 300 140 Z", coat)
    a.ellipse(312, 66, 38, 22, coat, rot=30)
    a.path("M262 120 Q258 70 282 34 Q276 80 286 120 Z", mane)
    a.path("M286 34 L292 12 L302 36 Z", coat)
    a.circle(306, 52, 6, INK, outline=False, edge=False)
    a.circle(308, 50, 2, "#ffffff", outline=False, edge=False)
    a.circle(340, 82, 4, INK, outline=False, edge=False)
    return a


ANIMALS = {
    "dog_brown": lambda run: dog("#a8683a", "#f4e3c8", "#d8402e", run),
    "dog_spotty": lambda run: dog("#f4f1ea", "#2a2a36", "#3d6fb8", run),
    "cat_ginger": lambda run: cat("#e8933a", "#b8622a", run),
    "cat_grey": lambda run: cat("#8a8f9c", "#5a5f6c", run),
}


def animals():
    for name, draw in ANIMALS.items():
        w = 300 if name.startswith("dog") else 240
        draw(False).save("animals", name, w, 200, w)
        draw(True).save("animals", name + "_run", w, 200, w)
    horse("#8a4a24", "#3a2014", "#c9483f").save("animals", "horse_chestnut", 360, 300, 360)
    horse("#e8e4dc", "#b8b0a0", "#2f6b5a").save("animals", "horse_grey", 360, 300, 360)


def townsfolk():
    for who in FOLK:
        for mood in ("calm", "wave"):
            body(who, mood).save("townsfolk", f"{who}_{mood}_body", 200, 380, 300)


def people():
    for who in COATS:
        for mood in ("sick", "happy"):
            if who == "doctor" and mood == "sick":
                continue
            head(who, mood).save("people", f"{who}_{mood}", 200, 200, 400)
            body(who, mood).save("people", f"{who}_{mood}_body", 200, 380, 300)


if __name__ == "__main__":
    items()
    people()
    townsfolk()
    animals()
    print("art written to", os.path.normpath(ROOT))
