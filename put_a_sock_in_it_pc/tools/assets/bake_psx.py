#!/usr/bin/env python3
"""Bake the real CC0 materials (assets/materials/<name>/) down to PlayStation texture pages
(assets/psx/<name>.png), the way a 1997 artist would have: the photograph's colour, with its
ambient occlusion and a little of its relief multiplied in (the hardware had no normal or
roughness maps, so detail had to be painted into the colour), cropped to its middle, shrunk to
64 or 128 px, and cut to 15-bit colour (5 bits a channel) with a 4x4 ordered dither.

  python3 tools/assets/bake_psx.py [names...]
Sampled unfiltered in the game (shaders/ps1.gdshader)."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets/materials")
OUT = os.path.join(ROOT, "assets/psx")
# big surfaces get 128 px pages; everything else 64 (the PS1 spent its 1 MB of VRAM carefully)
SIZE = {"wallpaper": 128, "wallpaper_bed": 128, "wallpaper_flesh": 128, "parquet": 128, "tiles": 128, "metlakh": 128,
        "plaster": 128, "concrete": 128, "stairwell": 128, "lino": 128, "rug": 128,
        "cobbles": 128, "render": 128, "plinth": 128}
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0 - 0.5

def to15(a):
    """a: float HxWx3 0..1 -> 15-bit colour with ordered dither, uint8."""
    h, w, _ = a.shape
    d = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w][..., None]
    q = np.floor(np.clip(a + d / 31.0, 0, 1) * 31.0 + 0.5) / 31.0
    return (q * 255).astype(np.uint8)

def bake(name):
    d = os.path.join(SRC, name)
    alb = Image.open(os.path.join(d, "albedo.jpg")).convert("RGB")
    W, H = alb.size
    a = np.asarray(alb, dtype=np.float32) / 255.0
    if os.path.exists(os.path.join(d, "ao.jpg")):
        ao = np.asarray(Image.open(os.path.join(d, "ao.jpg")).convert("L").resize((W, H)), dtype=np.float32) / 255.0
        a *= (0.35 + 0.65 * ao)[..., None]
    if os.path.exists(os.path.join(d, "height.jpg")):
        # relief as light from above-left: a cheap emboss, the way painted textures fake depth
        hgt = Image.open(os.path.join(d, "height.jpg")).convert("L").resize((W, H)).filter(ImageFilter.GaussianBlur(W / 512))
        hh = np.asarray(hgt, dtype=np.float32) / 255.0
        emb = np.roll(hh, (2, 2), (0, 1)) - hh
        a *= np.clip(1.0 + emb[..., None] * 3.0, 0.7, 1.3)
    # a little more contrast and less saturation: CRT-era painted textures, not photographs
    lum = a.mean(axis=2, keepdims=True)
    a = np.clip((a - 0.5) * 1.12 + 0.5, 0, 1)
    a = lum + (a - lum) * 0.85
    n = SIZE.get(name, 64)
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)
    q = to15(np.asarray(img, dtype=np.float32) / 255.0)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(q).save(os.path.join(OUT, name + ".png"))
    return n

names = sys.argv[1:] or sorted(os.listdir(SRC))
for nm in names:
    if os.path.exists(os.path.join(SRC, nm, "albedo.jpg")):
        print(nm, bake(nm))
