"""COURT RIOT · efectos de sonido sintetizados (originales, sin muestras externas).
Uso: python3 tools/gen_sfx.py -> game/assets/sfx/*.wav (mono 22 kHz 16 bits)"""
import math
import os
import struct
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "sfx")
rng = np.random.default_rng(1234)


def save(name, x, gain=0.9):
    x = np.asarray(x, np.float64)
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def t(dur):
    return np.arange(int(SR * dur)) / SR


def env(tt, a, d):
    return np.minimum(1, tt / max(a, 1e-4)) * np.exp(-tt / d)


def lowpass(x, k):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += (v - acc) * k
        y[i] = acc
    return y


def bounce(name, f0, dur=0.22):
    tt = t(dur)
    f = f0 * (1 + 0.6 * np.exp(-tt / 0.01))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(tt, 0.001, 0.05)
    slap = lowpass(rng.standard_normal(len(tt)), 0.25) * env(tt, 0.0005, 0.012)
    save(name, body * 0.9 + slap * 0.6)


def swish():
    tt = t(0.45)
    n = rng.standard_normal(len(tt))
    hp = n - lowpass(n, 0.08)
    e = np.sin(np.pi * np.clip(tt / 0.42, 0, 1)) ** 1.5
    save("swish", hp * e * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * tt)), 0.7)


def rim():
    tt = t(0.6)
    x = np.zeros_like(tt)
    for f, a, d in ((612, 1, 0.18), (1458, 0.6, 0.09), (2287, 0.4, 0.06), (3020, 0.25, 0.04)):
        x += a * np.sin(2 * np.pi * f * tt) * np.exp(-tt / d)
    x += lowpass(rng.standard_normal(len(tt)), 0.5) * env(tt, 0.0003, 0.01) * 0.8
    save("rim", x, 0.8)


def board():
    tt = t(0.35)
    x = np.sin(2 * np.pi * 140 * tt) * env(tt, 0.001, 0.07) + 0.5 * np.sin(2 * np.pi * 330 * tt) * env(tt, 0.001, 0.04)
    x += lowpass(rng.standard_normal(len(tt)), 0.3) * env(tt, 0.0005, 0.02)
    save("board", x, 0.85)


def squeak(name, f0, f1, dur):
    tt = t(dur)
    f = f0 + (f1 - f0) * (tt / dur) + 60 * np.sin(2 * np.pi * 37 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * np.sin(np.pi * tt / dur) ** 0.7
    save(name, x, 0.35)


def crowd_loop():
    dur = 4.0
    tt = t(dur)
    x = np.zeros_like(tt)
    for i in range(40):  # murmullo: muchas "voces" de ruido filtrado modulado
        n = lowpass(rng.standard_normal(len(tt)), rng.uniform(0.04, 0.12))
        m = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(0.3, 2.2) * tt + rng.uniform(0, 6.28))
        x += n * m
    fade = np.minimum(1, np.minimum(tt, dur - tt) / 0.25)
    save("crowd_loop", x * (0.85 + 0.15 * fade), 0.4)


def cheer():
    tt = t(2.2)
    x = np.zeros_like(tt)
    for i in range(60):
        n = rng.standard_normal(len(tt))
        n = lowpass(n, rng.uniform(0.08, 0.25))
        x += n * (0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(3, 9) * tt))
    e = np.minimum(1, tt / 0.18) * np.exp(-np.maximum(0, tt - 0.6) / 0.7)
    save("cheer", x * e, 0.75)


def buzzer():
    tt = t(0.9)
    x = np.sign(np.sin(2 * np.pi * 220 * tt)) * 0.6 + np.sign(np.sin(2 * np.pi * 277 * tt)) * 0.4
    save("buzzer", lowpass(x, 0.3) * env(tt, 0.01, 2.0) * (tt < 0.85), 0.55)


def whistle():
    tt = t(0.5)
    f = 2900 + 180 * np.sin(2 * np.pi * 38 * tt)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / 0.5) ** 0.3
    save("whistle", x + 0.1 * rng.standard_normal(len(tt)) * np.sin(np.pi * tt / 0.5), 0.45)


def whoosh():
    tt = t(0.3)
    n = rng.standard_normal(len(tt))
    k = 0.05 + 0.3 * np.sin(np.pi * tt / 0.3)
    y = np.zeros_like(n)
    acc = 0.0
    for i, v in enumerate(n):
        acc += (v - acc) * k[i]
        y[i] = acc
    save("whoosh", y * np.sin(np.pi * tt / 0.3), 0.5)


def catch():
    tt = t(0.12)
    x = lowpass(rng.standard_normal(len(tt)), 0.35) * env(tt, 0.0005, 0.02) + 0.6 * np.sin(2 * np.pi * 180 * tt) * env(tt, 0.001, 0.03)
    save("catch", x, 0.7)


def slam():
    tt = t(0.8)
    x = np.zeros_like(tt)
    for f, a, d in ((95, 1.0, 0.2), (520, 0.7, 0.25), (1210, 0.4, 0.12)):
        x += a * np.sin(2 * np.pi * f * tt) * np.exp(-tt / d)
    x += lowpass(rng.standard_normal(len(tt)), 0.5) * env(tt, 0.0005, 0.04) * 1.2
    save("slam", x, 0.95)


def click():
    tt = t(0.06)
    save("ui_click", np.sin(2 * np.pi * 1400 * tt) * env(tt, 0.0005, 0.012) + 0.4 * np.sin(2 * np.pi * 2800 * tt) * env(tt, 0.0005, 0.006), 0.5)


def perfect():
    tt = t(0.35)
    x = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.15) * a for f, a in ((1046, 1), (1568, 0.6), (2093, 0.35)))
    save("perfect", x * np.minimum(1, tt / 0.004), 0.5)


# ---- v0.10: sonidos de los movimientos de habilidad (también sintetizados)
def slam_big():
    """Mate fuerte (molino, hachazo): golpe grave + aro que vibra más tiempo + red."""
    tt = t(1.2)
    x = np.zeros_like(tt)
    for f, a, d in ((70, 1.2, 0.25), (440, 0.8, 0.45), (1010, 0.5, 0.35), (1830, 0.25, 0.2)):
        x += a * np.sin(2 * np.pi * f * tt) * np.exp(-tt / d) * (1 + 0.25 * np.sin(2 * np.pi * 9 * tt))
    x += lowpass(rng.standard_normal(len(tt)), 0.6) * env(tt, 0.0005, 0.05) * 1.6
    net = lowpass(rng.standard_normal(len(tt)), 0.2) * np.exp(-((tt - 0.18) / 0.12) ** 2) * 0.5
    save("slam_big", x + net, 0.98)


def crowd_ooh():
    """Público: «¡uuuh!» que sube (ruido filtrado por dos formantes que se abren)."""
    tt = t(1.6)
    n = rng.standard_normal(len(tt))
    y = np.zeros_like(tt)
    for fc, w in ((420, 1.0), (850, 0.6)):
        k = 2 * np.pi * fc * (1 + 0.35 * tt / 1.6) / SR
        a1, a2 = 0.0, 0.0
        r = 0.985
        out = np.zeros_like(tt)
        for i, v in enumerate(n):
            o = v * 0.05 + 2 * r * math.cos(k[i]) * a1 - r * r * a2
            a2, a1 = a1, o
            out[i] = o
        y += w * out
    shape = np.minimum(1, tt / 0.35) * np.exp(-np.maximum(0, tt - 0.6) / 0.45)
    save("crowd_ooh", y * shape, 0.6)


def skill_on():
    """Habilidad activa: barrido ascendente con brillo (no es un sonido de ninguna app)."""
    tt = t(0.55)
    f = 300 + 1500 * (tt / 0.55) ** 1.5
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3.01 * ph)) * env(tt, 0.01, 0.25)
    x += 0.5 * np.sin(2 * np.pi * 1760 * tt) * np.exp(-np.maximum(0, tt - 0.35) / 0.08) * (tt > 0.35)
    save("skill_on", x, 0.55)


def pass_snap():
    """Pase con golpe de muñeca (por la espalda, sin mirar): chasquido corto de cuero."""
    tt = t(0.1)
    x = lowpass(rng.standard_normal(len(tt)), 0.55) * env(tt, 0.0003, 0.012) + 0.5 * np.sin(2 * np.pi * 240 * tt) * env(tt, 0.0005, 0.02)
    save("pass_snap", x, 0.7)


def spin_whoosh():
    """Brazo que da la vuelta (molino): soplido largo que sube y baja dos veces."""
    tt = t(0.6)
    n = rng.standard_normal(len(tt))
    k = 0.04 + 0.25 * np.abs(np.sin(2 * np.pi * tt / 0.6))
    y = np.zeros_like(n)
    acc = 0.0
    for i, v in enumerate(n):
        acc += (v - acc) * k[i]
        y[i] = acc
    save("spin_whoosh", y * np.sin(np.pi * tt / 0.6), 0.55)


# ---- v0.11: recompensa de misión / logro
def reward():
    """Arpegio que sube (do-mi-sol-do) con brillo metálico corto, como monedas."""
    tt = t(0.7)
    x = np.zeros_like(tt)
    for i, f in enumerate((784, 988, 1175, 1568)):
        s0 = i * 0.07
        m = tt >= s0
        u = tt[m] - s0
        x[m] += np.sin(2 * np.pi * f * u) * np.exp(-u / 0.18) * (0.8 + 0.2 * i)
        x[m] += 0.3 * np.sin(2 * np.pi * f * 2.76 * u) * np.exp(-u / 0.05)
    save("reward", x * np.minimum(1, tt / 0.003), 0.5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    bounce("bounce", 95)
    bounce("bounce_soft", 80, 0.15)
    swish()
    rim()
    board()
    squeak("squeak1", 1900, 2600, 0.12)
    squeak("squeak2", 2400, 1700, 0.09)
    crowd_loop()
    cheer()
    buzzer()
    whistle()
    whoosh()
    catch()
    slam()
    click()
    perfect()
    slam_big()
    crowd_ooh()
    skill_on()
    pass_snap()
    spin_whoosh()
    reward()
    print("sfx ->", os.path.abspath(OUT))
