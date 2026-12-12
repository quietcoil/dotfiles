#!/usr/bin/env python3
"""Image -> ASCII art wallpaper: characters by brightness, with reinforced outlines.
Color (--palette):
  color (default)  each character takes the original's hue: dull areas stay gray, saturated
                   ones keep their color (more vivid the brighter they are)
  red              the EVA-01 style: whites/grays, and red (#d71921) only where it's red

usage: ascii_wallpaper.py input.jpg output.png [--palette color|red] [--font-size 13] [--size 1920x1080]
Prints the grid it used (cell and offset) for print_order.py.
"""
import argparse, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageFilter

p = argparse.ArgumentParser()
p.add_argument("src"); p.add_argument("dst")
p.add_argument("--font-size", type=int, default=13)
p.add_argument("--size", default="1920x1080")
p.add_argument("--gamma", type=float, default=0.7)
p.add_argument("--palette", choices=["color", "red"], default="color")
a = p.parse_args()

W, H = map(int, a.size.split("x"))
font_path = subprocess.run(["fc-match", "-f", "%{file}", "JetBrainsMono Nerd Font:style=Bold"],
                           capture_output=True, text=True).stdout.strip()
font = ImageFont.truetype(font_path, a.font_size)
cw = round(font.getlength("M")); ch = round(a.font_size * 1.25)
cols, rows = W // cw, H // ch
ox, oy = (W - cols * cw) // 2, (H - rows * ch) // 2

img = ImageOps.fit(Image.open(a.src).convert("RGB"), (W, H), Image.LANCZOS)
area = img.crop((ox, oy, ox + cols * cw, oy + rows * ch))
small = np.asarray(area.resize((cols, rows), Image.BOX), dtype=np.float32) / 255
r, g, b = small[..., 0], small[..., 1], small[..., 2]
lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
if a.palette == "color":
    # luminance barely counts blue (7 %): a deep blue would come out almost black. With color,
    # half luminance and half the strongest channel, so saturated colors don't go dull
    lum = 0.5 * lum + 0.5 * small.max(axis=2)
lo, hi = np.percentile(lum, 2), np.percentile(lum, 98)
lum = np.clip((lum - lo) / max(1e-6, hi - lo), 0, 1) ** a.gamma
gray = area.convert("L").filter(ImageFilter.GaussianBlur(3))
e = np.asarray(gray.filter(ImageFilter.FIND_EDGES).resize((cols, rows), Image.BOX), dtype=np.float32)
e = np.clip(e / max(1e-6, np.percentile(e, 99)), 0, 1)
e[:1, :] = 0; e[-1:, :] = 0; e[:, :1] = 0; e[:, -1:] = 0        # no fake frame at the edge
lum = np.maximum(lum * 0.85, e * 0.8)
redness = np.clip(r - np.maximum(g, b), 0, 1) / np.maximum(r, 1e-6)

ramp = " .·:-=+*#%@"
out = Image.new("RGB", (W, H), (0, 0, 0))
d = ImageDraw.Draw(out)
for y in range(rows):
    for x in range(cols):
        v = lum[y, x]
        c = ramp[min(len(ramp) - 1, int(v * len(ramp)))]
        if c == " ":
            continue
        if a.palette == "red":
            red = redness[y, x] > 0.35 and r[y, x] > 0.25
            base = np.array([215, 25, 33]) * (0.45 + 0.55 * v) if red else np.array([240, 240, 240]) * (0.3 + 0.7 * v)
        else:
            px = small[y, x]
            mx, mn = px.max(), px.min()
            sat = (mx - mn) / mx if mx > 1e-6 else 0
            # pure hue (top channel = 1) mixed with white by saturation: barely saturated → gray
            pure = px / mx if mx > 1e-6 else np.ones(3)
            k = np.clip((sat - 0.08) / 0.30, 0, 1)        # tints from 8 % saturation; full color from 38 %
            col = (1 - k) * np.array([240, 240, 240]) + k * pure * 255
            # color needs some light to read: tinted characters get a higher minimum brightness
            base = col * ((1 - k) * (0.35 + 0.65 * v) + k * (0.6 + 0.4 * v))
        d.text((ox + x * cw, oy + y * ch), c, font=font, fill=tuple(int(k) for k in base))
out.save(a.dst, optimize=True)
print(f"guardado: {a.dst}")
print(f"rejilla: --cell {cw}x{ch} --offset {ox},{oy}")
