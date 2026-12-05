"""Slice ImageGen sheets into the terrain, nature and parallax assets Godot imports."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, label


ASSETS = Path(__file__).resolve().parents[2] / "assets"
ROCKS_1 = (
    "topsoil clay sand gravel sandstone shale limestone coal aquifer granite "
    "gneiss basalt kimberlite rock_salt gas_pocket oil"
).split()
ROCKS_2 = (
    "peridotite rubble ice graphite sulfur gypsum iron_ore copper_ore silver_ore "
    "gold_ore uranium_ore diamond amethyst ruby fog magma"
).split()
NATURE = (
    "oak_spring oak_summer oak_autumn oak_winter spruce spruce_snow fir fir_snow "
    "bush_spring bush_summer bush_autumn bush_winter boulder boulder_snow slate venus_tree"
).split()
EARTH = ("spring", "summer", "autumn", "winter")
PLANETS_1 = ("mercury", "venus", "mars", "jupiter")
PLANETS_2 = ("saturn", "uranus", "neptune")


def split_grid(image, side, index, inset=0):
    width, height = image.size
    columns, rows = (side, side) if isinstance(side, int) else side
    x, y = index % columns, index // columns
    return image.crop((
        round(width * x / columns) + inset,
        round(height * y / rows) + inset,
        round(width * (x + 1) / columns) - inset,
        round(height * (y + 1) / rows) - inset,
    ))


def seam_x(pixels, overlap):
    """Wrap the edge by feathering the overlapping part of the original tile."""
    out = pixels[:, :-overlap].copy()
    blend = np.linspace(0, 1, overlap, endpoint=False, dtype=np.float32)
    blend = (blend * blend * (3 - 2 * blend))[None, :, None]
    out[:, :overlap] = pixels[:, -overlap:] * (1 - blend) + out[:, :overlap] * blend
    return out


def save_rocks(sheet, names):
    folder = ASSETS / "ground" / "materials"
    folder.mkdir(parents=True, exist_ok=True)
    for index, name in enumerate(names):
        swatch = split_grid(sheet.convert("RGB"), 4, index, 9)
        rgb = np.asarray(swatch, dtype=np.float32) / 255.0
        rgb = seam_x(rgb, rgb.shape[1] // 9)
        rgb = seam_x(rgb.transpose(1, 0, 2), rgb.shape[0] // 9).transpose(1, 0, 2)
        # Match ChunkView's tint range, retaining small variations in the original minerals.
        gray = rgb @ np.array([0.213, 0.715, 0.072], dtype=np.float32)
        contrast = 0.047 if name == "fog" else 0.115
        value = 0.7 + (gray - gray.mean()) * (contrast / max(gray.std(), 0.01))
        chroma = rgb - gray[:, :, None]
        chroma -= chroma.mean(axis=(0, 1), keepdims=True)
        detail = value[:, :, None] + chroma * (0.0 if name == "fog" else 0.45)
        tile = Image.fromarray(np.uint8(np.clip(detail, 0, 1) * 255 + 0.5))
        tile.resize((256, 256), Image.Resampling.LANCZOS).save(folder / f"{name}.png", optimize=True)


def save_nature(sheet, names=NATURE, side=4):
    folder = ASSETS / "nature"
    folder.mkdir(parents=True, exist_ok=True)
    for index, name in enumerate(names):
        cell = split_grid(sheet.convert("RGBA"), side, index)
        alpha = np.asarray(cell.getchannel("A"))
        components, count = label(alpha > 92)
        if count == 0:
            raise ValueError(f"No figure in sprite slot {name}")
        main = np.bincount(components.ravel())[1:].argmax() + 1
        mask = components == main
        keep = binary_dilation(mask, iterations=2)
        matte = np.where(keep, np.maximum(alpha.astype(np.int16) - 8, 0) * (255 / 247), 0)
        cell.putalpha(Image.fromarray(np.uint8(matte)))
        left, top, right, bottom = cell.getchannel("A").getbbox()
        # Align the base of each variant to its trunk and leave a little bleed for mipmaps.
        base = mask[max(top, bottom - (bottom - top) // 6):bottom, :].sum(axis=0)
        axis = int(np.searchsorted(base.cumsum(), base.sum() / 2))
        radius = max(right - axis, axis - left) + 2
        sprite = cell.crop((axis - radius, top - 2, axis + radius, bottom + 1))
        sprite.thumbnail((288, 288), Image.Resampling.LANCZOS)
        sprite.save(folder / f"{name}.png", optimize=True)


def opaque_bands(sheet):
    occupied = (np.asarray(sheet.getchannel("A")) > 100).mean(axis=1) > 0.008
    boundaries = np.flatnonzero(np.diff(np.r_[False, occupied, False]))
    return [(lo, hi) for lo, hi in zip(boundaries[::2], boundaries[1::2]) if hi - lo > sheet.height // 16]


def save_landscapes(vistas, hills, folders):
    bands = opaque_bands(hills)
    if len(bands) != 4:
        raise ValueError(f"Expected four rows of hills, found {bands}")
    for index, folder in enumerate(folders):
        folder = ASSETS / "background" / "painted" / folder
        folder.mkdir(parents=True, exist_ok=True)
        vista = split_grid(vistas.convert("RGB"), 2, index, 3)
        vista.save(folder / "vista.webp", quality=94, method=6)
        top, bottom = bands[index]
        # Cut on a fully opaque row so the hill remains solid below its skyline.
        strip = np.asarray(hills.convert("RGBA"))[top:bottom]
        full_rows = np.flatnonzero((strip[:, :, 3] > 170).mean(axis=1) > 0.98)
        if full_rows.size:
            strip = strip[:full_rows[-1] + 1]
        strip = strip[:, 4:-4].astype(np.float32)
        strip[:, :, 3] = np.maximum(0, strip[:, :, 3] - 8) * (255 / 247)
        strip[:, :, :3] *= strip[:, :, 3:4] / 255.0
        strip = seam_x(strip, strip.shape[1] // 9)
        strip[:, :, :3] *= 255.0 / np.maximum(1, strip[:, :, 3:4])
        near = Image.fromarray(np.uint8(np.clip(strip, 0, 255) + 0.5))
        # Fill below the ground line with the edge color and open air above the peaks.
        below = max(4, near.height // 4)
        padded = Image.new("RGBA", (near.width, near.height + below + 4))
        padded.paste(near, (0, 4))
        padded.paste(near.crop((0, near.height - 1, near.width, near.height)).resize((near.width, below)),
                     (0, near.height + 4))
        padded.thumbnail((1024, 288), Image.Resampling.LANCZOS)
        padded.save(folder / "hills.webp", lossless=True, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    keys = ("rocks1", "rocks2", "nature", "earth", "earth-near", "planets1", "planets-near1",
            "planets2", "planets-near2")
    for key in keys:
        parser.add_argument("--" + key, type=lambda path: Image.open(path), required=True)
    args = parser.parse_args()
    save_rocks(args.rocks1, ROCKS_1)
    save_rocks(args.rocks2, ROCKS_2)
    save_nature(args.nature)
    save_landscapes(args.earth, args.earth_near, EARTH)
    save_landscapes(args.planets1, args.planets_near1, PLANETS_1)
    save_landscapes(args.planets2, args.planets_near2, PLANETS_2)


if __name__ == "__main__":
    main()
