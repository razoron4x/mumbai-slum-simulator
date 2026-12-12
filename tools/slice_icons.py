"""Cuts the 3x3 magenta sprite sheets into transparent icons in assets/icons/.

    py tools/slice_icons.py <folder with the sheets> [--since "2026-12-11 19:10"]

Sheets are taken oldest first and matched to SHEETS below in that order. Needs Pillow and numpy."""
import datetime, glob, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "icons")
SIZE = 384

SHEETS = [
    ["style_kalari", "style_gatka", "style_pehlwani", "style_mallakhamb", "style_kabaddi", "style_guardian", "style_gas_attack", "style_vfx_editor", "xp_300"],
    ["item_masala_bomb", "item_red_chili", "item_pani_puri_blaster", "item_dhol", "item_vintage_bat", "item_golden_mango", "item_butter_launcher", "item_cricket_ball", "item_brass_knuckles"],
    ["item_knife", "item_lathi", "item_kukri", "item_golden_kukri", "item_golden_glove", "item_bazaar_ticket", "item_rupees", "item_smartphone", "item_nokia_3310"],
    ["ability_fart_bomb", "ability_fireball", "ability_street_chef", "ability_zoom_dash", "ability_lucky_chai", "ability_tiger", "fashion_neon_kurta", "fashion_sparkle_sari", "fashion_bling_shades"],
    ["fashion_royal_turban", "fashion_diamond_chain", "fashion_maharaja_top", "fashion_gold_turban", "fashion_billionaire_suit", "item_gold_bar", "item_dollar_stack", "item_gold_coin", "item_us_dollar"],
    ["item_paneer_curry", "item_day_old_curry", "item_mystery_curry", "item_chicken_curry", "item_vindaloo", "item_dal_curry", "item_fish_curry", "item_butter_chicken", "item_jalebi_tower"],
    ["item_old_newspaper", "item_scrap_metal", "item_bottle_bundle", "item_cardboard_bundle", "item_marigold_garland", "item_rupee_pouch", "item_turmeric", "item_black_pepper", "item_cardamom"],
    ["item_samosa", "item_chai_glass", "item_vada_pav", "item_masala_soda", "item_tiffin_box", "item_spilled_biryani", "item_stale_roti", "item_bruised_banana", "item_dayold_samosa"],
    ["item_copper_wire", "item_kite", "item_whoopee_cushion", "item_saffron", "item_poop", "item_raja_pearl", "item_golden_rickshaw", "item_loot_bag", "item_dung_patty"],
    ["ui_sound", "ui_stash", "ui_trade", "ui_chappal", "ui_puri", "ui_fist", "ui_shop", "ui_settings", "ui_quest"],
    ["ui_heart", "ui_energy", "ui_food", "ui_sprint", "ui_lotus", "ui_lock", "ui_gift", "ui_crown", "ui_map"],
]


def split(counts, n):
    """Cut points near 1/3 and 2/3 where the fewest foreground pixels cross."""
    cuts = [0]
    for k in (1, 2):
        c = n * k // 3
        w = int(n * 0.09)
        seg = counts[c - w : c + w]
        best = np.flatnonzero(seg == seg.min())
        cuts.append(c - w + int(best[len(best) // 2]))
    return cuts + [n]


def key(img):
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    h, w, _ = a.shape
    corners = np.concatenate([a[:12, :12].reshape(-1, 3), a[:12, -12:].reshape(-1, 3), a[-12:, :12].reshape(-1, 3), a[-12:, -12:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]  # how magenta a pixel is
    bgm = max(float(min(bg[0], bg[2]) - bg[1]), 150.0)
    hi = bgm * 0.88
    # Soft glows fade straight into the background, so anything magenta-tinted that is reachable from the
    # background without crossing an ink outline is keyed softly; purple or pink art inside an outline is kept.
    tinted = m > bgm * 0.1
    region = m > hi
    for _ in range(400):
        grown = region.copy()
        grown[1:, :] |= region[:-1, :]
        grown[:-1, :] |= region[1:, :]
        grown[:, 1:] |= region[:, :-1]
        grown[:, :-1] |= region[:, 1:]
        grown &= tinted
        if (grown == region).all():
            break
        region = grown
    lo = np.where(region, bgm * 0.1, bgm * 0.5)
    alpha = 1.0 - np.clip((m - lo) / (hi - lo), 0, 1)
    edge = (alpha > 0.02) & (alpha < 0.999)
    rgb = a.copy()
    al = np.maximum(alpha, 0.05)[..., None]
    un = (a - (1 - al) * bg) / al
    rgb[edge] = np.clip(un, 0, 255)[edge]
    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    return out


def cells(rgba):
    fg = rgba[..., 3] > 40
    h, w = fg.shape
    xs = split(fg.sum(axis=0), w)
    ys = split(fg.sum(axis=1), h)
    for r in range(3):
        for c in range(3):
            yield rgba[ys[r] : ys[r + 1], xs[c] : xs[c + 1]]


def finish(cell):
    al = cell[..., 3] > 24
    if not al.any():
        return None
    ys, xs = np.flatnonzero(al.any(axis=1)), np.flatnonzero(al.any(axis=0))
    im = Image.fromarray(cell[ys[0] : ys[-1] + 1, xs[0] : xs[-1] + 1], "RGBA")
    side = int(max(im.size) * 1.06)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return sq.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    folder = sys.argv[1]
    since = datetime.datetime(2026, 12, 11, 19, 10, tzinfo=datetime.timezone.utc).timestamp()
    if "--since" in sys.argv:
        since = datetime.datetime.strptime(sys.argv[sys.argv.index("--since") + 1], "%Y-%m-%d %H:%M").replace(tzinfo=datetime.timezone.utc).timestamp()
    files = [f for f in glob.glob(os.path.join(folder, "Gemini_Generated_Image_*.*")) if f.lower().endswith((".png", ".jpeg", ".jpg")) and os.path.getmtime(f) >= since]
    files.sort(key=os.path.getmtime)
    print(len(files), "sheets found,", len(SHEETS), "expected at most")
    os.makedirs(OUT, exist_ok=True)
    for path, names in zip(files, SHEETS):
        rgba = key(Image.open(path))
        done = 0
        for name, cell in zip(names, cells(rgba)):
            icon = finish(cell)
            if icon:
                icon.save(os.path.join(OUT, "icon_" + name + ".png"))
                done += 1
        print(os.path.basename(path), "->", names[0], "...", done, "icons")


if __name__ == "__main__":
    main()
