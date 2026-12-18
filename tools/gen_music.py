"""COURT RIOT · música propia sintetizada (v0.22). Sin muestras externas: batería, bajo, acordes y melodía
se generan aquí con osciladores y ruido. Cada pista es un bucle exacto de 16 compases (la cola de eco del final
se suma al principio, así que no hay corte al repetir).

Uso: python3 tools/gen_music.py  ->  game/assets/music/menu.ogg y match.ogg (mono, 22 kHz, Vorbis)
Necesita numpy y ffmpeg (con libvorbis). Con la misma semilla sale siempre lo mismo."""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "music")


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def tt(n):
    return np.arange(n) / SR


def add(buf, start, x):
    i = int(start * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(x))
    buf[i:j] += x[: j - i]


def lowpass(x, cutoff):
    # filtro de un polo, vectorizado por bloques con scipy-free: IIR simple
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def adsr(n, a=0.005, d=0.1, s=0.6, r=0.08):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = max(1, min(na, n))
    e[:na] = np.linspace(0, 1, na)
    if na + nd < n:
        e[na:na + nd] = np.linspace(1, s, nd)
    if nr < n:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


# ------------------------------------------------------------------ instrumentos

def kick(rng, punch=1.0):
    n = int(0.35 * SR)
    t = tt(n)
    f = 48 + 110 * np.exp(-t / 0.035)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.16)
    x += 0.3 * rng.standard_normal(n) * np.exp(-t / 0.004)
    return x * punch


def snare(rng, tone=190.0):
    n = int(0.28 * SR)
    t = tt(n)
    noise = rng.standard_normal(n)
    noise = noise - lowpass(noise, 900)
    x = 0.8 * noise * np.exp(-t / 0.07) + 0.5 * np.sin(2 * np.pi * tone * t) * np.exp(-t / 0.05)
    return x


def clap(rng):
    n = int(0.22 * SR)
    t = tt(n)
    noise = rng.standard_normal(n)
    noise = noise - lowpass(noise, 1200)
    env = np.zeros(n)
    for k, off in enumerate((0.0, 0.011, 0.022)):
        i = int(off * SR)
        env[i:] += np.exp(-(t[: n - i]) / (0.012 if k < 2 else 0.09))
    return noise * env * 0.7


def hat(rng, open_=False):
    n = int((0.18 if open_ else 0.05) * SR)
    t = tt(n)
    noise = rng.standard_normal(n)
    noise = noise - lowpass(noise, 6000)
    return noise * np.exp(-t / (0.06 if open_ else 0.012)) * 0.35


def bass(note, dur, bright=0.5):
    n = int(dur * SR)
    t = tt(n)
    f = midi(note)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * bright
    x += 0.15 * np.sign(np.sin(2 * np.pi * f * t)) * bright
    return x * adsr(n, 0.004, 0.15, 0.7, 0.05) * 0.8


def epiano(notes, dur, trem=4.5):
    n = int(dur * SR)
    t = tt(n)
    x = np.zeros(n)
    for k, nt in enumerate(notes):
        f = midi(nt)
        mod = np.sin(2 * np.pi * f * 2 * t) * 1.2 * np.exp(-t / 0.4)
        x += np.sin(2 * np.pi * f * t + mod) * (1 - 0.08 * k)
    x *= (1 + 0.18 * np.sin(2 * np.pi * trem * t))
    return x * adsr(n, 0.01, 0.6, 0.45, 0.25) * 0.22


def stab(notes, dur):
    n = int(dur * SR)
    t = tt(n)
    x = np.zeros(n)
    for nt in notes:
        f = midi(nt)
        for det in (-0.004, 0.004):
            ph = 2 * np.pi * f * (1 + det) * t
            x += 2 * ((ph / (2 * np.pi)) % 1.0) - 1      # diente de sierra
    x = lowpass(x, 1800)
    return x * adsr(n, 0.003, 0.12, 0.25, 0.06) * 0.12


def lead(note, dur):
    n = int(dur * SR)
    t = tt(n)
    f = midi(note)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.2, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    x = np.sin(ph) + 0.25 * np.sin(3 * ph) + 0.1 * np.sin(5 * ph)
    return x * adsr(n, 0.02, 0.2, 0.6, 0.1) * 0.16


def reverb(x, rng, length=0.9, mix=0.18):
    n = int(length * SR)
    ir = rng.standard_normal(n) * np.exp(-tt(n) / (length / 4))
    ir[0] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n
    size = 1 << (m - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[: len(x)]
    return x * (1 - mix) + wet * mix


# ------------------------------------------------------------------ pistas

def render(bpm, bars, prog, groove, seed, lead_on, swing=0.0, bass_style="half"):
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    bar = 4 * beat
    total = bars * bar
    tail = 2.5
    buf = np.zeros(int((total + tail) * SR))
    drums = np.zeros_like(buf)
    k_hit = kick(rng)
    s_hit = snare(rng)
    c_hit = clap(rng)
    h_cl = hat(rng)
    h_op = hat(rng, True)

    def pos16(b, i):
        t = b * bar + i * beat / 4
        if i % 2 == 1:
            t += swing * beat / 4
        return t

    # pentatónica menor de la tonalidad (la nota más grave del primer acorde)
    root = prog[0][0]
    penta = [root + 12 + d for d in (0, 3, 5, 7, 10, 12, 15)]
    motif = [int(rng.integers(0, 5)) for _ in range(6)]
    for b in range(bars):
        chord = prog[b % len(prog)]
        # batería
        for i in range(16):
            if groove["kick"][i] and not (b % 8 == 7 and i >= 12):
                add(drums, pos16(b, i), k_hit * (1.0 if i % 4 == 0 else 0.8))
            if groove["snare"][i]:
                add(drums, pos16(b, i), (c_hit if groove.get("clap") else s_hit) * 0.9)
            if groove["hat"][i]:
                add(drums, pos16(b, i), (h_op if groove.get("open") and i % 8 == 6 else h_cl) * (0.6 + 0.4 * (i % 2 == 0)))
        if b % 8 == 7:
            for i in (12, 13, 14, 15):     # redoble de fin de frase
                add(drums, pos16(b, i), s_hit * (0.4 + 0.15 * (i - 12)))
        # bajo
        if bass_style == "half":
            add(buf, b * bar, bass(chord[0] - 12, beat * 1.8))
            add(buf, b * bar + beat * 2.5, bass(chord[0] - 12, beat * 1.2))
            add(buf, b * bar + beat * 3.5, bass(chord[0] - 5, beat * 0.45))
        else:
            for i in (0, 3, 6, 8, 10, 14):
                nt = chord[0] - 12 + (7 if i in (6, 14) else 0)
                add(buf, pos16(b, i), bass(nt, beat * 0.45, 0.8))
        # acordes
        if groove.get("pad", True):
            add(buf, b * bar, epiano(chord, bar * 0.95))
        else:
            for i in (0, 6, 10):
                add(buf, pos16(b, i), stab(chord, beat * 0.5))
        # melodía: un motivo de 6 notas que se repite con variación cada 2 compases
        if lead_on and b % 2 == 0 and b >= 4:
            var = int(rng.integers(-1, 2))
            for k, deg in enumerate(motif):
                if (k + b) % 5 == 4:
                    continue
                nt = penta[max(0, min(len(penta) - 1, deg + var + (2 if b % 8 == 4 else 0)))]
                add(buf, b * bar + k * beat * 0.75 + beat * 0.5, lead(nt, beat * 0.7))
    mix = reverb(buf, rng) + drums * 0.9
    # bucle exacto: la cola que sobra tras el último compás vuelve al principio
    n = int(total * SR)
    out = mix[:n].copy()
    out[: len(mix) - n] += mix[n:]
    out /= np.max(np.abs(out)) + 1e-9
    return np.tanh(out * 1.3) * 0.85


def save_ogg(name, x):
    os.makedirs(OUT, exist_ok=True)
    data = (x * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, name + ".wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(data.tobytes())
        dst = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "2", dst], check=True)
    print(name, "%.1f s" % (len(x) / SR), os.path.getsize(dst) // 1024, "KB")


X, _ = 1, 0
G_MENU = {"kick": [X, _, _, _, _, _, _, X, _, _, X, _, _, _, _, _],
          "snare": [_, _, _, _, X, _, _, _, _, _, _, _, X, _, _, _],
          "hat": [X, _, X, _, X, _, X, _, X, _, X, _, X, _, X, X], "pad": True}
G_MATCH = {"kick": [X, _, _, X, _, _, X, _, X, _, _, _, _, X, _, _],
           "snare": [_, _, _, _, X, _, _, _, _, _, _, _, X, _, _, _],
           "hat": [X, X, X, X, X, X, X, X, X, X, X, X, X, X, X, X], "clap": True, "open": True, "pad": False}

if __name__ == "__main__":
    # MENÚ: 86 BPM, re menor, tranquilo (piano eléctrico, bajo redondo, melodía pentatónica)
    menu_prog = [[50, 53, 57, 60, 64], [46, 50, 53, 57, 60], [43, 46, 50, 53, 57], [45, 49, 52, 55, 58]]
    save_ogg("menu", render(86, 16, menu_prog, G_MENU, 2026, True, swing=0.28))
    # PARTIDO: 98 BPM, mi menor, más empuje (acordes cortos, bajo sincopado, palmas), sin melodía
    match_prog = [[40, 47, 52, 55, 59], [36, 43, 48, 52, 55], [38, 45, 50, 54, 57], [35, 42, 47, 50, 54]]
    save_ogg("match", render(98, 16, match_prog, G_MATCH, 77, False, swing=0.12, bass_style="drive"))
