"""Membuat textures/ui/*.png (kertas tua, tetesan darah, sapuan darah, lingkaran coretan).
Jalankan dari folder proyek: python tools/tekstur_ui.py   (butuh Pillow dan numpy)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
rng = np.random.default_rng(13)
def noise(w, h, cells):
    t = np.zeros((h, w)); amp = 1.0
    for c in cells:
        g = Image.fromarray((rng.random((max(2, c * h // w + 1), c)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)
        t += amp * np.asarray(g) / 255; amp *= 0.55
    return (t - t.min()) / (t.max() - t.min())
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def save(rgb, a, name):
    Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255).astype('uint8'), 'RGBA').save(f'textures/ui/{name}.png')

# Kertas tua: tepi sobek, lipatan, noda, percikan darah
w, h = 1400, 960; y, x = np.mgrid[0:h, 0:w].astype(float)
n = noise(w, h, [5, 12, 30, 80]); fine = noise(w, h, [160, 400])
edge = np.minimum.reduce([x, w - 1 - x, y, h - 1 - y]) - 14 - 16 * noise(w, h, [22, 60, 160])
c = np.array([0.66, 0.57, 0.42]) * (0.74 + 0.30 * n + 0.10 * (fine - 0.5))[..., None]
c *= (0.42 + 0.58 * ss(0, 130, edge + 50 * (n - 0.5)))[..., None]
for pos, ax, L in ((w / 2, x, w), (h / 2, y, h)):
    d = ax - pos - 3 * np.sin((x + y) / 70); c *= (1 - 0.22 * np.exp(-(d / 3.0) ** 2) + 0.07 * np.exp(-((d - 6) / 4) ** 2))[..., None]
rx = np.hypot((x - 1180) / 1.0, (y - 170)) + 10 * n   # bekas cangkir
c *= (1 - 0.20 * np.exp(-((rx - 92) / 7) ** 2))[..., None]
blood = np.zeros((h, w))
for cx, cy, r in ((1330, 900, 120), (1240, 930, 60), (60, 905, 70), (1375, 760, 40)):
    blood = np.maximum(blood, ss(r + 8, r - 8, np.hypot(x - cx, y - cy) + 70 * (noise(w, h, [14, 40]) - 0.4)))
for _ in range(70):
    a = rng.uniform(np.pi * 0.95, np.pi * 1.6); d = rng.uniform(120, 420); r = rng.uniform(1.5, 9) * (1 - d / 600)
    blood = np.maximum(blood, ss(r + 1.5, r - 1, np.hypot(x - 1330 - np.cos(a) * d, y - 900 - np.sin(a) * d)))
bc = np.array([0.24, 0.025, 0.02]) * (0.75 + 0.5 * n)[..., None]
c = c * (1 - 0.88 * blood[..., None]) + bc * 0.88 * blood[..., None]
save(c, ss(0, 3, edge), 'kertas')

# Tetesan darah dari tepi atas layar
w, h = 1920, 300; y, x = np.mgrid[0:h, 0:w].astype(float); a = np.zeros((h, w))
base = 16 + 20 * noise(w, h, [9, 30])[0]; a = ss(1.5, -1.5, y - base[None, :])
px = 0
while px < w:
    px += rng.uniform(14, 95); L = 30 + rng.random() ** 2.6 * 235; r = rng.uniform(3, 8.5)
    t = np.clip(y / L, 0, 1); ww = r * (0.62 + 1.5 * np.exp(-y / 14) + 0.45 * ss(0.8, 1.0, t))
    cx = px + 1.5 * np.sin(y / 37 + px)
    a = np.maximum(a, ss(1.2, -1.2, np.abs(x - cx) - ww) * (y < L)); a = np.maximum(a, ss(1.2, -1.2, np.hypot(x - cx, y - L) - r * 1.07))
n = noise(w, h, [30, 90]); shade = np.array([0.17, 0.008, 0.012]) * (0.6 + 0.7 * n)[..., None]
save(shade, a * 0.96, 'tetes')

# Sapuan darah di belakang tombol yang dipilih
w, h = 640, 96; y, x = np.mgrid[0:h, 0:w].astype(float)
st = np.repeat(noise(8, h, [4, 8])[:, :1], w, 1) if False else np.asarray(Image.fromarray((rng.random((26, 3)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255
u = x / w; end = 0.55 + 0.45 * st
a = ss(end, end - 0.30, u) * ss(0.0, 0.03, u - 0.02 * st) * ss(0.10, 0.24, y / h + 0.05 * np.sin(u * 5)) * ss(0.95, 0.80, y / h + 0.04 * np.sin(u * 4 + 1))
a *= 0.55 + 0.45 * ss(0.25, 0.6, st + 0.25 * noise(w, h, [40, 120]))
save(np.ones((h, w, 3)) * [0.36, 0.015, 0.02] * (0.7 + 0.5 * noise(w, h, [20, 80]))[..., None], a * 0.9, 'sapuan')

# Lingkaran coretan untuk tombol ?
s = 512; im = Image.new('L', (s, s)); d = ImageDraw.Draw(im)
for k in range(3):
    pts = []
    for i in range(140):
        t = i / 139 * 2 * np.pi * 1.06 + k * 1.9; r = 196 + 13 * np.sin(t * 2 + k * 2) + 7 * np.sin(t * 3 + k) + k * 5 - i * 0.07
        pts.append((s / 2 + r * np.cos(t), s / 2 + r * 0.96 * np.sin(t)))
    for i in range(139): d.line([pts[i], pts[i + 1]], fill=255, width=int(9 + 5 * np.sin(i / 21 + k)), joint='curve')
im = im.filter(ImageFilter.GaussianBlur(1.6)).resize((128, 128), Image.LANCZOS)
save(np.ones((128, 128, 3)), np.asarray(im) / 255, 'lingkaran')

# Gelap di sisi kiri menu supaya tulisan terbaca
w, h = 512, 256; y, x = np.mgrid[0:h, 0:w].astype(float)
save(np.zeros((h, w, 3)), 0.86 * ss(1.0, 0.15, x / w) , 'gelap_kiri')

# Tombol sentuh: lingkaran gelap tembus pandang dengan coretan di tepinya
s = 256; y, x = np.mgrid[0:s, 0:s].astype(float); r = np.hypot(x - s / 2 + .5, y - s / 2 + .5)
ring = np.asarray(im.resize((s, s), Image.LANCZOS)) / 255; fill = 0.42 * ss(98, 92, r)
a = np.maximum(fill, ring); save(np.ones((s, s, 3)) * (ring / np.maximum(a, 1e-3))[..., None], a, 'tombol_sentuh')
