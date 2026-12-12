"""Contact sheets: textures tinted and composited additively on a dark background, as the game shows them."""
import os, sys
import numpy as np
from PIL import Image
SRC = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vfx")
def comp(name, tint, size, bg=(14, 12, 26)):
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    im.thumbnail(size, Image.LANCZOS)
    a = np.asarray(im, float) / 255
    out = np.ones((im.size[1], im.size[0], 3)) * (np.array(bg) / 255)
    col = a[..., :3] * (np.array(tint) / 255)
    # additive with a white-hot core where the texture itself is brightest
    out = out + col * a[..., 3:4] + 0.35 * (a[..., :3] ** 4) * a[..., 3:4]
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
def sheet(out, items, cell=(512, 512), cols=3):
    rows = (len(items) + cols - 1) // cols
    S = Image.new("RGB", (cell[0] * cols, cell[1] * rows), (14, 12, 26))
    for i, (n, t) in enumerate(items):
        S.paste(comp(n, t, cell), ((i % cols) * cell[0], (i // cols) * cell[1]))
    S.save(out)
G, P, B, W, R = (255, 190, 40), (190, 90, 255), (70, 165, 255), (255, 255, 255), (255, 90, 50)
sheet("/tmp/prev/a.png", [("flame_4x4", G), ("wisp_4x4", P), ("flame_soft_4x4", B)], cols=3)
sheet("/tmp/prev/b.png", [("lightning_4x4", B), ("smoke_4x4", W), ("explosion_4x4", R)], cols=3)
sheet("/tmp/prev/c.png", [("impact_4x4", W), ("mandala_outer", G), ("mandala_inner", G)], cols=3)
sheet("/tmp/prev/d.png", [("ring_shock", P), ("swoosh", W), ("vortex", P), ("rays", G), ("sunburst", G), ("speedlines_a", W)], cell=(384, 384), cols=3)
sheet("/tmp/prev/e.png", [("glow_soft", G), ("star4", W), ("spark_streak", G), ("shard", B), ("petal", R), ("ring_thin", B), ("pillar", G), ("vignette", W), ("ui_dots", W)], cell=(256, 256), cols=5)
sheet("/tmp/prev/f.png", [("bolt_a", B), ("bolt_b", P), ("ribbon", G), ("ui_gloss", W)], cell=(768, 192), cols=2)
