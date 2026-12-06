"""Title cards for the trailer: transparent 1920x1080 PNGs with tracked-out text.

ffmpeg's drawtext can't letter-space, so we draw each glyph ourselves with Pillow.
Usage: python3 tools/trailer/cards.py <out_dir>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
FONT_DIR = "/usr/share/fonts/opentype/inter/"


def tracked(draw, text, font, tracking):
    """Width of text with `tracking` extra pixels between letters."""
    return sum(draw.textlength(c, font=font) for c in text) + tracking * (len(text) - 1)


def card(path, text, size, weight="ExtraLight", tracking=0.0, y=0.5, glow=True, alpha=235):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    font = ImageFont.truetype(FONT_DIR + f"InterDisplay-{weight}.otf", size)
    d = ImageDraw.Draw(img)
    track = size * tracking
    x = (W - tracked(d, text, font, track)) / 2
    ty = H * y - size * 0.6
    for c in text:
        d.text((x, ty), c, font=font, fill=(244, 238, 255, alpha))
        x += d.textlength(c, font=font) + track
    if glow:
        # A soft lilac halo (the blob's colour) behind the letters.
        halo = img.filter(ImageFilter.GaussianBlur(size * 0.25))
        tint = Image.new("RGBA", (W, H), (190, 170, 255, 0))
        tint.putalpha(halo.getchannel("A").point(lambda a: a * 0.9))
        img = Image.alpha_composite(tint, img)
    img.save(path)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    card(out / "open.png", "a dream, trying to become real", 54, "Light", tracking=0.06)
    card(out / "title.png", "FORMLESS", 150, "Thin", tracking=0.45, y=0.47)
    card(out / "sub.png", "joy  ·  anger  ·  sadness  ·  fear", 34, "Light", tracking=0.12, y=0.62, glow=False, alpha=200)
