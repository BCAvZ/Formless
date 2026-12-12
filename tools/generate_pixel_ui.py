"""Generate the pixel UI: a bitmap font and the menu / HUD pieces.

    python3 tools/generate_pixel_ui.py

Writes art/ui/pixel/:
  font.png + font.fnt          plain font, 5x7 capitals, 10 px line
  font_outline.png + .fnt      same glyphs with a baked 1 px dark outline,
                               for text floating over the world
  pip_full.png, pip_empty.png  health pips (9x9)
  cursor.png                   7x5 menu cursor
  button*.png, panel.png       9-slice boxes (12x12, 4 px corners)
  slider_*.png, toggle_*.png   settings widgets
  vignette.png                 320x180 dithered dark edge for the title

Teaching note: a bitmap font is just a picture of every letter plus a text
file (.fnt, the "BMFont" format) that says where each letter sits in the
picture and how far to move the pen after it. Godot imports .fnt directly.
We draw the letters ourselves, so there is no font licence to worry about.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ui", "pixel")
WHITE = (255, 255, 255, 255)
OUTLINE = (20, 14, 32, 255)          # stays dark under any tint (dark * tint = dark)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# Each glyph: rows separated by "/", "#" = ink. 7 rows = sits on the baseline
# (cap height 7); 9 rows = has a descender (2 rows below the baseline).
GLYPHS = {
    "A": ".###./#...#/#...#/#####/#...#/#...#/#...#",
    "B": "####./#...#/#...#/####./#...#/#...#/####.",
    "C": ".###./#...#/#..../#..../#..../#...#/.###.",
    "D": "####./#...#/#...#/#...#/#...#/#...#/####.",
    "E": "#####/#..../#..../####./#..../#..../#####",
    "F": "#####/#..../#..../####./#..../#..../#....",
    "G": ".###./#...#/#..../#.###/#...#/#...#/.####",
    "H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
    "I": "###/.#./.#./.#./.#./.#./###",
    "J": "..###/...#./...#./...#./#..#./#..#./.##..",
    "K": "#...#/#..#./#.#../##.../#.#../#..#./#...#",
    "L": "#..../#..../#..../#..../#..../#..../#####",
    "M": "#...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#",
    "N": "#...#/##..#/#.#.#/#..##/#...#/#...#/#...#",
    "O": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
    "P": "####./#...#/#...#/####./#..../#..../#....",
    "Q": ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
    "R": "####./#...#/#...#/####./#.#../#..#./#...#",
    "S": ".####/#..../#..../.###./....#/....#/####.",
    "T": "#####/..#../..#../..#../..#../..#../..#..",
    "U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
    "V": "#...#/#...#/#...#/#...#/#...#/.#.#./..#..",
    "W": "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#",
    "X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#",
    "Y": "#...#/#...#/.#.#./..#../..#../..#../..#..",
    "Z": "#####/....#/...#./..#../.#.../#..../#####",
    "a": "..../..../.###/...#/.###/#..#/.###",
    "b": "#.../#.../###./#..#/#..#/#..#/###.",
    "c": "..../..../.###/#.../#.../#.../.###",
    "d": "...#/...#/.###/#..#/#..#/#..#/.###",
    "e": "..../..../.##./#..#/####/#.../.###",
    "f": "..##/.#../####/.#../.#../.#../.#..",
    "g": "..../..../.###/#..#/#..#/#..#/.###/...#/.##.",
    "h": "#.../#.../###./#..#/#..#/#..#/#..#",
    "i": "#/./#/#/#/#/#",
    "j": "..#/.../..#/..#/..#/..#/..#/..#/##.",
    "k": "#.../#.../#..#/#.#./##../#.#./#..#",
    "l": "#./#./#./#./#./#./.#",
    "m": "...../...../##.#./#.#.#/#.#.#/#.#.#/#.#.#",
    "n": "..../..../###./#..#/#..#/#..#/#..#",
    "o": "..../..../.##./#..#/#..#/#..#/.##.",
    "p": "..../..../###./#..#/#..#/#..#/###./#.../#...",
    "q": "..../..../.###/#..#/#..#/#..#/.###/...#/...#",
    "r": "..../..../#.##/##../#.../#.../#...",
    "s": "..../..../.###/#.../.##./...#/###.",
    "t": ".#../.#../####/.#../.#../.#../..##",
    "u": "..../..../#..#/#..#/#..#/#..#/.###",
    "v": "...../...../#...#/#...#/#...#/.#.#./..#..",
    "w": "...../...../#...#/#...#/#.#.#/#.#.#/.#.#.",
    "x": "..../..../#..#/#..#/.##./#..#/#..#",
    "y": "..../..../#..#/#..#/#..#/#..#/.###/...#/.##.",
    "z": "..../..../####/...#/.##./#.../####",
    "0": ".###./#...#/#..##/#.#.#/##..#/#...#/.###.",
    "1": "..#../.##../..#../..#../..#../..#../.###.",
    "2": ".###./#...#/....#/...#./..#../.#.../#####",
    "3": "####./....#/....#/.###./....#/....#/####.",
    "4": "#...#/#...#/#...#/#####/....#/....#/....#",
    "5": "#####/#..../####./....#/....#/#...#/.###.",
    "6": ".###./#..../#..../####./#...#/#...#/.###.",
    "7": "#####/....#/...#./..#../.#.../.#.../.#...",
    "8": ".###./#...#/#...#/.###./#...#/#...#/.###.",
    "9": ".###./#...#/#...#/.####/....#/....#/.###.",
    " ": "../../../../../../..",
    "!": "#/#/#/#/#/./#",
    '"': "#.#/#.#/.../.../.../.../...",
    "#": "...../.#.#./#####/.#.#./#####/.#.#./.....",
    "$": "..#../.####/#.#../.###./..#.#/####./..#..",
    "%": "##..#/##.#./...#./..#../.#.../.#.##/#..##",
    "&": ".##../#..#./.##../.#.../#.#.#/#..#./.##.#",
    "'": "#/#/./././././.",
    "(": ".#/#./#./#./#./#./.#",
    ")": "#./.#/.#/.#/.#/.#/#.",
    "*": "...../..#../#.#.#/.###./#.#.#/..#../.....",
    "+": "...../..#../..#../#####/..#../..#../.....",
    ",": "./././././././#/#",
    "-": "..../..../..../####/..../..../....",
    ".": "./././././././#",
    "/": "....#/....#/...#./..#../.#.../#..../#....",
    ":": "./././#/././#",
    ";": "./././#/././#/#",
    "<": "...#/..#./.#../#.../.#../..#./...#",
    "=": "..../..../####/..../####/..../....",
    ">": "#.../.#../..#./...#/..#./.#../#...",
    "?": ".###./#...#/....#/...#./..#../...../..#..",
    "@": ".###./#...#/#.###/#.#.#/#.###/#..../.###.",
    "[": "##/#./#./#./#./#./##",
    "\\": "#..../#..../.#.../..#../...#./....#/....#",
    "]": "##/.#/.#/.#/.#/.#/##",
    "^": "..#../.#.#./#...#/...../...../...../.....",
    "_": "...../...../...../...../...../...../#####",
    "`": "#./.#/../../../../..",
    "{": "..#/.#./.#./#../.#./.#./..#",
    "|": "#/#/#/#/#/#/#",
    "}": "#../.#./.#./..#/.#./.#./#..",
    "~": "...../...../.#..#/#.#.#/#..#./...../.....",
}
LINE_HEIGHT = 10      # px from one line to the next
BASE = 8              # baseline, px from the top of the line (1 px headroom)
GLYPH_H = 9           # 7 rows above the baseline + 2 below


def glyph_rows(ch):
    rows = GLYPHS[ch].split("/")
    return rows + ["." * len(rows[0])] * (GLYPH_H - len(rows))


def build_font(name, outline):
    pad = 1 if outline else 0
    cells = []
    for ch, _ in GLYPHS.items():
        rows = glyph_rows(ch)
        w = len(rows[0])
        im = Image.new("RGBA", (w + 2 * pad, GLYPH_H + 2 * pad), (0, 0, 0, 0))
        px = im.load()
        ink = [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"]
        if outline:
            for x, y in ink:
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        px[x + pad + dx, y + pad + dy] = OUTLINE
        for x, y in ink:
            px[x + pad, y + pad] = WHITE
        cells.append((ch, w, im))
    cols = 16
    cw = max(c[2].width for c in cells) + 1
    ch_ = GLYPH_H + 2 * pad + 1
    rows_n = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cw, rows_n * ch_), (0, 0, 0, 0))
    lines = [
        f'info face="Formless{" Outline" if outline else ""}" size={LINE_HEIGHT} bold=0 italic=0 '
        f'charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=1,1',
        f"common lineHeight={LINE_HEIGHT + 2 * pad} base={BASE + pad} scaleW={sheet.width} "
        f"scaleH={sheet.height} pages=1 packed=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(cells)}",
    ]
    for i, (ch, w, im) in enumerate(cells):
        x, y = (i % cols) * cw, (i // cols) * ch_
        sheet.paste(im, (x, y))
        # yoffset 1 = one px of headroom above the capitals; advance = width + 1 gap.
        # An outlined glyph is 1 px bigger on each side, so it starts 1 px earlier.
        lines.append(
            f"char id={ord(ch)} x={x} y={y} width={im.width} height={im.height} "
            f"xoffset={-pad} yoffset={1 - pad} xadvance={w + 1} page=0 chnl=15")
    sheet.save(f"{OUT}/{name}.png")
    with open(f"{OUT}/{name}.fnt", "w") as f:
        f.write("\n".join(lines) + "\n")


def pip(full):
    """A little drop of the blob. Full = lilac with a shine. Empty = dark glass
    (#3A305C) with a 1 px lilac rim (#8570C4) inside the dark outline, so an
    empty pip still reads on Joy's bright sky (UI spec, docs/design/ui.md).
    The HUD shows partial fill by drawing the full drop over the empty one,
    cropped from the bottom up."""
    shape = ["..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.."]
    im = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(shape):
        for x, c in enumerate(r):
            if c != "#":
                continue
            edge = any(not (0 <= y + dy < 7 and 0 <= x + dx < 7 and shape[y + dy][x + dx] == "#")
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if full:
                col = (150, 128, 214, 255) if x + y > 7 else (198, 182, 246, 255)
            else:
                col = (0x85, 0x70, 0xC4, 255) if edge else (0x3A, 0x30, 0x5C, 255)
            px[x + 1, y + 1] = col
    if full:
        px[3, 3] = (250, 246, 255, 255)
    # dark outline around the drop
    out = im.copy()
    opx = out.load()
    for y in range(9):
        for x in range(9):
            if px[x, y][3] == 0 and any(0 <= x + dx < 9 and 0 <= y + dy < 9 and px[x + dx, y + dy][3]
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                opx[x, y] = OUTLINE
    return out


def cursor():
    """7x5 lilac blob that sits left of the focused menu item (UI spec)."""
    rows = [".###...", "#####..", "######.", "#####..", ".###..."]
    im = Image.new("RGBA", (7, 5), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == "#":
                edge = y in (0, 4) or x == 0 or r[min(x + 1, 6)] != "#"
                im.putpixel((x, y), (120, 96, 190, 255) if edge else (214, 200, 250, 255))
    im.putpixel((2, 1), (250, 246, 255, 255))
    return im


def box(fill, border, light, shadow):
    """12x12 nine-slice box with 1 px dark border and a chipped corner."""
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    px = im.load()
    for y in range(12):
        for x in range(12):
            corner = (x in (0, 11)) and (y in (0, 11))
            if corner:
                continue
            if x in (0, 11) or y in (0, 11):
                px[x, y] = border
            elif y == 1:
                px[x, y] = light
            elif y == 10 or x == 10:
                px[x, y] = shadow
            else:
                px[x, y] = fill
    return im


def slider_track():
    im = Image.new("RGBA", (6, 4), (0, 0, 0, 0))
    for x in range(6):
        im.putpixel((x, 1), (40, 30, 64, 255))
        im.putpixel((x, 2), (70, 56, 104, 255))
    return im


def grabber(focus):
    rows = [".###.", "#####", "#####", "#####", ".###."]
    im = Image.new("RGBA", (5, 5), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == "#":
                edge = y in (0, 4) or x in (0, 4)
                col = (OUTLINE if edge else (250, 246, 255, 255)) if focus else \
                      (OUTLINE if edge else (190, 176, 232, 255))
                im.putpixel((x, y), col)
    return im


def toggle(on):
    im = Image.new("RGBA", (12, 7), (0, 0, 0, 0))
    px = im.load()
    for y in range(7):
        for x in range(12):
            if (x in (0, 11)) and (y in (0, 6)):
                continue
            px[x, y] = OUTLINE if x in (0, 11) or y in (0, 6) else ((120, 96, 190, 255) if on else (44, 34, 66, 255))
    kx = 6 if on else 1
    for y in range(1, 6):
        for x in range(kx, kx + 5):
            px[x, y] = (250, 246, 255, 255) if on else (130, 118, 170, 255)
    return im


def vignette():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    for y in range(H):
        for x in range(W):
            dx, dy = (x - W / 2) / (W / 2), (y - H / 2) / (H / 2)
            d = (dx * dx * 0.8 + dy * dy) ** 0.5
            f = min(max((d - 0.55) / 0.6, 0.0), 1.0)
            if f * 16 > BAYER[y % 4][x % 4]:
                px[x, y] = (8, 6, 14, 150)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    build_font("font", False)
    build_font("font_outline", True)
    pip(True).save(f"{OUT}/pip_full.png")
    pip(False).save(f"{OUT}/pip_empty.png")
    cursor().save(f"{OUT}/cursor.png")
    box((44, 34, 66, 255), OUTLINE, (66, 52, 96, 255), (34, 26, 52, 255)).save(f"{OUT}/button.png")
    box((96, 76, 150, 255), (250, 246, 255, 255), (136, 114, 196, 255), (74, 58, 118, 255)).save(f"{OUT}/button_focus.png")
    box((34, 26, 52, 255), (250, 246, 255, 255), (34, 26, 52, 255), (44, 34, 66, 255)).save(f"{OUT}/button_pressed.png")
    box((24, 18, 36, 235), OUTLINE, (40, 30, 60, 235), (18, 14, 28, 235)).save(f"{OUT}/panel.png")
    slider_track().save(f"{OUT}/slider_track.png")
    grabber(False).save(f"{OUT}/slider_grabber.png")
    grabber(True).save(f"{OUT}/slider_grabber_focus.png")
    toggle(True).save(f"{OUT}/toggle_on.png")
    toggle(False).save(f"{OUT}/toggle_off.png")
    vignette().save(f"{OUT}/vignette.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
