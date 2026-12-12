"""Slices named Gemini sheets (3x3 on magenta) into assets/icons using the keying in slice_icons.py.

    python3 tools/slice_sheets.py <sheets folder> <map.json>
map.json: {"Gemini_Generated_Image (4).jpeg": ["fashion_kurta_white", ...9 names, "" to skip], ...}"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import slice_icons as S
from PIL import Image

folder, mp = sys.argv[1], json.load(open(sys.argv[2]))
os.makedirs(S.OUT, exist_ok=True)
for fn, names in mp.items():
    rgba = S.key(Image.open(os.path.join(folder, fn)))
    n = 0
    for name, cell in zip(names, S.cells(rgba)):
        if not name:
            continue
        icon = S.finish(cell)
        if icon:
            icon.save(os.path.join(S.OUT, "icon_" + name + ".png"))
            n += 1
    print(fn, n, "icons")
