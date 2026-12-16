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


def court():
    """Pintura de la media pista con las líneas del juego (medidas tipo 3x3, reglas propias)."""
    W, H = int(COURT_W * PX_PER_M), int(COURT_L * PX_PER_M)
    n = noise(W, H, 90, 5)
    base = np.array((36, 52, 66), np.float32)  # azul pizarra gastado
    img = (base * (0.82 + 0.3 * n)[..., None]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(img).convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")

    def P(x, y):  # x: metros (izq -7.5 .. 7.5), y: metros desde la línea de fondo
        return (W / 2 + x * PX_PER_M, y * PX_PER_M)

    lw = int(0.06 * PX_PER_M)
    rim = RIM_FROM_BASELINE
    # zona (pintura) naranja
    key_w, key_l = 4.9, 5.8
    d.rectangle((*P(-key_w / 2, 0), *P(key_w / 2, key_l)), fill=(214, 92, 30, 255))
    # círculo central de media pista (logo)
    cx, cy = P(0, COURT_L)
    r = 1.8 * PX_PER_M
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(22, 198, 216, 200))
    # triple: arco de 6.75 m y rectas en las esquinas a 0.9 m de la banda
    R3 = 6.75
    xs = COURT_W / 2 - 0.9
    ycut = rim + math.sqrt(R3 * R3 - xs * xs)
    for sx in (-1, 1):
        d.line((*P(sx * xs, 0), *P(sx * xs, ycut)), fill=WHITE, width=lw)
    ang = math.degrees(math.asin(xs / R3))
    bx = P(0, rim)
    rr = R3 * PX_PER_M
    d.arc((bx[0] - rr, bx[1] - rr, bx[0] + rr, bx[1] + rr), 90 - ang, 90 + ang, fill=WHITE, width=lw)
    # zona
    d.rectangle((*P(-key_w / 2, 0), *P(key_w / 2, key_l)), outline=WHITE, width=lw)
    ft = P(0, key_l)
    rf = 1.8 * PX_PER_M
    d.arc((ft[0] - rf, ft[1] - rf, ft[0] + rf, ft[1] + rf), 0, 180, fill=WHITE, width=lw)
    for i in range(8):  # semicírculo discontinuo
        a0 = 180 + i * 22.5
        d.arc((ft[0] - rf, ft[1] - rf, ft[0] + rf, ft[1] + rf), a0, a0 + 11, fill=WHITE, width=lw)
    # semicírculo de no-carga
    rr = 1.25 * PX_PER_M
    d.arc((bx[0] - rr, bx[1] - rr, bx[0] + rr, bx[1] + rr), 0, 180, fill=WHITE, width=lw)
    # bordes
    d.rectangle((0, 0, W - 1, H - 1), outline=WHITE, width=lw)
    d.line((0, H - lw // 2, W, H - lw // 2), fill=WHITE, width=lw)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=WHITE, width=lw)
    # logo del juego en el círculo central (propio)
    f = font(int(0.55 * PX_PER_M))
    d.text((cx, cy - 0.85 * PX_PER_M), "COURT RIOT", fill=(29, 31, 36, 255), font=f, anchor="mm")
    # desgaste: rascar la pintura con ruido
    wear = noise(W, H, 40, 9, 5)
    arr = np.asarray(im).astype(np.float32)
    k = np.clip((wear - 0.58) * 3.5, 0, 0.75)[..., None]
    arr[..., :3] = arr[..., :3] * (1 - k) + np.array(ASPHALT) * k
    Image.fromarray(arr.clip(0, 255).astype(np.uint8)).convert("RGB").save(os.path.join(OUT, "court.png"))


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
    im.save(os.path.join(OUT, "ball.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    asphalt()
    court()
    chainlink()
    net()
    graffiti()
    windows()
    billboard("ad_soda", "FIZZ BOMB", "SODA DE BARRIO", (255, 106, 26), (242, 237, 228))
    billboard("ad_league", "BLOCK 7", "LIGA DE VERANO · 3x3", (22, 198, 216), (29, 31, 36))
    ball()
    print("texturas ->", OUT)


if __name__ == "__main__":
    main()
