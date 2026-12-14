#!/usr/bin/env python3
"""Vesktop (Discord) theme in mi-shell's look: black and gray, your accent, your wallpaper in ASCII.

    vesktop-theme.py [ACCENT [WALLPAPER]] [--force] [--enable]

With no arguments, it reads the accent and wallpaper from mi-shell's settings. mi-shell runs it
when either changes (Settings.qml); without --force it does nothing if neither did. It writes
~/.config/vesktop/themes/mi-shell.theme.css, which Vesktop reloads at once, no restart needed.
--enable also turns the theme on in Vesktop's settings (only while Vesktop is closed: it
rewrites that file itself).

  design      vesktop/mi-shell.css in this repo, the hand-written part (palette, shape, type)
  accent      Discord's blurple ramp redone in the accent: buttons, switches, mentions, badges
  frame       the ASCII wallpaper behind the title bar and the server rail, dimmed like the bar
"""
import base64
import colorsys
import io
import json
import os
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True       # no __pycache__ in the repo
sys.path.insert(0, str(Path(__file__).resolve().parent))
helium = __import__("helium-theme")   # same settings, ASCII image and crop as the Helium theme

from PIL import Image, ImageDraw, ImageFilter

REPO = Path(__file__).resolve().parent.parent
DESIGN = REPO / "vesktop" / "mi-shell.css"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "vesktop"
OUT = CONFIG / "themes" / "mi-shell.theme.css"
STAMP = CONFIG / "themes" / ".mi-shell.stamp"
W, H = 1920, 1080

# Discord's brand-N steps and the blurple-N step each one points to (from Discord's own CSS)
BRAND = {100: 1, 130: 1, 160: 1, 200: 4, 230: 7, 260: 10, 300: 15, 330: 21, 345: 26, 360: 29}


def mix(a, b, t):
    return [round(x + (y - x) * t) for x, y in zip(a, b)]


def step(accent, n):
    """Blurple step n (1 = almost white, 50 = the color itself, 100 = black) in the accent."""
    if n <= 50:
        return mix(accent, [255, 255, 255], (50 - n) / 50 * 0.92)
    return mix(accent, [0, 0, 0], (n - 50) / 50)


def hsl(c):
    """'H S% L%' as Discord writes it, keeping its saturation setting (accessibility)."""
    h, l, s = colorsys.rgb_to_hls(*(x / 255 for x in c))
    return f"{h * 360:.1f} calc(var(--saturation-factor, 1)*{s * 100:.1f}%) {l * 100:.1f}%"


def ramp(accent):
    lines = []
    for n in range(1, 101):
        lines += [f"--blurple-{n}-hsl: {hsl(step(accent, n))};",
                  f"--blurple-{n}: hsl(var(--blurple-{n}-hsl)/1);"]
    for n in range(1, 101):
        lines.append(f"--opacity-blurple-{n}-hsl: {hsl(accent)};")
    for b in range(100, 901, 10):
        n = BRAND.get(b, round(29 + (b - 360) * 21 / 140) if b < 500 else round(50 + (b - 500) * 45 / 400))
        lines += [f"--brand-{b}-hsl: var(--blurple-{n}-hsl);", f"--brand-{b}: var(--blurple-{n});"]
    return lines


def frame(art):
    """The window's frame: the wallpaper, brightest in the title bar, dimmer down the server rail.
    The rest is under the channel list and the chat, so it is left black (a smaller file)."""
    im = helium.cover(art, W, H)
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    for y in range(H):                       # rail: from 0.26 under the bar to 0.10 at the bottom
        d.line((0, y, W * 0.15, y), fill=round(255 * (0.26 - 0.16 * y / H)))
    d.rectangle((0, 0, W, H * 0.08), fill=round(255 * 0.30))      # title bar
    mask = mask.filter(ImageFilter.GaussianBlur(6))
    out = helium.shade(im, mask)
    buf = io.BytesIO()
    out.save(buf, "JPEG", quality=82, optimize=True, progressive=True)
    return "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()


def vesktop_running():
    return subprocess.run(["pgrep", "-x", "vesktop"], stdout=subprocess.DEVNULL).returncode == 0 or \
        subprocess.run(["pgrep", "-f", "vesktop.*app.asar"], stdout=subprocess.DEVNULL).returncode == 0


def enable():
    settings = CONFIG / "settings" / "settings.json"
    try:
        s = json.loads(settings.read_text())
    except (OSError, ValueError):
        s = {}
    themes = s.get("enabledThemes", [])
    if OUT.name in themes:
        return
    if vesktop_running():
        print("Vesktop is open: turn the theme on in Settings → Vencord → Themes (mi-shell)")
        return
    s["enabledThemes"] = themes + [OUT.name]
    settings.parent.mkdir(parents=True, exist_ok=True)
    settings.write_text(json.dumps(s, indent=4) + "\n")


def main():
    s = helium.settings()
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    accent = args[0] if args else s.get("accent", "#d71921")
    wallpaper = args[1] if len(args) > 1 else s.get("wallpaper", "")
    a = helium.rgb(accent)

    if "--enable" in sys.argv:
        enable()

    mtime = lambda p: Path(p).stat().st_mtime if p and Path(p).exists() else 0
    stamp = f"{accent}|{wallpaper}|{mtime(wallpaper)}|{mtime(helium.GLYPHCAST)}|{mtime(__file__)}|{mtime(DESIGN)}\n"
    if "--force" not in sys.argv and OUT.is_file() and STAMP.is_file() and STAMP.read_text() == stamp:
        return

    # text on the accent: black on light accents (amber, green), white on the rest
    lum = 0.2126 * a[0] + 0.7152 * a[1] + 0.0722 * a[2]
    on_accent = "#000000" if lum > 150 else "#ffffff"
    art = helium.ascii_image(wallpaper)
    vars_ = [f"--mi-accent: {accent};", f"--mi-on-accent: {on_accent};"]
    if art is not None:
        vars_.append(f'--mi-frame: url("{frame(art)}") left top / cover no-repeat, #000;')
    vars_ += ramp(a)

    css = (
        "/**\n * @name mi-shell\n * @author quietcoil\n"
        " * @description mi-shell's look: black and gray, your accent, your wallpaper in ASCII.\n"
        " *   Generated by dotfiles/scripts/vesktop-theme.py from vesktop/mi-shell.css; edits here are lost.\n"
        " * @version 1.0.0\n */\n\n"
        ":root:not(#mi) {\n    " + "\n    ".join(vars_) + "\n}\n\n" + DESIGN.read_text())
    OUT.parent.mkdir(parents=True, exist_ok=True)
    tmp = OUT.with_suffix(".tmp")
    tmp.write_text(css)
    tmp.replace(OUT)                          # Vesktop watches the folder: never show it half a file
    STAMP.write_text(stamp)
    print(f"Vesktop theme: {OUT}  (accent {accent})")


if __name__ == "__main__":
    main()
