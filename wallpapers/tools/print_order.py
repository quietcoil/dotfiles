#!/usr/bin/env python3
"""Outline "printing" order for the wallpaper transition (mi-shell, shaders/print.frag).

Like a 3D printer: first the outline is traced (the image's contours, following each
line), then the fill grows outward from those same lines, in "rings" (like the perimeters
of a printed part), in the same order they were traced.
Per cell:  R,G = when it's drawn (16 bits, 0 = first)   B = 255 if it's outline
  outline: the order within the outline phase;  the rest: the order within the fill phase

usage: print_order.py image.jpg output.png --cell 3            (normal mode: 3 px lines)
       print_order.py image.jpg output.png --cell 8x16 --offset 0,4   (ASCII: one cell = one character;
                                                      use the grid ascii_wallpaper.py prints)
"""
import argparse
from collections import deque
import numpy as np
from PIL import Image, ImageFilter, ImageOps

p = argparse.ArgumentParser()
p.add_argument("src"); p.add_argument("dst")
p.add_argument("--cell", default="3", help="cell size in px: N or WxH")
p.add_argument("--offset", default="0,0", help="grid offset in px: x,y")
p.add_argument("--size", default="1920x1080")
p.add_argument("--amount", type=float, default=0.14, help="fraction of cells that are outline")
a = p.parse_args()

W, H = map(int, a.size.split("x"))
gw, gh = (map(int, a.cell.split("x")) if "x" in a.cell else (int(a.cell), int(a.cell)))
ox, oy = map(int, a.offset.split(","))
cols, rows = -(-(W - ox) // gw), -(-(H - oy) // gh)
img = ImageOps.fit(Image.open(a.src).convert("L"), (W, H), Image.LANCZOS)
area = img.crop((ox, oy, ox + cols * gw, oy + rows * gh))
# outlines computed in detail (small blur), then reduced to the grid
def trace(mask):
    """Walks each outline line (connected components, from its highest point).
    Returns each cell's order (-1 = not outline)."""
    R, C = mask.shape
    order = np.full((R, C), -1, dtype=np.int64)
    seen = np.zeros_like(mask)
    n = 0
    for y, x in zip(*np.nonzero(mask)):           # in reading order: top-left first
        if seen[y, x]:
            continue
        q = deque([(y, x)]); seen[y, x] = True; comp = []
        while q:
            cy, cx = q.popleft(); comp.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = cy + dy, cx + dx
                    if 0 <= yy < R and 0 <= xx < C and mask[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True; q.append((yy, xx))
        if len(comp) >= 6:                         # drop stray specks
            for cy, cx in comp:
                order[cy, cx] = n; n += 1
    return order

# Detailed outlines: always on a fine grid (~3-4 px cells) and, if the requested cell is
# bigger (ASCII), reduced: a cell is outline if it contains fine outline, and takes the
# order of the first piece passing through it.
fw = gw // max(1, round(gw / 4)); fh = gh // max(1, round(gh / 4))
fcols, frows = cols * (gw // fw), rows * (gh // fh)
edges = area.filter(ImageFilter.GaussianBlur(1.5)).filter(ImageFilter.FIND_EDGES)
fe = np.asarray(edges.resize((fcols, frows), Image.BOX), dtype=np.float32)
fe[:2, :] = 0; fe[-2:, :] = 0; fe[:, :2] = 0; fe[:, -2:] = 0
fine = trace(fe > np.percentile(fe, 100 * (1 - a.amount)))
big = np.where(fine >= 0, fine, np.iinfo(np.int64).max).reshape(rows, gh // fh, cols, gw // fw).min(axis=(1, 3))
has = big != np.iinfo(np.int64).max
# renumber 0..n-1 keeping the tracing order
order = np.full((rows, cols), -1, dtype=np.int64)
idx = np.argsort(big[has], kind="stable")
vals = np.empty(idx.size, dtype=np.int64); vals[idx] = np.arange(idx.size)
order[has] = vals
n = int(has.sum())

# fill: distance to the nearest line (growing rings) + a bit of that line's order
src = np.where(order >= 0, order / max(1, n - 1), -1.0)
# "round" distance (8 neighbours, √2 diagonals): circular rings, not diamonds
import heapq
dist = np.full((rows, cols), np.inf)
heap = []
for y, x in zip(*np.nonzero(order >= 0)):
    dist[y, x] = 0.0; heap.append((0.0, y, x))
heapq.heapify(heap)
steps = [(1, 0, 1.0), (-1, 0, 1.0), (0, 1, 1.0), (0, -1, 1.0),
         (1, 1, 1.4142), (1, -1, 1.4142), (-1, 1, 1.4142), (-1, -1, 1.4142)]
while heap:
    d0, cy, cx = heapq.heappop(heap)
    if d0 > dist[cy, cx]:
        continue
    for dy, dx, w in steps:
        yy, xx = cy + dy, cx + dx
        if 0 <= yy < rows and 0 <= xx < cols and d0 + w < dist[yy, xx]:
            dist[yy, xx] = d0 + w
            src[yy, xx] = src[cy, cx]
            heapq.heappush(heap, (d0 + w, yy, xx))
fill = dist / max(1, dist.max()) + 0.35 * src           # 0 … 1.35
# constant pace: the same area is filled every second (sort and spread)
rank = np.empty(fill.size); rank[np.argsort(fill, axis=None, kind="stable")] = np.arange(fill.size)
fill = (rank / max(1, fill.size - 1)).reshape(fill.shape)

t = np.where(order >= 0, src, fill)
t = (np.clip(t, 0, 1) * 65535).astype(np.uint32)
rgba = np.zeros((rows, cols, 4), dtype=np.uint8)
rgba[..., 0] = t >> 8
rgba[..., 1] = t & 255
rgba[..., 2] = np.where(order >= 0, 255, 0)
rgba[..., 3] = 255
cells = Image.fromarray(rgba, "RGBA").resize((cols * gw, rows * gh), Image.NEAREST)
full = Image.new("RGBA", (W, H), (255, 255, 0, 255))     # outside the grid: filled last (t = 1)
full.paste(cells, (ox, oy))
full.crop((0, 0, W, H)).save(a.dst)
print(f"saved: {a.dst}  ({n} outline cells, grid {cols}x{rows})")
