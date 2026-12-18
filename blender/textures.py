"""COURT RIOT · texturas procedurales (PIL + numpy). Todas originales y regenerables.
Uso: bpyenv/bin/python blender/textures.py  -> game/assets/court/tex/*.png"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "game", "assets", "court", "tex")

ASPHALT = (29, 31, 36)
WHITE = (242, 237, 228)
ORANGE = (255, 106, 26)
CYAN = (22, 198, 216)

# Medidas de la media pista (metros). La canasta está en el origen; la línea de fondo a +1.575 en Y de Blender.
COURT_W = 15.0
COURT_L = 14.0
RIM_FROM_BASELINE = 1.575
PX_PER_M = 140  # 2100 x 1960 px


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def noise(w, h, scale, seed, octaves=4):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        s = max(1, int(scale / (2 ** o)))
        g = rng.random((h // s + 2, w // s + 2)).astype(np.float32)
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((w + 2 * s, h + 2 * s), Image.BICUBIC)
        out += np.asarray(im, np.float32)[s:s + h, s:s + w] / 255 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def asphalt():
    w = h = 1024
    n = noise(w, h, 64, 1)
    grain = np.random.default_rng(2).random((h, w)).astype(np.float32)
    base = np.array(ASPHALT, np.float32)
    v = (0.78 + 0.35 * n + 0.18 * (grain - 0.5))[..., None]
    img = np.clip(base * v + (grain[..., None] > 0.985) * 40, 0, 255).astype(np.uint8)
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    rnd = random.Random(3)
    for _ in range(14):  # grietas
        x, y = rnd.random() * w, rnd.random() * h
        a = rnd.random() * 6.28
        pts = [(x, y)]
        for _ in range(rnd.randint(6, 16)):
            a += rnd.uniform(-0.7, 0.7)
            x += math.cos(a) * rnd.uniform(8, 26)
            y += math.sin(a) * rnd.uniform(8, 26)
            pts.append((x, y))
        d.line(pts, fill=(14, 15, 17), width=rnd.choice((1, 2, 2, 3)))
    for _ in range(10):  # manchas
        x, y, r = rnd.random() * w, rnd.random() * h, rnd.uniform(20, 70)
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(24, 25, 29))
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(os.path.join(OUT, "asphalt.png"))


def court(out="court", base_rgb=(36, 52, 66), key_rgb=(214, 92, 30), circle=(22, 198, 216, 200), text="COURT RIOT",
          text_rgb=(29, 31, 36), wear_k=3.5, seed=5, px=PX_PER_M):
    """Pintura de la media pista con las líneas del juego (medidas tipo 3x3, reglas propias).
    Las líneas y medidas son las mismas en todas las canchas; cambian los colores y el texto del centro."""
    W, H = int(COURT_W * px), int(COURT_L * px)
    n = noise(W, H, 90, seed)
    base = np.array(base_rgb, np.float32)  # Block 7: azul pizarra gastado
    img = (base * (0.82 + 0.3 * n)[..., None]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(img).convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")

    def P(x, y):  # x: metros (izq -7.5 .. 7.5), y: metros desde la línea de fondo
        return (W / 2 + x * px, y * px)

    lw = int(0.06 * px)
    rim = RIM_FROM_BASELINE
    # zona (pintura) naranja
    key_w, key_l = 4.9, 5.8
    d.rectangle((*P(-key_w / 2, 0), *P(key_w / 2, key_l)), fill=(*key_rgb, 255))
    # círculo central de media pista (logo)
    cx, cy = P(0, COURT_L)
    r = 1.8 * px
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=circle)
    # triple: arco de 6.75 m y rectas en las esquinas a 0.9 m de la banda
    R3 = 6.75
    xs = COURT_W / 2 - 0.9
    ycut = rim + math.sqrt(R3 * R3 - xs * xs)
    for sx in (-1, 1):
        d.line((*P(sx * xs, 0), *P(sx * xs, ycut)), fill=WHITE, width=lw)
    ang = math.degrees(math.asin(xs / R3))
    bx = P(0, rim)
    rr = R3 * px
    d.arc((bx[0] - rr, bx[1] - rr, bx[0] + rr, bx[1] + rr), 90 - ang, 90 + ang, fill=WHITE, width=lw)
    # zona
    d.rectangle((*P(-key_w / 2, 0), *P(key_w / 2, key_l)), outline=WHITE, width=lw)
    ft = P(0, key_l)
    rf = 1.8 * px
    d.arc((ft[0] - rf, ft[1] - rf, ft[0] + rf, ft[1] + rf), 0, 180, fill=WHITE, width=lw)
    for i in range(8):  # semicírculo discontinuo
        a0 = 180 + i * 22.5
        d.arc((ft[0] - rf, ft[1] - rf, ft[0] + rf, ft[1] + rf), a0, a0 + 11, fill=WHITE, width=lw)
    # semicírculo de no-carga
    rr = 1.25 * px
    d.arc((bx[0] - rr, bx[1] - rr, bx[0] + rr, bx[1] + rr), 0, 180, fill=WHITE, width=lw)
    # bordes
    d.rectangle((0, 0, W - 1, H - 1), outline=WHITE, width=lw)
    d.line((0, H - lw // 2, W, H - lw // 2), fill=WHITE, width=lw)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=WHITE, width=lw)
    # logo del juego en el círculo central (propio)
    f = font(int(0.55 * px))
    d.text((cx, cy - 0.85 * px), text, fill=(*text_rgb, 255), font=f, anchor="mm")
    # desgaste: rascar la pintura con ruido
    wear = noise(W, H, 40, 9, 5)
    arr = np.asarray(im).astype(np.float32)
    k = np.clip((wear - 0.58) * wear_k, 0, 0.75)[..., None]
    arr[..., :3] = arr[..., :3] * (1 - k) + np.array(ASPHALT) * k
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).convert("RGB").save(os.path.join(OUT, out + ".png"))


def chainlink():
    w = h = 256
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = (150, 156, 164, 255)
    s = 32
    for i in range(-8, 16):
        d.line((i * s, 0, i * s + h, h), fill=c, width=3)
        d.line((i * s + h, 0, i * s, h), fill=c, width=3)
    im.save(os.path.join(OUT, "chainlink.png"))


def net():
    w, h = 256, 128
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = (250, 248, 240, 255)
    s = 21
    for i in range(-12, 24):
        d.line((i * s, 0, i * s + h * 0.55, h), fill=c, width=3)
        d.line((i * s + h * 0.55, 0, i * s, h), fill=c, width=3)
    d.line((0, 1, w, 1), fill=c, width=4)
    im.save(os.path.join(OUT, "net.png"))


def brick():
    w, h = 1024, 512
    im = Image.new("RGB", (w, h), (70, 40, 34))
    d = ImageDraw.Draw(im)
    rnd = random.Random(11)
    bh, bw = 22, 64
    for row in range(h // bh + 1):
        off = (row % 2) * bw // 2
        for col in range(-1, w // bw + 1):
            x = col * bw + off
            y = row * bh
            t = rnd.uniform(0.75, 1.15)
            col_ = tuple(int(v * t) for v in (128, 62, 46))
            d.rectangle((x + 2, y + 2, x + bw - 2, y + bh - 2), fill=col_)
    return im


def graffiti():
    """Muro de ladrillo con grafitis originales del juego."""
    im = brick()
    d = ImageDraw.Draw(im, "RGBA")
    w, h = im.size
    rnd = random.Random(21)
    # nube de fondo
    for i in range(18):
        x, y = rnd.uniform(140, 880), rnd.uniform(170, 360)
        r = rnd.uniform(50, 110)
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(22, 198, 216, 230))
    # letras grandes "RIOT" con contorno y sombra
    f = font(250)
    for dx, dy, col in ((14, 14, (20, 20, 24, 255)), (0, 0, (255, 106, 26, 255))):
        d.text((w / 2 + dx, h / 2 + dy + 10), "RIOT", fill=col, font=f, anchor="mm", stroke_width=10,
               stroke_fill=(242, 237, 228, 255) if dx == 0 else (20, 20, 24, 255))
    # goteos
    for i in range(22):
        x = rnd.uniform(220, 800)
        y0 = rnd.uniform(330, 380)
        ln = rnd.uniform(20, 90)
        d.line((x, y0, x, y0 + ln), fill=(255, 106, 26, 220), width=4)
        d.ellipse((x - 4, y0 + ln - 3, x + 4, y0 + ln + 5), fill=(255, 106, 26, 220))
    # estrellas y corona
    for (x, y, r) in ((110, 110, 46), (920, 120, 38), (930, 410, 30)):
        pts = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            rr = r if k % 2 == 0 else r * 0.45
            pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
        d.polygon(pts, fill=(242, 237, 228, 240), outline=(20, 20, 24, 255))
    d.text((w / 2, 66), "BLOCK 7 · EST. 2026", fill=(242, 237, 228, 230), font=font(40), anchor="mm")
    im.save(os.path.join(OUT, "graffiti.png"))


def windows():
    w, h = 512, 512
    im = Image.new("RGB", (w, h), (46, 44, 52))
    d = ImageDraw.Draw(im)
    rnd = random.Random(31)
    cw, ch = 64, 64
    for r in range(h // ch):
        for c in range(w // cw):
            x, y = c * cw + 14, r * ch + 12
            lit = rnd.random() < 0.42
            col = (255, 196, 120) if lit else (34, 40, 52)
            if lit and rnd.random() < 0.25:
                col = (140, 220, 235)
            d.rectangle((x, y, x + 36, y + 42), fill=col)
            d.line((x, y + 21, x + 36, y + 21), fill=(30, 30, 34), width=2)
    im.save(os.path.join(OUT, "windows.png"))


def billboard(name, title, sub, bg, fg):
    w, h = 512, 256
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    for i in range(0, w, 24):
        d.line((i, 0, i - 120, h), fill=tuple(int(c * 0.9) for c in bg), width=10)
    d.text((w / 2, h * 0.42), title, fill=fg, font=font(84), anchor="mm", stroke_width=4, stroke_fill=(20, 20, 24))
    d.text((w / 2, h * 0.78), sub, fill=(20, 20, 24), font=font(30), anchor="mm")
    im.save(os.path.join(OUT, f"{name}.png"))


def ball():
    """Textura del balón (proyección equirectangular): naranja granulado con costuras oscuras."""
    w, h = 512, 256
    n = noise(w, h, 4, 41, 2)
    base = np.array((222, 102, 34), np.float32)
    img = (base * (0.88 + 0.2 * n)[..., None]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    seam = (30, 18, 12)
    d.line((0, h / 2, w, h / 2), fill=seam, width=5)
    for x in (w / 4, 3 * w / 4):
        d.line((x, 0, x, h), fill=seam, width=5)
    pts = [(x, h / 2 + math.sin(x / w * 4 * math.pi) * h * 0.32) for x in range(0, w + 1, 4)]
    d.line(pts, fill=seam, width=5)
    pts = [(x, h / 2 - math.sin(x / w * 4 * math.pi) * h * 0.32) for x in range(0, w + 1, 4)]
    d.line(pts, fill=seam, width=5)
    out = os.path.join(ROOT, "game", "assets", "ball")
    os.makedirs(out, exist_ok=True)
    im.save(os.path.join(out, "ball.png"))


# ------------------------------------------------------------------ v0.15 · canchas nuevas
# PIER 9 (muelle de carga, de noche) y SKYLINE (azotea, de día). Todo original y procedural.

def concrete(out, base=(120, 122, 126), slab=3.0, seed=51, stripe=None, size=512):
    """Hormigón en losas con juntas, manchas y (opcional) franja de seguridad en un borde."""
    w = h = size
    n = noise(w, h, 80, seed)
    grain = np.random.default_rng(seed + 1).random((h, w)).astype(np.float32)
    v = (0.8 + 0.3 * n + 0.12 * (grain - 0.5))[..., None]
    im = Image.fromarray(np.clip(np.array(base, np.float32) * v, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    step = int(w / slab)
    for i in range(0, w + 1, step):
        d.line((i, 0, i, h), fill=(40, 40, 44, 200), width=4)
        d.line((0, i, w, i), fill=(40, 40, 44, 200), width=4)
    rnd = random.Random(seed)
    for _ in range(18):
        x, y, r = rnd.random() * w, rnd.random() * h, rnd.uniform(20, 90)
        d.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=(30, 30, 34, rnd.randint(30, 70)))
    if stripe:
        for i in range(0, w, 64):
            d.polygon([(i, 0), (i + 32, 0), (i + 32 + 40, 48), (i + 40, 48)], fill=stripe)
    im.filter(ImageFilter.GaussianBlur(0.5)).save(os.path.join(OUT, out + ".png"))


def container(out, rgb, label, seed):
    """Lateral de contenedor: chapa ondulada vertical, óxido, rótulo de naviera inventada."""
    w, h = 512, 256
    x = np.arange(w, dtype=np.float32)
    rib = (0.84 + 0.16 * np.sign(np.sin(x / w * 2 * math.pi * 24)))[None, :]
    n = noise(w, h, 30, seed)
    img = np.array(rgb, np.float32) * (rib * (0.85 + 0.25 * n))[..., None]
    rust = np.clip((noise(w, h, 16, seed + 3) - 0.62) * 4, 0, 0.8)[..., None]
    img = img * (1 - rust) + np.array((110, 58, 30), np.float32) * rust
    im = Image.fromarray(img.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, w - 1, h - 1), outline=(30, 30, 32, 255), width=8)
    d.text((w * 0.5, h * 0.45), label, fill=(242, 237, 228, 220), font=font(56), anchor="mm")
    d.text((w * 0.5, h * 0.72), "RCXU %06d" % (seed * 7919 % 999999), fill=(242, 237, 228, 170), font=font(22), anchor="mm")
    im.save(os.path.join(OUT, out + ".png"))


def water():
    """Agua nocturna: azul casi negro con reflejos alargados de luces (se dibuja como emisiva suave)."""
    w = h = 512
    n = noise(w, h, 24, 61, 3)
    img = np.array((8, 16, 30), np.float32) * (0.7 + 0.6 * n)[..., None]
    im = Image.fromarray(img.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(62)
    for _ in range(140):
        x, y = rnd.random() * w, rnd.random() * h
        c = rnd.choice(((255, 190, 110), (120, 220, 240), (255, 90, 170)))
        ln = rnd.uniform(6, 26)
        d.line((x - ln, y, x + ln, y), fill=(*c, rnd.randint(40, 120)), width=2)
    im.save(os.path.join(OUT, "water.png"))


def neon(out, title, sub, c1, c2):
    """Rótulo de neón sobre panel oscuro (emisivo)."""
    w, h = 512, 256
    im = Image.new("RGB", (w, h), (14, 12, 20))
    glow = Image.new("RGB", (w, h), (0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.text((w / 2, h * 0.42), title, fill=c1, font=font(110), anchor="mm")
    d.text((w / 2, h * 0.8), sub, fill=c2, font=font(34), anchor="mm")
    d.rectangle((10, 10, w - 10, h - 10), outline=c2, width=5)
    im = Image.fromarray(np.maximum(np.asarray(im), np.asarray(glow.filter(ImageFilter.GaussianBlur(7))) * 0.9).astype(np.uint8))
    im = Image.fromarray(np.maximum(np.asarray(im), np.asarray(glow)).astype(np.uint8))
    im.save(os.path.join(OUT, out + ".png"))


def gravel():
    """Cubierta de azotea: grava gris clara."""
    w = h = 512
    rng = np.random.default_rng(71)
    g = rng.random((h, w)).astype(np.float32)
    n = noise(w, h, 50, 72)
    img = np.array((150, 150, 148), np.float32) * (0.72 + 0.22 * n + 0.22 * (g - 0.5))[..., None]
    Image.fromarray(img.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)).save(os.path.join(OUT, "gravel.png"))


def glass(out, tint, seed):
    """Fachada de cristal de rascacielos de día: muro cortina con cielo reflejado y montantes."""
    w, h = 512, 512
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    sky = np.array((150, 196, 236), np.float32) * (1 - y[..., None] * 0.35)
    img = sky * 0.55 + np.array(tint, np.float32) * 0.45
    n = noise(w, h, 60, seed)
    img = img * (0.85 + 0.25 * n)[..., None]
    im = Image.fromarray(np.broadcast_to(img, (h, w, 3)).clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(seed)
    for c in range(0, w, 32):
        d.line((c, 0, c, h), fill=(40, 48, 60, 255), width=3)
    for r in range(0, h, 42):
        d.line((0, r, w, r), fill=(40, 48, 60, 255), width=5)
        for c in range(0, w, 32):
            if rnd.random() < 0.18:
                d.rectangle((c + 2, r + 3, c + 30, r + 40), fill=(255, 255, 255, 40))
    im.save(os.path.join(OUT, out + ".png"))


def mural():
    """Mural de la caseta de la azotea: ciudad estilizada y SKYLINE (original)."""
    w, h = 1024, 512
    im = Image.new("RGB", (w, h), (236, 232, 222))
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(h):
        t = i / h
        d.line((0, i, w, i), fill=(int(120 + 120 * t), int(80 + 60 * t), int(200 - 60 * t)))
    rnd = random.Random(81)
    x = 0
    while x < w:
        bw = rnd.randint(40, 110)
        bh = rnd.randint(120, 330)
        d.rectangle((x, h - bh, x + bw, h), fill=(40, 30, 70, 255))
        for yy in range(h - bh + 12, h - 10, 22):
            for xx in range(x + 8, x + bw - 10, 18):
                if rnd.random() < 0.5:
                    d.rectangle((xx, yy, xx + 8, yy + 10), fill=(255, 196, 90, 230))
        x += bw + rnd.randint(4, 16)
    d.ellipse((w * 0.72, 40, w * 0.72 + 120, 160), fill=(255, 220, 140, 255))
    f = font(190)
    for dx, col in ((12, (20, 20, 24, 255)), (0, (22, 198, 216, 255))):
        d.text((w / 2 + dx, h * 0.42 + dx), "SKYLINE", fill=col, font=f, anchor="mm", stroke_width=8,
               stroke_fill=(242, 237, 228, 255) if dx == 0 else (20, 20, 24, 255))
    im.save(os.path.join(OUT, "mural_skyline.png"))


def grass():
    """(v0.24) Césped de parque: verde con matas más claras y algo de tierra."""
    w = h = 512
    rng = np.random.default_rng(91)
    g = rng.random((h, w)).astype(np.float32)
    n = noise(w, h, 70, 92)
    n2 = noise(w, h, 18, 93, 3)
    img = np.array((62, 118, 52), np.float32) * (0.75 + 0.3 * n + 0.18 * (g - 0.5) + 0.12 * (n2 - 0.5))[..., None]
    dirt = np.clip((noise(w, h, 40, 94) - 0.68) * 3.0, 0, 0.6)[..., None]
    img = img * (1 - dirt) + np.array((112, 92, 64), np.float32) * dirt
    Image.fromarray(img.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)).save(os.path.join(OUT, "grass.png"))


def sand():
    """(v0.24) Arena de playa al atardecer: granos claros, dunas suaves y huellas."""
    w = h = 512
    rng = np.random.default_rng(95)
    g = rng.random((h, w)).astype(np.float32)
    n = noise(w, h, 90, 96)
    img = np.array((222, 190, 140), np.float32) * (0.82 + 0.2 * n + 0.14 * (g - 0.5))[..., None]
    im = Image.fromarray(img.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(97)
    for _ in range(40):
        x, y = rnd.random() * w, rnd.random() * h
        d.ellipse((x - 5, y - 9, x + 5, y + 9), fill=(150, 120, 86, 50))
    im.filter(ImageFilter.GaussianBlur(0.7)).save(os.path.join(OUT, "sand.png"))


def sea():
    """(v0.24) Mar al atardecer: degradado del naranja del reflejo al azul, con crestas."""
    w = h = 512
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    n = noise(w, h, 30, 98, 3)[..., None]
    a = np.array((40, 92, 140), np.float32)
    b = np.array((236, 140, 90), np.float32)
    img = a * (1 - y * 0.4) + b * (y * 0.4)
    img = img * (0.8 + 0.35 * n)
    im = Image.fromarray(np.broadcast_to(img, (h, w, 3)).clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(99)
    for _ in range(160):
        x, yy = rnd.random() * w, rnd.random() * h
        ln = rnd.uniform(6, 30)
        d.line((x - ln, yy, x + ln, yy), fill=(255, 236, 200, rnd.randint(40, 120)), width=2)
    im.save(os.path.join(OUT, "sea.png"))


def pillar_art(out, words, c1, c2, seed):
    """(v0.24) Grafiti para los pilares del puente: letras gordas inventadas sobre hormigón."""
    w, h = 256, 512
    n = noise(w, h, 40, seed)
    img = np.array((96, 96, 100), np.float32) * (0.78 + 0.3 * n)[..., None]
    im = Image.fromarray(img.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(seed)
    for _ in range(6):
        x, y, r = rnd.random() * w, rnd.random() * h, rnd.uniform(30, 80)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(*rnd.choice((c1, c2)), 90))
    for i, wd in enumerate(words):
        d.text((w / 2, h * (0.3 + 0.35 * i)), wd, fill=(*(c1 if i % 2 == 0 else c2), 255), font=font(72), anchor="mm",
               stroke_width=5, stroke_fill=(20, 20, 24, 255))
    im.save(os.path.join(OUT, out + ".png"))


THEMES = ("block7", "pier9", "skyline", "underpass", "park", "beach")


def make_theme(theme):
    if theme == "block7":
        asphalt()
        court()
        chainlink()
        net()
        graffiti()
        windows()
        billboard("ad_soda", "FIZZ BOMB", "SODA DE BARRIO", (255, 106, 26), (242, 237, 228))
        billboard("ad_league", "BLOCK 7", "LIGA DE VERANO · 3x3", (22, 198, 216), (29, 31, 36))
        ball()
    elif theme == "pier9":
        court("court_pier9", (22, 64, 62), (236, 178, 38), (232, 62, 142, 210), "PIER 9", wear_k=2.6, seed=55, px=100)
        concrete("dock", (66, 68, 74), 4.0, 51, stripe=(240, 190, 30, 230))
        for i, (rgb, label) in enumerate((((178, 52, 40), "RIOT LINES"), ((30, 96, 150), "OCEANIA"), ((38, 120, 74), "KELP & CO"),
                                          ((206, 140, 34), "HARBOR 9"), ((92, 92, 98), "NORD"))):
            container("cont_%d" % i, rgb, label, 90 + i)
        water()
        neon("neon_pier9", "PIER 9", "NIGHT RUN · 3x3", (255, 80, 170), (90, 230, 255))
        neon("neon_noodle", "NOODLE", "ABIERTO 24 H", (255, 200, 80), (255, 80, 120))
    elif theme == "skyline":
        court("court_skyline", (60, 44, 96), (22, 198, 216), (255, 106, 26, 210), "SKYLINE", wear_k=2.0, seed=57, px=100)
        gravel()
        concrete("roofdeck", (138, 134, 128), 2.5, 75)
        for i, tint in enumerate(((60, 90, 130), (90, 110, 120), (40, 70, 90), (110, 120, 140))):
            glass("glass_%d" % i, tint, 100 + i)
        mural()
        billboard("ad_cup", "RIOT CUP", "TORNEO DE AZOTEAS", (255, 106, 26), (242, 237, 228))
        billboard("ad_air", "AIR LAB", "ZAPAS DE BARRIO", (232, 62, 142), (242, 237, 228))
    elif theme == "underpass":
        court("court_underpass", (44, 46, 52), (226, 60, 48), (255, 190, 40, 210), "UNDERPASS", wear_k=3.2, seed=61, px=100)
        concrete("underground", (70, 70, 74), 3.0, 63)
        concrete("bridge", (110, 108, 104), 2.0, 64, size=256)
        pillar_art("pillar_0", ("RIOT", "3x3"), (255, 106, 26), (22, 198, 216), 65)
        pillar_art("pillar_1", ("NO", "FEAR"), (232, 62, 142), (255, 210, 60), 66)
        pillar_art("pillar_2", ("BLK", "RUN"), (120, 220, 90), (255, 106, 26), 67)
        neon("neon_underpass", "UNDERPASS", "NOCHE DE PUENTE · 3x3", (255, 170, 40), (255, 70, 60))
    elif theme == "park":
        court("court_park", (40, 96, 70), (230, 120, 40), (242, 237, 228, 200), "GREEN PARK", text_rgb=(30, 60, 40), wear_k=2.2, seed=68, px=100)
        grass()
        concrete("path", (176, 168, 152), 1.5, 69, size=256)
        billboard("ad_park", "GREEN PARK", "3x3 LOS DOMINGOS", (60, 150, 80), (242, 237, 228))
        billboard("ad_juice", "PULPA", "ZUMOS DEL PARQUE", (255, 186, 40), (29, 31, 36))
    elif theme == "beach":
        court("court_beach", (28, 110, 140), (255, 160, 60), (242, 237, 228, 210), "SUNSET BEACH", text_rgb=(28, 60, 90), wear_k=2.4, seed=70, px=100)
        sand()
        sea()
        concrete("boardwalk", (150, 110, 74), 6.0, 71, size=256)
        billboard("ad_beach", "SUNSET", "BEACH 3x3 · AL CAER EL SOL", (255, 120, 70), (242, 237, 228))
        billboard("ad_surf", "OLA ALTA", "ESCUELA DE SURF", (30, 150, 180), (242, 237, 228))


def main():
    """Sin argumentos genera todas las canchas; con nombres (block7 pier9 skyline) solo esas."""
    import sys
    os.makedirs(OUT, exist_ok=True)
    for t in (sys.argv[1:] or THEMES):
        make_theme(t)
    print("texturas ->", OUT)


if __name__ == "__main__":
    main()
