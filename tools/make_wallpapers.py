"""Genera los fondos originales de hackenv (geométricos, oscuros, sin formas redondeadas)."""
import sys, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 2560, 1440
OUT = sys.argv[1]
rng = np.random.default_rng(7)

def hexrgb(h): h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)

def vgrad(top, bottom):
    t = np.linspace(0, 1, H)[:, None, None]
    return (1 - t) * hexrgb(top) + t * hexrgb(bottom) * np.ones((H, W, 3))

def vignette(img, strength=0.55):
    y, x = np.ogrid[-1:1:H*1j, -1:1:W*1j]
    d = np.clip(np.sqrt((x * 0.85) ** 2 + y ** 2) / 1.25, 0, 1)
    return img * (1 - strength * d[..., None] ** 2)

def grain(img, amt=3.0):
    return img + rng.normal(0, amt, img.shape)

def save(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(f"{OUT}/{name}.jpg", quality=92, optimize=True)

def overlay(base, layer_rgba):
    a = np.asarray(layer_rgba, float) / 255.0
    return base * (1 - a[..., 3:4]) + a[..., :3] * 255 * a[..., 3:4]

def glow_layer(draw_fn, blur):
    sharp = Image.new("RGBA", (W, H), (0, 0, 0, 0)); draw_fn(ImageDraw.Draw(sharp))
    soft = sharp.filter(ImageFilter.GaussianBlur(blur))
    return soft, sharp

# 1) default — horizonte con grilla en perspectiva (azul Kali)
def horizon():
    img = vgrad("#0a1220", "#05070b")
    hy = int(H * 0.58)
    def draw(d):
        cx = W // 2
        for i in range(-28, 29):                       # líneas que fugan al horizonte
            x_bottom = cx + i * 260
            d.line([(cx + i * 18, hy), (x_bottom, H)], fill=(61, 139, 253, 150), width=2)
        z = 1.0
        while True:                                     # líneas horizontales con perspectiva
            y = hy + (H - hy) * (1 / z - 0) * 0.0 + (H - hy) * (1 - 1 / z) if False else None
            break
        for k in range(1, 26):
            y = hy + (H - hy) * (k / 25) ** 2.2
            d.line([(0, y), (W, y)], fill=(61, 139, 253, int(60 + 120 * k / 25)), width=2)
        d.line([(0, hy), (W, hy)], fill=(34, 211, 238, 230), width=3)
    soft, sharp = glow_layer(draw, 6)
    img = overlay(img, soft); img = overlay(img, sharp)
    # se apaga hacia el horizonte (profundidad)
    t = np.clip((np.arange(H) - hy) / (H - hy), 0, 1)[:, None, None]
    img = np.where(np.arange(H)[:, None, None] >= hy, img * (0.35 + 0.65 * t) + vgrad("#05070b", "#05070b") * 0, img)
    # resplandor del horizonte
    yy = np.arange(H)[:, None, None]
    img += hexrgb("#1e4fae") * np.exp(-((yy - hy) / 90.0) ** 2) * 0.55
    save(grain(vignette(img, 0.6)), "default")

# 2) smoke — humo azul verdoso
def smoke():
    small = rng.random((9, 16))
    acc = np.zeros((H, W))
    for scale, w in ((9, 1.0), (18, 0.5), (36, 0.25), (72, 0.12)):
        n = rng.random((scale, int(scale * 16 / 9)))
        acc += w * np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), float) / 255
    acc = (acc - acc.min()) / (acc.max() - acc.min())
    acc = np.clip((acc - 0.45) * 2.2, 0, 1) ** 1.6
    base = vgrad("#06080c", "#04060a")
    col = (1 - acc[..., None]) * hexrgb("#0b2a4a") + acc[..., None] * hexrgb("#1aa3c8")
    img = base + col * acc[..., None] * 0.55
    img = np.asarray(Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), float)
    save(grain(vignette(img, 0.5)), "smoke")

# 3) dots — matriz de puntos cuadrados que se desvanece en diagonal
def dots():
    img = vgrad("#0b0f15", "#07090d")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    step = 28
    for y in range(step // 2, H, step):
        for x in range(step // 2, W, step):
            f = max(0.0, 1 - (x / W * 0.8 + (H - y) / H * 0.6))
            if f <= 0: continue
            a = int(255 * min(1.0, 1.5 * f ** 1.1))
            c = (61, 139, 253) if rng.random() > 0.035 else (34, 211, 238)
            if rng.random() < 0.012: a = 255; c = (125, 211, 252)
            d.rectangle([x - 2, y - 2, x + 1, y + 1], fill=(*c, a))
    img = overlay(img, lay)
    save(grain(vignette(img, 0.45), 2.5), "dots")

# 4) ember — esquirlas angulares rojas (tema redteam)
def ember():
    img = vgrad("#140809", "#07060a")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    for _ in range(26):
        x = rng.uniform(-200, W * 0.55); y = rng.uniform(H * 0.25, H + 200)
        L = rng.uniform(300, 1300); t = rng.uniform(4, 26)
        dx, dy = L * 0.7071, -L * 0.7071
        poly = [(x, y), (x + dx, y + dy), (x + dx + t, y + dy + t * 0.3), (x + t * 0.4, y + t)]
        col = (239, 68, 68) if rng.random() > 0.3 else (249, 115, 22)
        d.polygon(poly, fill=(*col, int(rng.uniform(40, 170))))
    soft = lay.filter(ImageFilter.GaussianBlur(14))
    img = overlay(img, soft); img = overlay(img, lay)
    save(grain(vignette(img, 0.6)), "ember")

# 5) phosphor — lluvia de código abstracta + scanlines (tema phosphor)
def phosphor():
    img = vgrad("#04100a", "#020503")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    cw = 22
    for col in range(0, W, cw):
        if rng.random() < 0.45: continue
        y = rng.uniform(-H, H); length = rng.uniform(150, 900)
        for k in range(int(length // 26)):
            yy = y + k * 26
            a = int(220 * (k / (length / 26)) ** 2)
            w = rng.choice([6, 10, 14])
            d.rectangle([col + 4, yy, col + 4 + w, yy + 14], fill=(57, 211, 83, a))
    soft = lay.filter(ImageFilter.GaussianBlur(5))
    img = overlay(img, soft); img = overlay(img, lay.filter(ImageFilter.GaussianBlur(0.6)))
    img[::4] *= 0.55; img[1::4] *= 0.8                  # scanlines
    save(grain(vignette(img, 0.65), 4), "phosphor")

# 6) slate — triángulos low-poly neutros (sirve con cualquier tema)
def slate():
    img = Image.new("RGB", (W, H)); d = ImageDraw.Draw(img)
    cols, rows = 18, 11
    pts = [[(x * W / cols + rng.uniform(-50, 50) * (0 < x < cols), y * H / rows + rng.uniform(-50, 50) * (0 < y < rows))
            for x in range(cols + 1)] for y in range(rows + 1)]
    top, bot = hexrgb("#1a1f27"), hexrgb("#0b0d11")
    for y in range(rows):
        for x in range(cols):
            a, b, c, e = pts[y][x], pts[y][x + 1], pts[y + 1][x], pts[y + 1][x + 1]
            for tri in ((a, b, c), (b, e, c)):
                cy = sum(p[1] for p in tri) / 3 / H; cx = sum(p[0] for p in tri) / 3 / W
                t = np.clip(cy * 0.8 + cx * 0.3, 0, 1)
                colr = (1 - t) * top + t * bot + rng.uniform(-6, 6)
                d.polygon(tri, fill=tuple(int(v) for v in np.clip(colr, 0, 255)))
    arr = np.asarray(img, float)
    save(grain(vignette(arr, 0.4), 2), "slate")

for f in (horizon, smoke, dots, ember, phosphor, slate):
    f(); print("ok", f.__name__)
