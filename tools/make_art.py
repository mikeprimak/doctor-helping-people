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
    if mood == "happy":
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


def head(who, mood):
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
    elif who == "doctor":  # the doctor: top hat, moustache, red scarf
        face(a, "#f2c7a2", "happy")
        a.path("M100 128 Q88 122 78 130 Q88 138 100 132 Q112 138 122 130 Q112 122 100 128 Z", "#4a3426", width=4, edge=False)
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
    coat, trim, legs, boots, tall = COATS[who]
    a = Art()
    happy = mood == "happy"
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
    elif who == "greta":
        b.path("M74 190 L126 190 L134 298 Q100 306 66 298 Z", "#8a8f9c", width=4, edge=False)
    else:
        for y in (196, 226, 256):
            b.circle(100, y, 5, trim, width=3, edge=False)
    b.extend(head(who, mood), 5, 0, 0.95)
    a.extend(b, 100 - 100 * tall, top, tall)
    return a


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
    print("art written to", os.path.normpath(ROOT))
