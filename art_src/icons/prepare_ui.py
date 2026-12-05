"""Cut painted interface atlases and rasterize small controls for Godot."""

import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation, label

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "environment"))
from prepare import split_grid

DEST = Path(__file__).resolve().parents[2] / "assets/icons/ui"
MAIN = (
    "build harvest helmet home people objects flask planet "
    "room tunnel mine bridge pier lift cargo_lift rocket"
).split()
EQUIPMENT = (
    "drill drill_lift probe repair warning frost power research_ready "
    "ladder lamp _ blueprint storage trash settings map_pin"
).split()
SIZE = 96
INK = "#14323d"
LIGHT = "#eaf7f2"
TEAL = "#8ee5d5"
GOLD = "#ffce7e"


def save(image, name):
    image.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(DEST / f"{name}.png", optimize=True)


def cut_icon(cell, name):
    cell = cell.convert("RGBA")
    alpha = np.asarray(cell.getchannel("A"))
    components, count = label(alpha > 55)
    if not count:
        raise ValueError(f"No artwork for {name}")
    sizes = np.bincount(components.ravel())
    sizes[0] = 0
    kept = sizes[components] >= max(6, sizes.max() * 0.006)
    matte = Image.fromarray(np.where(binary_dilation(kept, iterations=2), alpha, 0).astype(np.uint8))
    cell.putalpha(matte)
    bbox = matte.getbbox()
    # Keep the original silhouette and a consistent margin at touch-button size.
    sprite = cell.crop(bbox)
    sprite.thumbnail((212, 212), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (256, 256))
    out.paste(sprite, ((256 - sprite.width) // 2, (256 - sprite.height) // 2))
    save(out, name)


def cut(sheet, names):
    for index, name in enumerate(names):
        if name != "_":
            cut_icon(split_grid(sheet, 4, index), name)


def render_control(name):
    canvas = Image.new("RGBA", (192, 192))
    draw = ImageDraw.Draw(canvas)

    def xy(values):
        return tuple(round(v * 8) for v in values)

    def stroke(points, w=2.25, color=LIGHT):
        # Rounded ends and an outline preserve the shape over teal and orange buttons.
        coords = [xy(p) for p in points]
        for width, ink in ((w + 0.9, INK), (w, color)):
            px = round(width * 8)
            draw.line(coords, fill=ink, width=px, joint="curve")
            for x, y in coords:
                r = (px - 1) / 2
                draw.ellipse((x - r, y - r, x + r, y + r), fill=ink)

    def circle(box, color=LIGHT, fill=None):
        draw.ellipse(xy(box), outline=INK, width=22, fill=fill)
        inner = tuple(v + (0.48 if i < 2 else -0.48) for i, v in enumerate(box))
        draw.ellipse(xy(inner), outline=color, width=13)

    def box(bounds, fill, accent=None, corner=2):
        draw.rounded_rectangle(xy(bounds), radius=round(corner * 8), fill=fill, outline=INK, width=6)
        if accent:
            x, y, right, _ = bounds
            stroke(((x + 2.4, y + 1.8), (right - 2.4, y + 1.8)), 0.8, accent)

    def arrow_right():
        stroke(((4.5, 12), (18.5, 12)))
        stroke(((13, 6), (19, 12), (13, 18)), color=TEAL)

    def check(cx=11.5, cy=12, color=LIGHT):
        stroke(((cx - 4.7, cy), (cx - 1.2, cy + 3.3), (cx + 4.8, cy - 3.7)), color=color)

    if name == "close":
        stroke(((6.5, 6.5), (17.5, 17.5)), 2.7)
        stroke(((6.5, 17.5), (17.5, 6.5)), 2.7)
    elif name in ("plus", "minus"):
        stroke(((5, 12), (19, 12)), 2.8)
        if name == "plus":
            stroke(((12, 5), (12, 19)), 2.8)
    elif name.startswith("chevron_"):
        stroke(((8, 5.5), (15.5, 12), (8, 18.5)), 2.7)
        canvas = canvas.rotate({"chevron_down": -90, "chevron_left": 180, "chevron_right": 0}[name])
    elif name.startswith("arrow_") or name == "back":
        arrow_right()
        canvas = canvas.rotate({"arrow_up": 90, "arrow_down": -90, "arrow_left": 180, "arrow_right": 0, "back": 180}[name])
    elif name in ("look", "zoom_in", "zoom_out"):
        stroke(((15, 15), (20, 20)), 3.5, GOLD)
        circle((3.3, 3.3, 16.8, 16.8), TEAL, "#244854")
        if name != "look":
            stroke(((6.8, 10), (13.4, 10)), 1.55)
            if name == "zoom_in":
                stroke(((10, 6.8), (10, 13.4)), 1.55)
    elif name in ("help", "info"):
        circle((3, 3, 21, 21), TEAL, "#214753")
        if name == "help":
            stroke(((9, 8.5), (10.4, 7), (12.8, 7), (14.2, 8.5), (13.9, 10.1), (12, 11.6), (12, 12.8)), 1.5)
        else:
            stroke(((12, 10.2), (12, 15.4)), 1.65)
        y = 16 if name == "help" else 7
        draw.ellipse(xy((11, y - 0.95, 13, y + 1.05)), fill=LIGHT)
    elif name in ("check", "check_off", "confirm"):
        if name != "confirm":
            box((3.5, 3.5, 20.5, 20.5), "#4aaf90" if name == "check" else "#547581", TEAL)
        if name != "check_off":
            check(color=LIGHT if name == "check" else TEAL)
    elif name in ("switch_on", "switch_off"):
        on = name == "switch_on"
        box((1.5, 6, 22.5, 18), "#46a983" if on else "#52707a", TEAL if on else "#829ca1", 6)
        x = 16.4 if on else 7.6
        draw.ellipse(xy((x - 3.6, 8.3, x + 3.6, 15.5)), fill=LIGHT, outline=INK, width=4)
    elif name in ("play", "pause", "stop"):
        if name == "play":
            draw.polygon([xy((7, 4.9)), xy((19, 12)), xy((7, 19.1))], fill=TEAL, outline=INK, width=6)
        elif name == "pause":
            box((5.5, 4.5, 10, 19.5), GOLD, LIGHT, 1)
            box((14, 4.5, 18.5, 19.5), GOLD, LIGHT, 1)
        else:
            box((5.5, 5.5, 18.5, 18.5), "#ff9f91", LIGHT, 2)
    elif name == "menu":
        for y in (6, 12, 18):
            stroke(((5, y), (19, y)), 2.45, TEAL if y == 12 else LIGHT)
    elif name in ("save", "load", "export"):
        if name == "save":
            box((4, 3.5, 20, 20.5), "#5299a8", TEAL)
            box((7.2, 3.5, 16.8, 8.7), LIGHT, corner=1)
            box((7.2, 12, 17.2, 20.5), "#2c5968", corner=1)
            stroke(((10, 15.3), (14.5, 15.3)), 1.05)
        elif name == "load":
            box((3.2, 7, 20.8, 19.5), "#e8ac62", GOLD)
            draw.polygon([xy(p) for p in ((4, 8), (4, 5.8), (11, 5.8), (13, 8))], fill=GOLD)
            stroke(((6, 12), (15.4, 12)), 1.65, LIGHT)
            stroke(((12, 8.7), (15.4, 12), (12, 15.3)), 1.65)
        else:
            box((4.5, 4, 16.4, 20), "#599bad", LIGHT)
            stroke(((11.5, 13), (20.2, 13)), 1.8, TEAL)
            stroke(((17, 9.5), (20.3, 13), (17, 16.5)), 1.8, TEAL)
    elif name == "logout":
        stroke(((11, 4.3), (4.4, 4.3), (4.4, 19.7), (11, 19.7)), 1.9)
        stroke(((9, 12), (20, 12)), 2.1, GOLD)
        stroke(((15.3, 7.8), (20, 12), (15.3, 16.2)), 2.1, GOLD)
    elif name == "rename":
        stroke(((5, 18.5), (17.8, 5.7)), 4.4, GOLD)
        stroke(((15.9, 7.5), (17.8, 5.7)), 4.1, TEAL)
        draw.polygon([xy(p) for p in ((3.5, 20.6), (4.6, 16.1), (8, 19.5))], fill=LIGHT, outline=INK, width=4)
    elif name == "lock":
        stroke(((8, 11), (8, 7.2), (9.5, 5), (14.5, 5), (16, 7.2), (16, 11)), 1.7)
        box((5.8, 10, 18.2, 20), "#ca9b64", GOLD)
        stroke(((12, 14), (12, 16.6)), 1.35, INK)
    elif name == "hourglass":
        stroke(((6, 4.5), (18, 4.5)), 2.2, TEAL)
        stroke(((6, 19.5), (18, 19.5)), 2.2, TEAL)
        stroke(((7.5, 4.5), (7.5, 7.5), (16.5, 16.5), (16.5, 19.5)), 1.35)
        stroke(((16.5, 4.5), (16.5, 7.5), (7.5, 16.5), (7.5, 19.5)), 1.35)
        draw.polygon([xy(p) for p in ((9, 18), (12, 15.4), (15, 18))], fill=GOLD)
    elif name in ("assign", "unassign"):
        box((3.5, 3.7, 15, 20.3), "#5499ab", TEAL)
        draw.ellipse(xy((6.8, 7.1, 11.6, 11.9)), fill=LIGHT)
        draw.rounded_rectangle(xy((5.5, 13, 12.9, 17)), radius=8, fill=LIGHT)
        col = TEAL if name == "assign" else "#ff9f91"
        stroke(((12.5, 15), (21, 15)), 2.1, col)
        if name == "assign":
            stroke(((16.7, 10.8), (16.7, 19.2)), 2.1, col)
    else:
        raise ValueError(name)
    if name.startswith("switch_"):
        switch = canvas.crop((4, 39, 188, 151))
        switch.resize((42, 26), Image.Resampling.LANCZOS).save(DEST / f"{name}.png", optimize=True)
    else:
        save(canvas, name)


CONTROLS = (
    "close plus minus chevron_left chevron_right chevron_down arrow_up arrow_left arrow_right arrow_down back "
    "look zoom_in zoom_out help info check check_off confirm switch_on switch_off play pause stop menu "
    "save load export logout rename lock hourglass assign unassign"
).split()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--main", type=Image.open)
    parser.add_argument("--equipment", type=Image.open)
    parser.add_argument("--people", type=Image.open)
    args = parser.parse_args()
    DEST.mkdir(parents=True, exist_ok=True)
    for sheet, names in ((args.main, MAIN), (args.equipment, EQUIPMENT)):
        if sheet:
            cut(sheet, names)
    if args.people:
        cut_icon(args.people, "people")
    for name in CONTROLS:
        render_control(name)
