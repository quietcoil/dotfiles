#!/usr/bin/env python3
"""Helium (Chromium) theme in mi-shell's look: black and gray, your accent, your wallpaper in ASCII.

    helium-theme.py [ACCENT [WALLPAPER]] [--force]

With no arguments, it reads the accent and wallpaper from mi-shell's settings. mi-shell runs it
when either changes (Settings.qml); without --force it does nothing if neither did. It writes helium/eva-nothing-theme/ in this repo: Helium has
that folder loaded as an unpacked theme (chrome://extensions → Load unpacked, once), and applies a
new version the next time it starts.

  tab strip   the top of the ASCII wallpaper, very dim, so tab titles stay readable
  toolbar     the shell's surface grays (#0e0e0e, #1a1a1a), text #f0f0f0
  new tab     the ASCII wallpaper, darker in the middle where the search box and shortcuts are
  accent      new tab links and headings, and a dark tint of it for incognito windows
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

HOME = Path.home()
REPO = Path(__file__).resolve().parent.parent
OUT = REPO / "helium" / "eva-nothing-theme"
STATE = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state"))
CACHE = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache"))
GLYPHCAST = HOME / ".local/bin/glyphcast"
W, H = 1920, 1080


def settings():
    for f in sorted(STATE.glob("quickshell/by-shell/*/settings.json")):
        try:
            return json.loads(f.read_text())
        except (OSError, ValueError):
            pass
    return {}


def rgb(hexcolor):
    h = hexcolor.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def ascii_image(wallpaper):
    """The wallpaper's ASCII version: the lock screen's copy if it is current, else made now."""
    if not wallpaper or not Path(wallpaper).is_file():
        return None
    lock = CACHE / "mi-shell/lock" / (Path(wallpaper).stem + ".png")
    fresh = lock.is_file() and lock.stat().st_size and (
        not GLYPHCAST.exists() or lock.stat().st_mtime >= GLYPHCAST.stat().st_mtime)
    if not fresh and os.access(GLYPHCAST, os.X_OK):
        lock.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([str(GLYPHCAST), "render", wallpaper, str(lock)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    if lock.is_file():
        return Image.open(lock).convert("RGB")
    # no glyphcast: the wallpaper itself, dimmed further below
    return Image.open(wallpaper).convert("RGB")


def cover(im, w, h):
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def shade(im, mask):
    """Multiply im by a grayscale mask (255 = unchanged)."""
    black = Image.new("RGB", im.size)
    return Image.composite(im, black, mask)


def ntp(art):
    """New tab: the wallpaper, a soft dark oval behind the logo, search box and shortcuts."""
    im = cover(art, W, H)
    mask = Image.new("L", (W, H), 225)
    ImageDraw.Draw(mask).ellipse((W * 0.22, H * 0.08, W * 0.78, H * 0.72), fill=95)
    return shade(im, mask.filter(ImageFilter.GaussianBlur(160)))


def frame(art, top, bottom):
    """Tab strip: the top of the wallpaper, between top and bottom brightness (0..1)."""
    band = cover(art, W, H).crop((0, 0, W, 120))
    mask = Image.linear_gradient("L").rotate(180).resize((W, 120))  # 255 at the top, 0 at the bottom
    mask = mask.point(lambda v: round(255 * (bottom + (top - bottom) * v / 255)))
    return shade(band, mask)


def main():
    s = settings()
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    accent = args[0] if args else s.get("accent", "#d71921")
    wallpaper = args[1] if len(args) > 1 else s.get("wallpaper", "")
    a = rgb(accent)
    incog = [round(c * 0.14) for c in a]

    # nothing changed since the last run: leave the theme alone (a new one makes Helium rebuild it)
    mtime = lambda p: Path(p).stat().st_mtime if p and Path(p).exists() else 0
    stamp = f"{accent}|{wallpaper}|{mtime(wallpaper)}|{mtime(GLYPHCAST)}|{mtime(__file__)}\n"
    if "--force" not in sys.argv and (OUT / "manifest.json").is_file() and \
            (OUT / ".stamp").is_file() and (OUT / ".stamp").read_text() == stamp:
        return

    art = ascii_image(wallpaper)
    (OUT / "images").mkdir(parents=True, exist_ok=True)
    images = {}
    if art is not None:
        ntp(art).save(OUT / "images/ntp.png", optimize=True)
        frame(art, 0.36, 0.18).save(OUT / "images/frame.png", optimize=True)
        frame(art, 0.18, 0.09).save(OUT / "images/frame_inactive.png", optimize=True)
        images = {"theme_ntp_background": "images/ntp.png",
                  "theme_frame": "images/frame.png",
                  "theme_frame_inactive": "images/frame_inactive.png"}

    white, dim, dimmer = [240, 240, 240], [140, 140, 140], [96, 96, 96]
    manifest = {
        "manifest_version": 3,
        "name": "mi-shell",
        # a new version each time, so Helium rebuilds its cached copy of the theme
        "version": "1.%d.%d" % divmod(int(time.time()) // 60 % (65535 * 1000), 65535),
        "description": "Generated by dotfiles/scripts/helium-theme.py from mi-shell's accent and wallpaper.",
        "theme": {
            "images": images,
            "colors": {
                "frame": [0, 0, 0],
                "frame_inactive": [0, 0, 0],
                "frame_incognito": incog,
                "frame_incognito_inactive": incog,
                "background_tab": [0, 0, 0],
                "background_tab_inactive": [0, 0, 0],
                "toolbar": [14, 14, 14],
                "toolbar_text": white,
                "toolbar_button_icon": [210, 210, 210],
                "tab_text": white,
                "tab_background_text": dim,
                "tab_background_text_inactive": dimmer,
                "bookmark_text": [200, 200, 200],
                "omnibox_background": [26, 26, 26],
                "omnibox_text": white,
                "ntp_background": [0, 0, 0],
                "ntp_text": white,
                "ntp_link": a,
                "ntp_header": a,
                "button_background": [0, 0, 0, 0],
            },
            "tints": {"buttons": [0, 0, 0.82]},
            "properties": {
                "ntp_background_alignment": "center",
                "ntp_background_repeat": "no-repeat",
            },
        },
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    # Helium keeps a compiled copy here; without it, it builds the theme again from the files
    (OUT / "Cached Theme.pak").unlink(missing_ok=True)
    (OUT / ".stamp").write_text(stamp)
    print(f"Helium theme: {OUT}  (accent {accent}; restart Helium to see it)")


if __name__ == "__main__":
    main()
