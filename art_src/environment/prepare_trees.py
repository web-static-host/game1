"""Install generated mature tree and sapling sheets without modifying the source images."""

import argparse

from PIL import Image

from prepare import ASSETS, EARTH, save_nature


EARTH_TREES = [(species + "_" + season) for species in ("birch", "willow", "maple", "poplar") for season in EARTH]
VENUS_TREES = ("venus_spiral", "venus_candelabra", "venus_coral", "venus_jelly")
EARTH_CANOPIES = [f"{species}_{season}" for species in ("oak", "willow", "maple") for season in EARTH]
EARTH_CANOPIES += ["spruce", "spruce_snow", "fir", "fir_snow"]
BIRCH_POPLAR = [f"{species}_{season}" for species in ("birch", "poplar") for season in EARTH]
EARTH_SAPLINGS = ("oak", "willow", "maple", "spruce", "fir", "conifer_snow", "winter", "autumn", "sprout")
YOUNG = (
    "oak birch willow maple poplar spruce fir winter venus_spiral venus_candelabra "
    "venus_coral venus_jelly conifer_snow sprout venus_sprout autumn"
).split()


def align_seasons(names):
    """Keep the rendered trunk scale and base steady when the season changes."""
    paths = [ASSETS / "nature" / f"{name}.png" for name in names]
    sprites = [Image.open(path).convert("RGBA") for path in paths]
    size = (max(sprite.width for sprite in sprites), max(sprite.height for sprite in sprites))
    for path, sprite in zip(paths, sprites):
        canvas = Image.new("RGBA", size)
        canvas.paste(sprite, ((canvas.width - sprite.width) // 2, canvas.height - sprite.height))
        canvas.save(path, optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--earth", type=Image.open)
    parser.add_argument("--venus", type=Image.open)
    parser.add_argument("--young", type=Image.open)
    parser.add_argument("--earth-canopies", type=Image.open)
    parser.add_argument("--birch-poplar", type=Image.open)
    parser.add_argument("--venus-canopies", type=Image.open)
    parser.add_argument("--earth-saplings", type=Image.open)
    args = parser.parse_args()
    if args.earth:
        save_nature(args.earth, EARTH_TREES)
    if args.venus:
        save_nature(args.venus, VENUS_TREES, 2)
    if args.young:
        save_nature(args.young, ["young_" + name for name in YOUNG])
    if args.earth_canopies:
        save_nature(args.earth_canopies, EARTH_CANOPIES)
        for i in range(0, 12, 4):
            align_seasons(EARTH_CANOPIES[i:i + 4])
        align_seasons(("spruce", "spruce_snow"))
        align_seasons(("fir", "fir_snow"))
    if args.birch_poplar:
        save_nature(args.birch_poplar, BIRCH_POPLAR, (4, 2))
        align_seasons(BIRCH_POPLAR[:4])
        align_seasons(BIRCH_POPLAR[4:])
    if args.venus_canopies:
        save_nature(args.venus_canopies, [*VENUS_TREES, *("young_" + name for name in VENUS_TREES)], (4, 2))
    if args.earth_saplings:
        save_nature(args.earth_saplings, ["young_" + name for name in EARTH_SAPLINGS], 3)
