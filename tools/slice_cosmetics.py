"""Cuts the Dec 2026 cosmetic sheets into assets/icons and frees their old ids so upload_assets.py
re-uploads them. The old ids are kept in assets/ids_previous.json for rollback.

    py tools/slice_cosmetics.py <hats sheet> <trails sheet> <rainbow plate>
"""
import json, os, sys
import numpy as np
from PIL import Image
from slice_icons import ROOT, OUT, key, cells, finish

HATS = ["hat_chai", "hat_tiffin", "hat_vada", "hat_crown", "hat_season", "emote_desi", "emote_rot", "trail_steam", "trail_rupee"]
TRAILS = ["trail_pink", "trail_fire", "trail_rainbow", "trail_monsoon", "name_saffron", "name_green", "name_blue", "name_pink", "name_gold"]


def soft_key(img):
    """Keys by distance from the background colour, for pink and purple art that key() would wash out."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    corners = np.concatenate([a[:12, :12].reshape(-1, 3), a[:12, -12:].reshape(-1, 3), a[-12:, :12].reshape(-1, 3), a[-12:, -12:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    dist = np.sqrt(((a - bg) ** 2).sum(axis=2))
    t = np.clip((dist - 22.0) / (130.0 - 22.0), 0, 1)
    alpha = t * t * (3 - 2 * t)
    al = np.maximum(alpha, 0.55)[..., None]
    rgb = np.where((alpha < 0.999)[..., None], np.clip((a - (1 - al) * bg) / al, 0, 255), a)
    return np.dstack([rgb, alpha * 255]).astype(np.uint8)


def main():
    hats, trails, plate = sys.argv[1:4]
    done = []
    for path, names in ((hats, HATS), (trails, TRAILS)):
        for name, cell in zip(names, cells(key(Image.open(path)))):
            done.append((name, finish(cell)))
    done.append(("name_rainbow", finish(key(Image.open(plate)))))
    for name, path, index in (("trail_pink", trails, 0), ("emote_rot", hats, 6)):
        fixed = finish(list(cells(soft_key(Image.open(path))))[index])
        done = [(n, fixed if n == name else icon) for n, icon in done]
    ids_path = os.path.join(ROOT, "assets", "ids.json")
    prev_path = os.path.join(ROOT, "assets", "ids_previous.json")
    ids = json.load(open(ids_path))
    prev = json.load(open(prev_path)) if os.path.exists(prev_path) else {}
    for name, icon in done:
        full = "icon_cosmetic_" + name
        icon.save(os.path.join(OUT, full + ".png"))
        if full in ids:
            prev.setdefault(full, ids.pop(full))
    json.dump(prev, open(prev_path, "w"), indent=1, sort_keys=True)
    json.dump(ids, open(ids_path, "w"), indent=1, sort_keys=True)
    # preview at tile size and at in-game size, for a visual check
    sheet = Image.new("RGBA", (7 * 160, 3 * 200), (58, 64, 88, 255))
    for i, (name, icon) in enumerate(done):
        x, y = (i % 7) * 160, (i // 7) * 200
        big, small = icon.resize((150, 150), Image.LANCZOS), icon.resize((40, 40), Image.LANCZOS)
        sheet.alpha_composite(big, (x + 5, y + 5))
        sheet.alpha_composite(small, (x + 60, y + 156))
    sheet.save(os.path.join(ROOT, "assets", "cosmetics_preview.png"))
    print(len(done), "icons written")


if __name__ == "__main__":
    main()
