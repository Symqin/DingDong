"""Membuat textures/tamu/*.png dari dua model CC0 VRoid di tools/model_tamu.
Jalankan dari folder proyek: python tools/tekstur_tamu.py   (butuh Pillow dan numpy)"""
import io, json, struct
import numpy as np
from PIL import Image, ImageFilter

def images(path):
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n]); d = b[28 + n:]
    out = []
    for im in j['images']:
        v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0)
        out.append(Image.open(io.BytesIO(d[o:o + v['byteLength']])).convert('RGBA'))
    return out

A, B = images('tools/model_tamu/badan.vrm'), images('tools/model_tamu/rambut.vrm')
rng = np.random.default_rng(5)
arr = lambda im: np.asarray(im).astype(float) / 255
def save(a, name, size=None):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'RGBA')
    if size: im = im.resize(size, Image.LANCZOS)
    im.save(f'textures/tamu/{name}.png')
def noise(w, h, cells):
    t = np.zeros((h, w)); amp = 1.0
    for c in cells:
        g = Image.fromarray((rng.random((c, c)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)
        t += amp * np.asarray(g) / 255; amp *= 0.5
    return (t - t.min()) / (t.max() - t.min())
def lum(a): return (a[..., :3] * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
def pale(a):                      # kulit pucat kebiruan
    l = lum(a); a[..., :3] = (l * 0.8 + a[..., :3] * 0.2) * [0.97, 0.965, 1.0]; return a
def grime(a, k, cells=(6, 14, 33, 80, 170), col=(0.40, 0.36, 0.30)):
    # Debu dan jamur rumah tua: bercak lebar ditambah bintik halus.
    h, w = a.shape[:2]; n = noise(w, h, cells); fine = noise(w, h, (120, 260))
    m = (ss(0.30, 0.75, n) * 0.75 + ss(0.62, 0.80, fine) * 0.35)[..., None] * k
    a[..., :3] *= 1 - np.clip(m, 0, 1) * (1 - np.array(col)); return a
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# Wajah: pucat, bawah mata gelap, air mata hitam
f = pale(arr(A[11])); h, w = f.shape[:2]
y, x = np.mgrid[0:h, 0:w] / h; mx = np.abs(x - 0.5)
ring = np.exp(-(((mx - 0.155) / 0.085) ** 2 + ((y - 0.565) / 0.062) ** 2) ** 1.5)[..., None]
f[..., :3] = f[..., :3] * (1 - 0.62 * ring) + np.array([0.23, 0.13, 0.22]) * 0.62 * ring
n = noise(w, h, [9, 21])
for side, cx, ln, wd in ((-1, .162, .80, .0055), (1, .150, .72, .0065), (1, .176, .665, .0035), (-1, .140, .68, .003)):
    c = 0.5 + side * (cx + 0.010 * np.sin(y * 31 + cx * 90))
    ww = wd * (1 + 0.7 * (n - 0.5)) * ss(ln + .01, ln - .05, y) + 0.0015
    t = (ss(1.25, 0.8, np.abs(x - c) / ww) * (y > .56) * (y < ln))[..., None]
    f[..., :3] = f[..., :3] * (1 - t) + np.array([0.045, 0.012, 0.03]) * t
f = grime(f, 0.55, (5, 12, 30, 90)); f[..., 3] = 1; save(f, 'wajah')
save(grime(pale(arr(A[15].resize((1024, 1024), Image.LANCZOS))), 0.85), 'kulit')
e = pale(arr(A[4])); e[..., :3] *= 0.93; e[..., 3] = 1; save(e, 'putih_mata', (512, 256))
# Iris merah
i = arr(A[9]); l = lum(i); r = np.clip(l * 1.75 + (i[..., :1] - i[..., 2:3]).clip(0) * 0.25, 0, 1)
i[..., :3] = np.concatenate([r ** 0.9 * 0.86 + 0.04, r ** 2.2 * 0.22, r ** 2 * 0.24], -1); save(i, 'iris')
for k, nm in ((5, 'garis_mata'), (7, 'bulu_mata'), (8, 'alis')):
    a = arr(A[k]); a[..., :3] = [0.035, 0.02, 0.04]; save(a, nm)
m = arr(A[0]); m[..., :3] *= np.where((m[..., :1] > m[..., 1:2] + .15), [0.62, 0.45, 0.5], [0.9, 0.86, 0.8]); m[..., 3] = 1; save(m, 'mulut')

# Gaun: putih gading kusam, kelim kotor, bercak; sabuk merah
g = arr(A[17].resize((1024, 1024), Image.LANCZOS)); h, w = g.shape[:2]; y, x = np.mgrid[0:h, 0:w] / h
l = lum(g); g[..., :3] = (0.55 * l + 0.45 * g[..., :3]) * [1.0, 0.965, 0.92]
n = noise(w, h, [11, 26, 60, 120]); hem = ss(0.70, 0.97, y)
d = ss(0.68, 0.70, n + hem * 0.36 - 0.14)[..., None]; d2 = ss(0.77, 0.785, n + hem * 0.36 - 0.14)[..., None]
g[..., :3] *= 1 - d * (1 - np.array([0.66, 0.60, 0.60])); g[..., :3] *= 1 - d2 * (1 - np.array([0.50, 0.28, 0.32]))
belt = ((y > .17) & (y < .25) & (x > .30) & (x < .70) & ~((x > .42) & (x < .58) & (y > .235)))[..., None]
g[..., :3] = np.where(belt, l * [0.36, 0.06, 0.07], g[..., :3]); save(grime(g, 1.0), 'gaun')
# Pita leher merah, rambut hitam
p = arr(B[18]); l = lum(p); p[..., :3] = (l / max(l.max(), .01)) ** 0.8 * [0.42, 0.06, 0.07]; save(grime(p, 0.6, (4, 9, 20)), 'pita')
for k, nm in ((24, 'rambut'), (21, 'rambut_belakang')):
    a = arr(B[k]); l = lum(a); l = l / l.max(); a[..., :3] = 0.022 + l ** 2.0 * np.array([0.21, 0.18, 0.27]); save(a, nm)
