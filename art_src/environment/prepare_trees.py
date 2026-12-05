"""Install generated mature tree and sapling sheets without modifying the source images."""

import argparse

from PIL import Image

from prepare import EARTH, save_nature


EARTH_TREES = [(species + "_" + season) for species in ("birch", "willow", "maple", "poplar") for season in EARTH]
VENUS_TREES = ("venus_spiral", "venus_candelabra", "venus_coral", "venus_jelly")
YOUNG = (
    "oak birch willow maple poplar spruce fir winter venus_spiral venus_candelabra "
    "venus_coral venus_jelly conifer_snow sprout venus_sprout autumn"
).split()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--earth", type=Image.open)
    parser.add_argument("--venus", type=Image.open)
    parser.add_argument("--young", type=Image.open)
    args = parser.parse_args()
    if args.earth:
        save_nature(args.earth, EARTH_TREES)
    if args.venus:
        save_nature(args.venus, VENUS_TREES, 2)
    if args.young:
        save_nature(args.young, ["young_" + name for name in YOUNG])
