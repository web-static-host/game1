"""Install generated lake, bank and water-structure atlases as individual game textures."""

import argparse

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, label

from prepare import ASSETS, EARTH, opaque_bands, seam_x, split_grid


WATER = ("ripples", "deep_ripples", "ice", "foam")
STRUCTURES = ("bridge_deck", "bridge_piling", "bridge_rail", "pier_deck", "pier_piling",
              "pier_shelter", "pier_net")


def save_png(pixels, path):
    Image.fromarray(np.uint8(np.clip(pixels, 0, 255) + 0.5)).save(path, optimize=True)


def save_water(sheet):
    out = ASSETS / "ground" / "water"
    out.mkdir(parents=True, exist_ok=True)
    sheet = sheet.convert("RGB")
    for index, name in enumerate(WATER):
        tile = split_grid(sheet, 2, index, 7).resize((280, 280), Image.Resampling.LANCZOS)
        pixels = np.asarray(tile, dtype=np.float32)
        pixels = seam_x(pixels, 24)
        pixels = seam_x(pixels.transpose(1, 0, 2), 24).transpose(1, 0, 2)
        save_png(pixels, out / f"{name}.png")


def save_verges(sheet):
    out = ASSETS / "ground" / "verge"
    out.mkdir(parents=True, exist_ok=True)
    sheet = sheet.convert("RGBA")
    bands = opaque_bands(sheet)
    if len(bands) != 4:
        # Some sheets have particularly low tufts. Derive their bounds inside each row.
        bands = [(round(y * sheet.height / 4), round((y + 1) * sheet.height / 4)) for y in range(4)]
    for name, (top, bottom) in zip(EARTH, bands):
        band = sheet.crop((3, top, sheet.width - 3, bottom))
        bbox = band.getchannel("A").point(lambda a: 255 if a > 55 else 0).getbbox()
        if bbox is None:
            raise ValueError(f"No grass in seasonal band {name}")
        band = band.crop((bbox[0], max(0, bbox[1] - 3), bbox[2], min(band.height, bbox[3] + 3)))
        pixels = np.asarray(band, dtype=np.float32).copy()
        pixels[:, :, 3] = np.maximum(0, pixels[:, :, 3] - 8) * (255.0 / 247)
        pixels[:, :, :3] *= pixels[:, :, 3:4] / 255.0
        pixels = seam_x(pixels, max(4, pixels.shape[1] // 8))
        pixels[:, :, :3] *= 255.0 / np.maximum(1, pixels[:, :, 3:4])
        # Preserve legibility at the normal map scale. The shear onto hills is done by the renderer.
        result = Image.fromarray(np.uint8(np.clip(pixels, 0, 255) + 0.5))
        result.resize((768, 58), Image.Resampling.LANCZOS).save(out / f"{name}.png", optimize=True)


def save_structures(sheet):
    out = ASSETS / "structures"
    sheet = sheet.convert("RGBA")
    for index, name in enumerate(STRUCTURES):
        cell = split_grid(sheet, 3, index)
        alpha = np.asarray(cell.getchannel("A"))
        parts, count = label(alpha > 92)
        if count == 0:
            raise ValueError(f"No object in sprite slot {name}")
        sizes = np.bincount(parts.ravel())
        sizes[0] = 0
        mask = binary_dilation(sizes[parts] >= max(12, sizes.max() * .045), iterations=2)
        cleaned = np.where(mask, np.maximum(alpha.astype(np.int16) - 8, 0) * (255.0 / 247), 0)
        cell.putalpha(Image.fromarray(np.uint8(cleaned)))
        x0, y0, x1, y1 = cell.getchannel("A").getbbox()
        cell = cell.crop((x0 - 1, y0 - 1, x1 + 1, y1 + 1))
        cell.thumbnail((300, 240), Image.Resampling.LANCZOS)
        cell.save(out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--water", type=Image.open, required=True)
    parser.add_argument("--verges", type=Image.open, required=True)
    parser.add_argument("--structures", type=Image.open, required=True)
    images = parser.parse_args()
    save_water(images.water)
    save_verges(images.verges)
    save_structures(images.structures)
