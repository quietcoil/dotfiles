#!/usr/bin/env python3
"""Orden de "impresión" del contorno para la transición del fondo (mi-shell, shaders/print.frag).

Como una impresora 3D: primero se traza la silueta (los contornos de la imagen, siguiendo
cada línea) y después el relleno crece desde esas mismas líneas hacia fuera, en "anillos"
(como los perímetros de una pieza impresa), en el mismo orden en que se trazaron.
Por celda:  R,G = cuándo se dibuja (16 bits, 0 = primero)   B = 255 si es contorno
  contorno: el orden dentro de la fase de silueta;  resto: el orden dentro de la fase de relleno

uso: print_order.py imagen.jpg salida.png --cell 3            (modo normal: líneas de 3 px)
     print_order.py imagen.jpg salida.png --cell 8x16 --offset 0,4   (ASCII: una celda = un carácter;
                                                    usar la rejilla que imprime ascii_wallpaper.py)
"""
import argparse
from collections import deque
import numpy as np
from PIL import Image, ImageFilter, ImageOps

p = argparse.ArgumentParser()
p.add_argument("src"); p.add_argument("dst")
p.add_argument("--cell", default="3", help="celda en px: N o AxB")
p.add_argument("--offset", default="0,0", help="desplazamiento de la rejilla en px: x,y")
p.add_argument("--size", default="1920x1080")
p.add_argument("--amount", type=float, default=0.14, help="fracción de celdas que son contorno")
a = p.parse_args()

W, H = map(int, a.size.split("x"))
gw, gh = (map(int, a.cell.split("x")) if "x" in a.cell else (int(a.cell), int(a.cell)))
ox, oy = map(int, a.offset.split(","))
cols, rows = -(-(W - ox) // gw), -(-(H - oy) // gh)
img = ImageOps.fit(Image.open(a.src).convert("L"), (W, H), Image.LANCZOS)
area = img.crop((ox, oy, ox + cols * gw, oy + rows * gh))
# contornos calculados con detalle (blur pequeño) y luego reducidos a la rejilla
def trace(mask):
    """Recorre cada línea de contorno (componentes conexas, desde su punto más alto).
    Devuelve el orden de cada celda (-1 = no es contorno)."""
    R, C = mask.shape
    order = np.full((R, C), -1, dtype=np.int64)
    seen = np.zeros_like(mask)
    n = 0
    for y, x in zip(*np.nonzero(mask)):           # en orden de lectura: arriba-izquierda primero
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
        if len(comp) >= 6:                         # fuera motas sueltas
            for cy, cx in comp:
                order[cy, cx] = n; n += 1
    return order

# Contornos con detalle: siempre en una rejilla fina (celdas de ~3-4 px) y, si la celda pedida
# es más grande (ASCII), se reducen: una celda es contorno si contiene contorno fino, y toma
# el orden del primer trozo que pasa por ella.
fw = gw // max(1, round(gw / 4)); fh = gh // max(1, round(gh / 4))
fcols, frows = cols * (gw // fw), rows * (gh // fh)
edges = area.filter(ImageFilter.GaussianBlur(1.5)).filter(ImageFilter.FIND_EDGES)
fe = np.asarray(edges.resize((fcols, frows), Image.BOX), dtype=np.float32)
fe[:2, :] = 0; fe[-2:, :] = 0; fe[:, :2] = 0; fe[:, -2:] = 0
fine = trace(fe > np.percentile(fe, 100 * (1 - a.amount)))
big = np.where(fine >= 0, fine, np.iinfo(np.int64).max).reshape(rows, gh // fh, cols, gw // fw).min(axis=(1, 3))
has = big != np.iinfo(np.int64).max
# reordenar 0..n-1 conservando el orden de trazado
order = np.full((rows, cols), -1, dtype=np.int64)
idx = np.argsort(big[has], kind="stable")
vals = np.empty(idx.size, dtype=np.int64); vals[idx] = np.arange(idx.size)
order[has] = vals
n = int(has.sum())

# relleno: distancia a la línea más cercana (anillos que crecen) + un poco del orden de esa línea
src = np.where(order >= 0, order / max(1, n - 1), -1.0)
# distancia "redonda" (8 vecinos, diagonales √2): anillos circulares, no rombos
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
# ritmo constante: se rellena la misma superficie por segundo (ordenar y repartir)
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
full = Image.new("RGBA", (W, H), (255, 255, 0, 255))     # fuera de la rejilla: relleno al final (t = 1)
full.paste(cells, (ox, oy))
full.crop((0, 0, W, H)).save(a.dst)
print(f"guardado: {a.dst}  ({n} celdas de contorno, rejilla {cols}x{rows})")
