"""Prepare the generated panoramas as repeated, aspect-preserving background layers."""

from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path

import numpy as np
from PIL import Image

from prepare import ASSETS

# Use the same bottom extension as the original backgrounds.
spec = spec_from_file_location("background_prepare", Path(__file__).resolve().parents[1] / "backgrounds" / "prepare.py")
background = module_from_spec(spec)
spec.loader.exec_module(background)

ROOT = ASSETS / "background" / "painted"
SEASONS = ("spring", "summer", "autumn", "winter")
# Fractional source-image heights of the distant skyline and middle ridge, from left to right.
EARTH = ((.40, .35, .39, .42, .37, .30, .39, .41, .35), (.49, .49, .56, .60, .58, .54, .52, .47, .46))
LAYOUT = {
    "mercury": ((.64, .62, .68, .69, .66, .67, .66, .62, .64), (.77, .77, .76, .77, .75, .76, .76, .75, .77)),
    "venus": ((.61, .52, .51, .56, .63, .67, .62, .58, .63), (.75, .75, .64, .76, .77, .72, .76, .73, .75)),
    "mars": ((.55, .53, .53, .62, .63, .66, .64, .61, .66), (.79, .76, .73, .80, .80, .77, .76, .82, .81)),
    "jupiter": ((.61, .61, .63, .65, .66, .67, .64, .60, .64), (.76, .76, .71, .76, .78, .76, .74, .73, .77)),
    "saturn": ((.54, .49, .49, .54, .50, .47, .50, .52, .53), (.65, .70, .69, .72, .70, .70, .69, .71, .72)),
    "uranus": ((.42, .43, .47, .51, .52, .55, .51, .49, .52), (.58, .59, .54, .65, .68, .65, .66, .66, .65)),
    "neptune": ((.34, .31, .40, .45, .48, .43, .42, .38, .44), (.54, .54, .51, .54, .56, .61, .58, .58, .60)),
}
# World-space width divided by height for the Earth layers in the old renderer.
EARTH_ASPECT = (36 / 18.916, 30 / 5.354, 30 / 11.31)
PAD_PIXELS = 4


def landscape_strip(vista, skyline, depth):
    h, w = vista.shape[:2]
    edge = np.interp(np.arange(w), np.linspace(0, w - 1, len(skyline)), skyline) * h
    start = max(0, int(edge.min()) - 10)
    bottom = min(h, max(int(edge.max()) + 6, int((min(skyline) + depth) * h)))
    y = np.arange(start, bottom)[:, None]
    alpha = np.clip((y - edge[None, :] + 7) / 14, 0, 1)
    alpha = alpha * alpha * (3 - 2 * alpha)
    return np.dstack((vista[start:bottom] * alpha[..., None], alpha)).astype(np.float32)


def atlas(layer, file, aspect=None):
    raw_h, source_w = layer.shape[:2]
    padded_h = raw_h + int(raw_h * background.PAD)
    w = min(source_w - 8, max(64, round(padded_h * aspect))) if aspect else round(source_w * .72)
    if aspect and padded_h > round(w / aspect):
        # Keep square pixels even when the source has a deeper area than the old tile.
        raw_h = max(10, round(w / aspect / (1 + background.PAD)))
        layer = layer[:raw_h].copy()
    offsets = (0, source_w - w) if aspect else ((source_w - w) // 2,) * 2
    tiles = [layer[:, x:x + w].copy() for x in offsets]
    # Both variants share an overlap, without deforming the height of the painted ridges.
    fade = max(3, w // 12)
    center = source_w // 2
    before = layer[:, center - fade + 1:center + 1]
    after = layer[:, center:center + fade]
    weight = np.linspace(0, 1, fade, dtype=np.float32)[None, :, None]
    weight = weight * weight * (3 - 2 * weight)
    for tile in tiles:
        tile[:, :fade] = after * (1 - weight) + tile[:, :fade] * weight
        tile[:, -fade:] = before * weight + tile[:, -fade:] * (1 - weight)
    tiles = background.pad_bottom(tiles)
    tiles = [np.pad(t, ((PAD_PIXELS, PAD_PIXELS), (0, 0), (0, 0)), mode="edge") for t in tiles]
    pixels = np.concatenate(tiles, axis=0)
    alpha = pixels[..., 3:4]
    pixels[..., :3] /= np.maximum(alpha, 1e-4)
    image = Image.fromarray(np.uint8(np.clip(pixels, 0, 1) * 255 + 0.5))
    image.save(file, lossless=True, method=5)


def prepare_theme(name):
    folder = ROOT / name
    image = Image.open(folder / "vista.webp").convert("RGB")
    vista = np.asarray(image, dtype=np.float32) / 255.0
    earth = name in SEASONS
    far, middle = EARTH if earth else LAYOUT[name]
    aspect = EARTH_ASPECT if earth else (None, None, None)
    if not earth:
        sky_bottom = round(image.height * (min(far) - .025))
        image.crop((0, 0, image.width, sky_bottom)).save(folder / "sky.webp", quality=94, method=5)
    atlas(landscape_strip(vista, far, .39 if earth else .35), folder / "mountains.webp", aspect[0])
    atlas(landscape_strip(vista, middle, .19), folder / "forest.webp", aspect[1])
    near = np.asarray(Image.open(folder / "hills.webp").convert("RGBA"), dtype=np.float32) / 255.0
    near = near[:round(near.shape[0] * .8)].copy()
    near[:, :, :3] *= near[:, :, 3:4]
    atlas(near, folder / "near.webp", aspect[2])


if __name__ == "__main__":
    for theme in (*SEASONS, *LAYOUT):
        prepare_theme(theme)
