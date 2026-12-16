"""COURT RIOT · genera un personaje completo (malla, esqueleto, pesos, animaciones) y lo exporta.

Uso:  bpyenv/bin/python blender/build_character.py kai [rocco nova ...]
Salida: blender/out/<id>.blend, game/assets/characters/<id>.glb, game/assets/characters/anim_events.json
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import bmesh
from mathutils import Vector, Matrix

import crlib as L
from characters import CHARACTERS
import anims

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_BLEND = os.path.join(ROOT, "blender", "out")
OUT_GLB = os.path.join(ROOT, "game", "assets", "characters")

# Marcas de equipo que lee el shader de Godot en el alfa del color de vértice:
# 1.0 = color propio, 0.0 = color principal del equipo, 0.5 = color secundario del equipo.
TEAM_NONE, TEAM_PRI, TEAM_SEC = 1.0, 0.0, 0.5
DEFAULT_PRI = L.ORANGE if hasattr(L, "ORANGE") else "#ff6a1a"

# Partes para el pesado del esqueleto
P_TORSO, P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R, P_HEAD, P_NECK = range(7)
P_PALM_L, P_FING_L, P_THUMB_L, P_PALM_R, P_FING_R, P_THUMB_R = range(7, 13)
P_SHOE_L, P_SHOE_R, P_JERSEY, P_SHORTS, P_SOCK_L, P_SOCK_R, P_ARMTRIM_L, P_ARMTRIM_R = range(13, 21)
P_SHORTLEG_L, P_SHORTLEG_R, P_KNEE_L, P_KNEE_R, P_WRIST_L, P_WRIST_R = range(21, 27)
P_SLEEVE_L, P_SLEEVE_R, P_LONGLEG_L, P_LONGLEG_R, P_TEE = range(27, 32)

# Vestuario modular (v0.4): cada prenda es una malla aparte con el mismo esqueleto y se exporta en el
# mismo GLB. El juego muestra una variante por ranura. «base» es la equipación original.
SLOTS = ("top", "bottom", "shoes", "acc")
VARIANTS = ("base", "alt")

SIDES = {"L": 1, "R": -1}


def side_name(s):
    return "Left" if s == "L" else "Right"


class Builder:
    def __init__(self, cid):
        self.id = cid
        self.P = CHARACTERS[cid]
        L.clear_mat_cache()
        self.parts = []
        self.compute_joints()
        P = self.P
        self.m_skin = self.tm("skin", P["skin"], 0.55)
        self.m_hair = self.tm("hair", P["hair_col"], 0.8)
        self.m_lip = self.tm("lip", P["lip"], 0.5)
        self.m_white = self.tm("eye_white", "#f7f3ec", 0.25)
        self.m_iris = self.tm("iris", P["iris"], 0.2)
        self.m_dark = self.tm("dark", "#0d0a09", 0.3)
        self.m_jersey = self.tm("jersey", "#ffffff", 0.7, TEAM_PRI)
        self.m_trim = self.tm("trim", "#ffffff", 0.6, TEAM_SEC)
        self.m_shorts = self.tm("shorts", "#d9d9d9", 0.7, TEAM_PRI)
        self.m_sec = self.tm("sec_fabric", "#ffffff", 0.75, TEAM_SEC)     # tela del color secundario
        self.m_pri_trim = self.tm("pri_trim", "#ffffff", 0.6, TEAM_PRI)   # ribete del color principal
        self.m_socks = self.tm("socks", P["socks"], 0.8)
        self.shoe_mats = {}
        for var, spec in (("base", P["shoes"]), ("alt", P["alt"]["shoes"])):
            self.shoe_mats[var] = dict(
                upper=self.tm(f"shoe_upper_{var}", spec["upper"], 0.45), sole=self.tm(f"shoe_sole_{var}", spec["sole"], 0.6),
                accent=self.tm(f"shoe_accent_{var}", spec["accent"], 0.4), collar=self.tm(f"shoe_collar_{var}", spec["collar"], 0.6))
        self.m_socks_alt = self.tm("socks_alt", P["alt"]["socks"], 0.8)
        self.groups = {"body": []}
        self.cur = "body"

    def tm(self, name, color, rough, team=TEAM_NONE):
        m = L.mat(f"{self.id}_{name}", color, rough)
        m["team"] = team
        m["rgb"] = color
        return m

    # ------------------------------------------------------------------ esqueleto
    def compute_joints(self):
        P = self.P
        H = P["height"]
        self.H = H
        self.hh = 0.235 * P["head"]  # alto de la cabeza (barbilla-coronilla), estilizado
        self.chin_z = H - self.hh
        hw = P["hip"] * 0.62
        sw = P["shoulder"] - 0.032
        sz = self.chin_z - 0.105  # el cuello no crece con la altura
        self.sz = sz
        J = {}
        J["hips"] = Vector((0, 0.005, 0.52 * H))
        J["spine"] = Vector((0, 0.005, 0.585 * H))
        J["chest"] = Vector((0, 0.0, 0.665 * H))
        J["uchest"] = Vector((0, 0.0, 0.745 * H))
        J["neck"] = Vector((0, 0.008, sz + 0.003))
        J["head"] = Vector((0, 0.012, self.chin_z + 0.045))
        J["top"] = Vector((0, 0.012, H))
        ua, fa, hd = 0.178 * H, 0.152 * H, 0.19 * P["hand"]
        for s, k in SIDES.items():
            sh = Vector((k * sw, 0.008, sz))
            d1 = Vector((k * math.cos(math.radians(52)), -0.06, -math.sin(math.radians(52)))).normalized()
            d2 = Vector((k * math.cos(math.radians(60)), -0.14, -math.sin(math.radians(60)))).normalized()
            el = sh + d1 * ua
            wr = el + d2 * fa
            J[f"clav{s}"] = Vector((k * 0.022, 0.012, sz - 0.01))
            J[f"sh{s}"] = sh
            J[f"el{s}"] = el
            J[f"wr{s}"] = wr
            J[f"hd{s}"] = d2  # dirección de la mano
            J[f"hl{s}"] = hd
            hp = Vector((k * hw, 0.005, 0.50 * H))
            kn = Vector((k * hw * 0.96, -0.012, 0.275 * H))
            an = Vector((k * hw * 0.92, 0.006, 0.052 * H))
            J[f"hip{s}"] = hp
            J[f"knee{s}"] = kn
            J[f"ankle{s}"] = an
            J[f"ball{s}"] = Vector((an.x, an.y - 0.125 * P["shoe"], 0.022))
            J[f"toe{s}"] = Vector((an.x, an.y - 0.2 * P["shoe"], 0.02))
        self.J = J

    def hand_frame(self, s):
        """Ejes de la mano: d (dedos), n (normal de la palma, hacia el cuerpo), t (hacia el pulgar)."""
        k = SIDES[s]
        d = self.J[f"hd{s}"]
        n = -(d.cross(Vector((0, 1, 0)))).normalized() * k
        t = d.cross(n).normalized() * k
        if t.y > 0:
            t = -t
        return d, n, t

    def bones(self):
        J = self.J
        B = [
            ("Hips", J["hips"], J["spine"], None, 0),
            ("Spine", J["spine"], J["chest"], "Hips", 0),
            ("Chest", J["chest"], J["uchest"], "Spine", 0),
            ("UpperChest", J["uchest"], J["neck"], "Chest", 0),
            ("Neck", J["neck"], J["head"], "UpperChest", 0),
            ("Head", J["head"], J["top"], "Neck", 0),
        ]
        for s in SIDES:
            n = side_name(s)
            d, nrm, t = self.hand_frame(s)
            wr = J[f"wr{s}"]
            hl = J[f"hl{s}"]
            palm_end = wr + d * hl * 0.48
            f_mid = palm_end + d * hl * 0.3 + nrm * 0.012
            f_tip = f_mid + d * hl * 0.26 + nrm * 0.02
            th0 = wr + d * hl * 0.12 + t * 0.022 + nrm * 0.008
            th1 = th0 + (d * 0.6 + t * 0.5 + nrm * 0.35).normalized() * hl * 0.28
            th2 = th1 + (d * 0.8 + t * 0.15 + nrm * 0.45).normalized() * hl * 0.22
            self.J[f"palm_end{s}"] = palm_end
            B += [
                (f"{n}Shoulder", J[f"clav{s}"], J[f"sh{s}"], "UpperChest", 0),
                (f"{n}UpperArm", J[f"sh{s}"], J[f"el{s}"], f"{n}Shoulder", 0),
                (f"{n}LowerArm", J[f"el{s}"], wr, f"{n}UpperArm", 0),
                (f"{n}Hand", wr, palm_end, f"{n}LowerArm", 0),
                (f"{n}Fingers1", palm_end, f_mid, f"{n}Hand", 0),
                (f"{n}Fingers2", f_mid, f_tip, f"{n}Fingers1", 0),
                (f"{n}Thumb1", th0, th1, f"{n}Hand", 0),
                (f"{n}Thumb2", th1, th2, f"{n}Thumb1", 0),
                (f"{n}UpperLeg", J[f"hip{s}"], J[f"knee{s}"], "Hips", 0),
                (f"{n}LowerLeg", J[f"knee{s}"], J[f"ankle{s}"], f"{n}UpperLeg", 0),
                (f"{n}Foot", J[f"ankle{s}"], J[f"ball{s}"], f"{n}LowerLeg", 0),
                (f"{n}Toes", J[f"ball{s}"], J[f"toe{s}"], f"{n}Foot", 0),
            ]
        # huesos auxiliares (entrega 2): giran la mitad que su hueso de referencia (o la mitad de la torsión
        # de la mano) y sostienen la piel de hombros, codos, caderas y rodillas para que no se aplaste.
        # Mismo eje que el hueso al que siguen: así su giro local es directamente comparable.
        for s in SIDES:
            n = side_name(s)
            sh, el, wr = J[f"sh{s}"], J[f"el{s}"], J[f"wr{s}"]
            hp, kn, an = J[f"hip{s}"], J[f"knee{s}"], J[f"ankle{s}"]
            ua, fa = (el - sh).normalized(), (wr - el).normalized()
            ul, ll = (kn - hp).normalized(), (an - kn).normalized()
            B += [
                (f"{n}UpperArmHalf", sh, sh + ua * 0.08, f"{n}Shoulder", 0),
                (f"{n}ElbowHalf", el, el + fa * 0.06, f"{n}UpperArm", 0),
                (f"{n}ForeArmTwist", el + (wr - el) * 0.55, wr, f"{n}LowerArm", 0),
                (f"{n}UpperLegHalf", hp, hp + ul * 0.1, "Hips", 0),
                (f"{n}KneeHalf", kn, kn + ll * 0.08, f"{n}UpperLeg", 0),
            ]
        return B

    # (hueso auxiliar, hueso que sigue, modo): "half" = mitad de su giro; "twist" = mitad de su torsión
    HELPERS = [("UpperArmHalf", "UpperArm", "half"), ("ElbowHalf", "LowerArm", "half"), ("ForeArmTwist", "Hand", "twist"),
               ("UpperLegHalf", "UpperLeg", "half"), ("KneeHalf", "LowerLeg", "half")]

    # ------------------------------------------------------------------ anatomía de brazos y piernas
    def arm_geom(self, s):
        """Eje y perfil del brazo: hombro con deltoides, bíceps y tríceps, codo con olécranon detrás,
        antebrazo con el braquiorradial arriba y muñeca aplanada en el plano de la palma.
        Radios (fuera, dentro, delante, detrás) en metros antes de escalar."""
        J, P = self.J, self.P
        k = SIDES[s]
        sh, el, wr = J[f"sh{s}"], J[f"el{s}"], J[f"wr{s}"]
        start = sh + Vector((-k * 0.065, 0.004, -0.004))
        lm = P["limb"] * 1.06
        mu = P.get("muscle", 1.0)
        def K(t, o, i, f, b, bulge=1.0):
            g = lm * (1 + (mu - 1) * bulge)
            return (t, (o * g, i * g, f * g, b * g))
        keys = [K(0.0, 0.036, 0.036, 0.04, 0.036), K(0.16, 0.046, 0.042, 0.05, 0.044), K(0.25, 0.057, 0.048, 0.057, 0.053),
                K(0.33, 0.064, 0.048, 0.059, 0.057), K(0.41, 0.058, 0.046, 0.056, 0.055),
                K(0.48, 0.049, 0.045, 0.058, 0.053), K(0.56, 0.044, 0.043, 0.054, 0.049),
                K(0.625, 0.039, 0.039, 0.041, 0.043, 0.4), K(0.667, 0.037, 0.039, 0.035, 0.044, 0.1),
                K(0.705, 0.046, 0.04, 0.041, 0.041, 0.6), K(0.76, 0.045, 0.038, 0.042, 0.038),
                K(0.84, 0.037, 0.032, 0.038, 0.033, 0.6), K(0.93, 0.025, 0.023, 0.031, 0.029, 0.2),
                K(1.0, 0.021, 0.02, 0.028, 0.027, 0.0)]
        return [start, sh, el, wr], keys

    def leg_geom(self, s):
        """Eje y perfil de la pierna: glúteo y cuádriceps, vasto interno sobre la rodilla, rótula,
        gemelo marcado por detrás y tobillo con el tendón."""
        J, P = self.J, self.P
        k = SIDES[s]
        hp, kn, an = J[f"hip{s}"], J[f"knee{s}"], J[f"ankle{s}"]
        lm = P["limb"]
        mu = P.get("muscle", 1.0)
        def K(t, o, i, f, b, bulge=1.0):
            g = lm * (1 + (mu - 1) * bulge)
            return (t, (o * g, i * g, f * g, b * g))
        keys = [K(0.0, 0.096, 0.08, 0.09, 0.1), K(0.33, 0.093, 0.084, 0.092, 0.097),
                K(0.44, 0.088, 0.08, 0.09, 0.084), K(0.54, 0.083, 0.072, 0.084, 0.076),
                K(0.615, 0.068, 0.07, 0.07, 0.062), K(0.667, 0.055, 0.056, 0.06, 0.052, 0.2),
                K(0.705, 0.052, 0.053, 0.055, 0.058, 0.4), K(0.77, 0.056, 0.06, 0.051, 0.074),
                K(0.845, 0.047, 0.05, 0.045, 0.058), K(0.93, 0.037, 0.037, 0.037, 0.041, 0.3),
                K(1.0, 0.036, 0.036, 0.037, 0.035, 0.0)]
        return [hp + Vector((-k * 0.01, 0, 0.07)), hp, kn, an + Vector((0, 0, -0.02))], keys

    def limb_r(self, keys, t, grow=0.0):
        return tuple(r + grow for r in L._lerp_keys(keys, t))

    # ------------------------------------------------------------------ utilidades
    def add(self, ob, part):
        L.tag_part(ob, part)
        self.parts.append(ob)
        self.groups.setdefault(self.cur, []).append(ob)
        return ob

    def torso_keys(self, grow=0.0, front_grow=0.0, z0=None, z1=None, jersey=False):
        P, H = self.P, self.H
        zs = [0.47 * H, 0.60 * H, 0.71 * H, self.sz - 0.068, self.sz - 0.004, self.sz + 0.042]
        prof = [
            (P["hip"], 0.085, P["butt"], 2.3),
            (P["waist"], 0.082, 0.085, 2.4),
            (P["chest"], P["chest_f"], 0.10, 2.5),
            (P["shoulder"] * 0.97, 0.09, 0.09, 2.7),
            (P["shoulder"] * 0.62, 0.07, 0.075, 2.4),
            (0.07 * P["neck"], 0.056, 0.056, 2.0),
        ]
        if jersey:  # camiseta sin mangas: estrecha en los hombros para que se vea el deltoides
            prof[3] = (P["chest"] * 1.0, 0.088, 0.09, 2.4)
            prof[4] = (P["shoulder"] * 0.55, 0.066, 0.072, 2.3)
        za, zb = zs[0], zs[-1]
        z0 = za if z0 is None else z0
        z1 = zb if z1 is None else z1
        keys = []
        for z, (rx, rf, rb, sq) in zip(zs, prof):
            t = (z - z0) / (z1 - z0)
            keys.append((t, (rx + grow, rf + grow + front_grow, rb + grow, sq)))
        path = [Vector((0, 0.012, z0)), Vector((0, 0.0, (z0 * 2 + z1) / 3)), Vector((0, -0.004, (z0 + 2 * z1) / 3)), Vector((0, 0.008, z1))]
        return path, keys

    # ------------------------------------------------------------------ cuerpo
    def body(self):
        P, J, H = self.P, self.J, self.H
        path, keys = self.torso_keys()
        self.add(L.loft("torso", path, keys, rings=26, seg=24, material=self.m_skin), P_TORSO)
        # cuello
        nk = P["neck"]
        # cuello con trapecio: la base se abre hacia los hombros (antes el cuello caía recto sobre ellos)
        self.add(L.loft("neck", [Vector((0, 0.014, (self.sz - 0.05))), Vector((0, 0.012, self.sz + 0.02)),
                                 Vector((0, 0.016, self.chin_z + 0.07))],
                        [(0, (0.115 * nk, 0.06 * nk, 0.075 * nk, 2.4)), (0.5, (0.105 * nk, 0.06 * nk, 0.074 * nk, 2.5)),
                         (0.64, (0.078 * nk, 0.058 * nk, 0.066 * nk, 2.3)), (0.8, (0.063 * nk, 0.054 * nk, 0.061 * nk, 2.2)),
                         (1, (0.058 * nk, 0.052 * nk, 0.06 * nk, 2.2))],
                        rings=14, seg=20, material=self.m_skin), P_NECK)
        for s, k in SIDES.items():
            path, keys = self.arm_geom(s)
            arm = L.limb_loft(f"arm{s}", path, keys, (k, 0, 1), rings=40, seg=16, cap0=False, material=self.m_skin)
            self.add(arm, P_ARM_L if s == "L" else P_ARM_R)
            path, keys = self.leg_geom(s)
            leg = L.limb_loft(f"leg{s}", path, keys, (k, 0, 0), rings=40, seg=18, cap0=False, material=self.m_skin)
            self.add(leg, P_LEG_L if s == "L" else P_LEG_R)
            self.hand(s)

    def hand(self, s):
        d, n, t = self.hand_frame(s)
        J = self.J
        wr = J[f"wr{s}"]
        hl = J[f"hl{s}"]
        sc = self.P["hand"]
        pl = hl * 0.5
        palm = L.loft(f"palm{s}", [wr - d * 0.01, wr + d * pl * 0.5, wr + d * pl],
                      [(0, (0.024 * sc, 0.016 * sc, 0.016 * sc, 2.5)), (0.5, (0.04 * sc, 0.017 * sc, 0.017 * sc, 3.5)),
                       (1, (0.042 * sc, 0.015 * sc, 0.015 * sc, 3.5))],
                      rings=8, seg=12, side=t, material=self.m_skin)
        self.add(palm, P_PALM_L if s == "L" else P_PALM_R)
        base = wr + d * pl
        fl = [0.95, 1.05, 1.0, 0.82]
        for i, off in enumerate((-0.027, -0.009, 0.009, 0.026)):
            # tres falanges (0,25 / 0,16 / 0,12 de la mano) con nudillos y yema; en reposo algo curvadas
            o = base + t * (-off * sc) - d * 0.006
            spread = t * (-off * 0.25)
            d1 = (d + spread).normalized()
            p1 = o + d1 * hl * 0.25 * fl[i] + n * 0.006
            d2 = (d1 * 0.9 + n * 0.32).normalized()
            p2 = p1 + d2 * hl * 0.16 * fl[i]
            d3 = (d2 * 0.85 + n * 0.4).normalized()
            p3 = p2 + d3 * hl * 0.12 * fl[i]
            r = 0.0098 * sc * (0.88 if i == 3 else 1.0)
            f = L.loft(f"fing{s}{i}", [o - d1 * 0.004, o, p1, p2, p3],
                       [(0, (r * 1.08, r * 1.0, r * 1.0, 2.1)), (0.25, (r * 1.12, r * 1.05, r * 1.0, 2.1)),
                        (0.4, (r * 0.95, r * 0.9, r * 0.88, 2.2)), (0.5, (r * 1.0, r * 0.95, r * 0.92, 2.2)),
                        (0.64, (r * 0.86, r * 0.82, r * 0.8, 2.2)), (0.75, (r * 0.88, r * 0.83, r * 0.8, 2.2)),
                        (0.92, (r * 0.78, r * 0.72, r * 0.72, 2.2)), (1, (r * 0.45, r * 0.4, r * 0.4, 2.0))],
                       rings=14, seg=8, side=t, material=self.m_skin)
            self.add(f, P_FING_L if s == "L" else P_FING_R)
        th0 = wr + d * hl * 0.1 + t * 0.022 * sc + n * 0.006
        th1 = th0 + (d * 0.6 + t * 0.5 + n * 0.35).normalized() * hl * 0.28
        th2 = th1 + (d * 0.8 + t * 0.15 + n * 0.45).normalized() * hl * 0.22
        r = 0.012 * sc
        th = L.loft(f"thumb{s}", [th0, th1, th2], [(0, (r * 1.2, r * 1.1, r * 1.1, 2)), (1, (r * 0.75, r * 0.7, r * 0.7, 2))],
                    rings=9, seg=8, side=d, material=self.m_skin)
        self.add(th, P_THUMB_L if s == "L" else P_THUMB_R)

    # ------------------------------------------------------------------ cabeza
    def head_path_keys(self, grow=0.0):
        hs = self.P["head"]
        hh = self.hh
        z0 = self.chin_z
        path = [Vector((0, -0.03 * hs, z0)), Vector((0, -0.012 * hs, z0 + 0.25 * hh)), Vector((0, 0.0, z0 + 0.5 * hh)),
                Vector((0, 0.008 * hs, z0 + 0.75 * hh)), Vector((0, 0.012 * hs, z0 + hh))]
        g = grow
        keys = [
            (0.0, (0.024 * hs + g, 0.02 * hs + g, 0.02 * hs + g, 2)),
            (0.08, (0.044 * hs + g, 0.034 * hs + g, 0.036 * hs + g, 2.2)),
            (0.2, (0.066 * hs + g, 0.052 * hs + g, 0.06 * hs + g, 2.4)),
            (0.36, (0.08 * hs + g, 0.066 * hs + g, 0.076 * hs + g, 2.3)),
            (0.5, (0.086 * hs + g, 0.074 * hs + g, 0.088 * hs + g, 2.2)),
            (0.63, (0.088 * hs + g, 0.076 * hs + g, 0.095 * hs + g, 2.2)),
            (0.78, (0.085 * hs + g, 0.07 * hs + g, 0.094 * hs + g, 2.1)),
            (0.9, (0.07 * hs + g, 0.056 * hs + g, 0.078 * hs + g, 2.0)),
            (1.0, (0.012 * hs + g, 0.01 * hs + g, 0.012 * hs + g, 2.0)),
        ]
        return path, keys

    def face_point(self, x, t, out=0.0):
        """Punto de la superficie frontal de la cabeza a la altura t (0 barbilla, 1 coronilla) y lateral x."""
        path, keys = self.head_path_keys()
        c = L._catmull(path, t)
        rx, rf, rb, sq = L._lerp_keys(keys, t)
        u = min(abs(x) / rx, 0.999)
        y = c.y - rf * (1 - u ** sq) ** (1 / sq)
        return Vector((x, y - out, c.z))

    def head(self):
        P = self.P
        hs = P["head"]
        path, keys = self.head_path_keys()
        self.add(L.loft("head", path, keys, rings=26, seg=26, material=self.m_skin), P_HEAD)
        z = lambda t: self.chin_z + t * self.hh
        # ojos
        for k in (1, -1):
            ex = k * 0.034 * hs
            te = 0.5
            fp = self.face_point(ex, te)
            c = fp + Vector((0, 0.005, 0))
            self.add(L.ellipsoid("eyeW", c, (0.0175 * hs, 0.012 * hs, 0.0135 * hs), 14, 8, self.m_white), P_HEAD)
            front = c.y - 0.012 * hs
            ic = Vector((ex - k * 0.002, front + 0.0028, c.z - 0.001))
            self.add(L.ellipsoid("iris", ic, (0.0088 * hs, 0.0028, 0.0092 * hs), 12, 6, self.m_iris), P_HEAD)
            self.add(L.ellipsoid("pupil", ic + Vector((0, -0.0012, 0)), (0.0045 * hs, 0.0018, 0.0048 * hs), 10, 5, self.m_dark), P_HEAD)
            self.add(L.ellipsoid("hi", ic + Vector((k * 0.003, -0.0022, 0.0035)), (0.0022, 0.0012, 0.0022), 6, 4, self.m_white), P_HEAD)
            # párpado superior (línea de pestañas)
            lid = []
            for i in range(7):
                a = math.pi * (0.08 + 0.84 * i / 6)
                lx = ex + k * -math.cos(a) * 0.0185 * hs
                p = self.face_point(lx, te + 0.012 + 0.032 * math.sin(a) * 0.62 * hs / self.hh * 0.235, out=0.0)
                lid.append(Vector((lx, min(p.y, c.y - 0.0105 * hs * math.sin(a)) - 0.001, c.z + 0.0105 * hs * math.sin(a) + 0.001)))
            self.add(L.tube_path("lid", lid, 0.0024 * hs, seg=6, material=self.m_dark), P_HEAD)
            # cejas
            b = P["brows"]
            brow = []
            for i in range(6):
                u = i / 5
                bx = k * (0.012 + 0.042 * u) * hs
                bz = 0.6 + (b["tilt"] * 0.0011) * (u - 0.3) + b["arch"] * 4 * u * (1 - u) / 0.235
                p = self.face_point(bx, bz, out=0.004)
                brow.append(p)
            self.add(L.tube_path("brow", brow, b["thick"] * hs, seg=6, material=self.m_hair, taper=(b["thick"] * hs * 1.1, b["thick"] * hs * 0.6)), P_HEAD)
            # oreja
            et = 0.48
            path_c = L._catmull(path, et)
            rx = L._lerp_keys(keys, et)[0]
            ear = L.ellipsoid("ear", (k * (rx - 0.004), path_c.y + 0.012, z(et)), (0.011 * hs * P["ears"], 0.021 * hs * P["ears"], 0.03 * hs * P["ears"]), 12, 8, self.m_skin, rot=(0, 0, -k * 12))
            self.add(ear, P_HEAD)
            self.add(L.ellipsoid("earin", (k * (rx + 0.003), path_c.y + 0.012, z(et)), (0.004, 0.012 * hs, 0.018 * hs), 8, 6, self.m_lip, rot=(0, 0, -k * 12)), P_HEAD)
            # aletas de la nariz
            ns = P["nose"]
            self.add(L.ellipsoid("nostril", self.face_point(k * 0.012 * hs * ns, 0.37, out=0.008 * ns), (0.0085 * ns, 0.008 * ns, 0.0075 * ns), 10, 6, self.m_skin), P_HEAD)
        ns = P["nose"]
        self.add(L.ellipsoid("nosebridge", self.face_point(0, 0.45, out=0.006), (0.0085 * ns, 0.009, 0.028), 10, 8, self.m_skin), P_HEAD)
        self.add(L.ellipsoid("nosetip", self.face_point(0, 0.385, out=0.014 * ns), (0.013 * ns, 0.012 * ns, 0.0115 * ns), 12, 8, self.m_skin), P_HEAD)
        # boca
        mt = 0.255
        self.add(L.ellipsoid("lipU", self.face_point(0, mt + 0.012, out=0.003), (0.021 * hs, 0.007, 0.0052), 12, 6, self.m_lip), P_HEAD)
        self.add(L.ellipsoid("lipL", self.face_point(0, mt - 0.012, out=0.003), (0.018 * hs, 0.0075, 0.0065), 12, 6, self.m_lip), P_HEAD)
        curve = {"smirk": (0.004, 0.012), "smile": (0.009, 0.009), "flat": (0.0, -0.002)}[P["mouth"]]
        mouth = []
        for i in range(7):
            u = i / 6 * 2 - 1
            x = u * 0.024 * hs
            lift = (curve[0] if u < 0 else curve[1]) * abs(u) ** 2
            p = self.face_point(x, mt + lift / self.hh, out=0.006)
            mouth.append(p)
        self.add(L.tube_path("mouth", mouth, 0.0019, seg=5, material=self.m_dark), P_HEAD)
        self.hair()

    def hair_shell(self, name, grow, keep, rings=30, seg=40, material=None, t0=0.0, t1=1.0):
        """Casco de pelo/barba a partir del perfil de la cabeza; keep(t, ca, sa) decide qué vértices quedan
        (ca = lateral, sa > 0 = delante)."""
        path, keys = self.head_path_keys(grow)
        sub_keys = [((t - t0) / (t1 - t0), v) for t, v in keys]
        sub_path = [L._catmull(path, t0 + (t1 - t0) * i / 8) for i in range(9)]
        ob = L.loft(name, sub_path, self._resample(keys, t0, t1), rings=rings, seg=seg, cap0=False, cap1=True, material=material)
        me = ob.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        kill = []
        for r in range(rings):
            t = t0 + (t1 - t0) * r / (rings - 1)
            for s in range(seg):
                a = 2 * math.pi * s / seg
                if not keep(t, math.cos(a), math.sin(a)):
                    kill.append(bm.verts[r * seg + s])
        bmesh.ops.delete(bm, geom=kill, context='VERTS')
        bm.to_mesh(me)
        bm.free()
        return ob

    def _resample(self, keys, t0, t1):
        out = []
        for i in range(12):
            u = i / 11
            out.append((u, L._lerp_keys(keys, t0 + (t1 - t0) * u)))
        return out

    def hair(self):
        P = self.P
        hs = P["head"]
        style = P["hair"]
        rnd = _Rand(hash(self.id) & 0xffff)
        path, keys = self.head_path_keys()
        if style == "kai_spikes":
            def keep(t, ca, sa):
                line = 0.73 if sa > 0.3 else (0.6 if sa > -0.4 else 0.47)
                line += 0.05 * max(0.0, sa) * abs(ca) * 2  # entradas
                return t > line
            self.add(self.hair_shell("hair", 0.006, keep, material=self.m_hair, t0=0.42), P_HEAD)
            for i in range(26):
                t = 0.74 + 0.24 * rnd.f()
                a = rnd.f() * 2 * math.pi
                ca, sa = math.cos(a), math.sin(a)
                if t < 0.84 and sa < -0.1:
                    continue
                c = L._catmull(path, t)
                rx, rf, rb, sq = L._lerp_keys(keys, t)
                base = Vector((c.x + ca * rx * 0.97, c.y - sa * (rf if sa > 0 else rb) * 0.97, c.z))
                nrm = (base - Vector((0, 0.01, self.chin_z + 0.55 * self.hh))).normalized()
                ln = (0.03 + 0.02 * rnd.f()) * hs
                dirv = (nrm * 0.55 + Vector((0, 0.55, 0.62))).normalized()
                mid = base + dirv * ln * 0.55 + nrm * 0.006
                tip = base + dirv * ln + Vector((0, 0.01, -0.004))
                r0 = 0.021 * hs
                sp = L.loft("tuft", [base - nrm * 0.006, mid, tip], [(0, (r0, r0 * 0.8, r0 * 0.8, 2)), (0.6, (r0 * 0.55, r0 * 0.45, r0 * 0.45, 2)),
                                                                   (1, (0.003, 0.003, 0.003, 2))],
                            rings=5, seg=7, cap1=False, material=self.m_hair)
                self.add(sp, P_HEAD)
        elif style == "rocco_buzz_beard":
            def keep(t, ca, sa):
                return t > (0.74 if sa > 0.3 else 0.5)
            self.add(self.hair_shell("hair", 0.0035, keep, material=self.m_hair, t0=0.45), P_HEAD)

            def keep_b(t, ca, sa):
                if sa < -0.15:
                    return False
                if t > 0.44:
                    return False
                if t > 0.3 and sa > 0.55:  # mejillas sin barba
                    return False
                if 0.17 < t < 0.3 and abs(ca) < 0.38 and sa > 0:  # boca
                    return False
                return True
            self.add(self.hair_shell("beard", 0.006, keep_b, material=self.m_hair, t0=0.0, t1=0.5, rings=16), P_HEAD)
            # bigote
            mus = [self.face_point(x * hs, 0.305 + 0.04 * abs(x) * 10, out=0.006) for x in (-0.026, -0.013, 0, 0.013, 0.026)]
            self.add(L.tube_path("mustache", mus, 0.0045, seg=6, material=self.m_hair), P_HEAD)
        elif style == "nova_puff":
            def keep(t, ca, sa):
                line = 0.74 if sa > 0.3 else (0.56 if sa > -0.4 else 0.44)
                return t > line
            self.add(self.hair_shell("hair", 0.007, keep, material=self.m_hair, t0=0.4), P_HEAD)
            top = L._catmull(path, 0.95)
            puff_c = Vector((0, top.y + 0.062, top.z - 0.004))
            puff = L.ellipsoid("puff", puff_c, (0.096 * hs, 0.09 * hs, 0.086 * hs), 22, 14, self.m_hair)
            me = puff.data
            for v in me.vertices:
                d = (v.co - puff_c).normalized()
                bump = 0.006 * (math.sin(d.x * 23) * math.sin(d.y * 19) * math.sin(d.z * 21))
                v.co += d * bump
            self.add(puff, P_HEAD)
            # banda del moño
            self.add(L.loft("tie", [puff_c + Vector((0, 0.01, -0.072 * hs)), puff_c + Vector((0, 0.006, -0.05 * hs))],
                            [(0, (0.05 * hs, 0.048 * hs, 0.048 * hs, 2)), (1, (0.052 * hs, 0.05 * hs, 0.05 * hs, 2))], rings=3, seg=18,
                            cap0=False, cap1=False, material=self.shoe_mats["base"]["accent"]), P_HEAD)
        elif style == "ghost_durag":
            m_durag = self.tm("durag", "#16181d", 0.45)
            def keep(t, ca, sa):
                line = 0.76 if sa > 0.3 else (0.6 if sa > -0.4 else 0.42)
                return t > line
            self.add(self.hair_shell("durag", 0.009, keep, material=m_durag, t0=0.4), P_HEAD)
            # nudo en la frente y cola que cae por detrás del cuello
            fr = L._catmull(path, 0.77)
            rx, rf, rb, sq = L._lerp_keys(keys, 0.77)
            knot = Vector((0, fr.y - rf - 0.004, fr.z))
            self.add(L.ellipsoid("durag_knot", knot, (0.022 * hs, 0.01 * hs, 0.012 * hs), 10, 6, m_durag), P_HEAD)
            bk = L._catmull(path, 0.5)
            rb5 = L._lerp_keys(keys, 0.5)[2]
            for k, sway in ((1, 0.012), (-1, -0.004)):
                p0 = Vector((k * 0.012, bk.y + rb5 + 0.004, bk.z + 0.01))
                tail = [p0, p0 + Vector((sway, 0.022, -0.06)), p0 + Vector((sway * 1.6, 0.03, -0.13))]
                self.add(L.loft("durag_tail", tail, [(0, (0.026 * hs, 0.004, 0.004, 2)), (0.6, (0.024 * hs, 0.0035, 0.0035, 2)),
                                                     (1, (0.02 * hs, 0.003, 0.003, 2))],
                                rings=6, seg=10, side=(1, 0, 0), material=m_durag), P_HEAD)
        elif style == "brick_flattop":
            def keep(t, ca, sa):
                line = 0.72 if sa > 0.3 else (0.58 if sa > -0.4 else 0.47)
                return t > line
            self.add(self.hair_shell("hair", 0.004, keep, material=self.m_hair, t0=0.42), P_HEAD)
            # bloque plano (flat-top): sube recto desde la coronilla y se corta en horizontal
            t_base = 0.86
            c0 = L._catmull(path, t_base)
            rx0, rf0, rb0, _sq = L._lerp_keys(keys, t_base)
            top = Vector((0, c0.y, self.chin_z + self.hh + 0.05 * hs))
            ft = L.loft("flattop", [Vector((0, c0.y, c0.z - 0.01)), Vector((0, c0.y, (c0.z + top.z) * 0.5)), top],
                        [(0, (rx0 * 1.04, rf0 * 1.02, rb0 * 1.04, 2.6)), (0.5, (rx0 * 1.06, rf0 * 1.05, rb0 * 1.06, 3.2)),
                         (1, (rx0 * 1.04, rf0 * 1.02, rb0 * 1.04, 3.6))], rings=5, seg=28, cap0=False, cap1=True, material=self.m_hair)
            me = ft.data
            for v in me.vertices:   # textura de pelo corto: pequeñas ondulaciones
                d = Vector((v.co.x, v.co.y - c0.y, 0))
                if d.length > 0.01:
                    v.co += d.normalized() * 0.0018 * math.sin(v.co.z * 260 + v.co.x * 120)
            self.add(ft, P_HEAD)
        if "earrings" in P.get("extra", []):
            for k in (1, -1):
                et = 0.4
                c = L._catmull(path, et)
                rx = L._lerp_keys(keys, et)[0]
                ring = [Vector((k * (rx + 0.004), c.y + 0.012 + 0.009 * math.cos(a), c.z - 0.012 + 0.009 * math.sin(a)))
                        for a in [i / 10 * 2 * math.pi for i in range(11)]]
                self.add(L.tube_path("earring", ring, 0.0013, seg=5, material=self.tm("gold", "#e8b84a", 0.25), cap=False), P_HEAD)

    # ------------------------------------------------------------------ ropa
    def clothes(self):
        for slot in SLOTS:
            for var in VARIANTS:
                self.cur = f"{slot}_{var}"
                getattr(self, f"{slot}_{var}")()
        self.cur = "body"

    # --- camiseta
    def top_base(self):
        """Camiseta sin mangas con sisas recortadas de verdad (entrega 2): la tela cubre el tronco y se
        corta en dos elipses laterales; el ribete sigue el borde. Antes la sisa salía de cruzar la piel
        con la tela y el borde quedaba dentado."""
        P, J, H = self.P, self.J, self.H
        path, keys = self.torso_keys(grow=0.012, front_grow=0.006, z0=0.49 * H, z1=(self.sz + 0.03))
        ob = L.loft("jersey", path, keys, rings=40, seg=40, cap0=False, cap1=False, material=self.m_jersey)
        self.add(ob, P_JERSEY)
        for zt, grow in (((self.sz + 0.03), 0.016), (0.49 * H, 0.016)):
            self._torso_ring(zt, grow, 0.0055, self.m_trim)
        for loop in self._cut_armholes(ob):
            k = 1 if loop[0].x > 0 else -1
            tr = L.tube_loop("armtrim", loop, 0.0068, seg=6, material=self.m_trim)
            self.add(tr, P_ARMTRIM_L if k > 0 else P_ARMTRIM_R)
        self.numbers(jersey=False)

    def armhole(self):
        """Elipse de la sisa en el plano |x|-z: centro (xc, zc), semiejes (ax, az)."""
        sw = abs(self.J["shL"].x)
        xc = sw + 0.045
        return xc, self.sz - 0.035, xc - 0.098, 0.155

    def _cut_armholes(self, ob, seg=40):
        """Borra las caras dentro de la sisa, ajusta el borde a la elipse y devuelve los bordes (lazos
        ordenados de puntos) para el ribete."""
        xc, zc, ax, az = self.armhole()
        yc, ay = 0.01, 0.15    # por delante y por detrás la sisa es más estrecha que en el costado
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.verts.ensure_lookup_table()
        nv = len(bm.verts)
        end_ring = {v for v in bm.verts if v.index < seg or v.index >= nv - seg}   # bordes de cuello y bajo
        def inside(co):
            return ((abs(co.x) - xc) / ax) ** 2 + ((co.z - zc) / az) ** 2 + ((co.y - yc) / ay) ** 2 < 1.0
        dead = [f for f in bm.faces if inside(f.calc_center_median())]
        bmesh.ops.delete(bm, geom=dead, context='FACES')
        bound = [e for e in bm.edges if e.is_boundary]
        hole_edges = [e for e in bound if not any(v in end_ring for v in e.verts)]
        verts = {v for e in hole_edges for v in e.verts}
        for v in verts:   # el borde sobre el elipsoide, sin mover y (la tela sigue pegada al tronco)
            dx, dz = abs(v.co.x) - xc, v.co.z - zc
            q = 1.0 - ((v.co.y - yc) / ay) ** 2
            r = math.sqrt((dx / ax) ** 2 + (dz / az) ** 2)
            if r > 1e-6 and q > 0.05:
                sq = math.sqrt(q)
                v.co.x = math.copysign(xc + dx / r * sq, v.co.x)
                v.co.z = zc + dz / r * sq
        # cada sisa: sus vértices de borde ordenados por ángulo alrededor del eje x (delante, arriba,
        # detrás, abajo). Más robusto que recorrer aristas cuando dos caras borradas se tocan en un vértice.
        loops = []
        for k in (1, -1):
            vs = [v for v in verts if v.co.x * k > 0]
            if len(vs) < 8:
                continue
            cy = sum(v.co.y for v in vs) / len(vs)
            cz = sum(v.co.z for v in vs) / len(vs)
            vs.sort(key=lambda v: math.atan2(v.co.z - cz, v.co.y - cy))
            pts = [v.co.copy() for v in vs]
            for _ in range(4):
                pts = [(pts[i - 1] + pts[i] * 2 + pts[(i + 1) % len(pts)]) / 4 for i in range(len(pts))]
            loops.append(pts)
        for f in bm.faces:   # normales hacia fuera del eje del tronco (el tubo es abierto)
            c = f.calc_center_median()
            if f.normal.dot(Vector((c.x, c.y - 0.008, 0))) < 0:
                f.normal_flip()
        bm.to_mesh(ob.data)
        bm.free()
        return loops

    def top_alt(self):
        """Camiseta de calentamiento de manga corta: más holgada, mangas del color secundario y
        dorsal solo en la espalda (diseño propio)."""
        P, J, H = self.P, self.J, self.H
        g = 0.019
        z0, z1 = 0.505 * H, self.sz + 0.032
        path, keys = self.torso_keys(grow=g, front_grow=0.008, z0=z0, z1=z1)
        # va por fuera del pantalón: abajo más ancha y más honda que la cadera de cualquier pantalón (también
        # el largo, que es holgado); por encima de 0,66 H recupera la forma del pecho poco a poco
        rl = 0.1 * P["limb"] + 0.02
        flare = []
        for t, (rx, rf, rb, sq) in keys:
            z = z0 + t * (z1 - z0)
            w = min(1.0, max(0.0, (0.68 * H - z) / (0.08 * H)))
            rx = max(rx, rx + (P["hip"] + 0.065 - rx) * w)
            rf = max(rf, rf + (rl + 0.03 - rf) * w)
            rb = max(rb, rb + (rl + 0.045 - rb) * w)
            flare.append((t, (rx, rf, rb, sq)))
        self.tee_keys = flare
        self.add(L.loft("tee", path, flare, rings=24, seg=28, cap0=False, cap1=False, material=self.m_jersey), P_TEE)
        self._torso_ring(self.sz + 0.032, g + 0.004, 0.0075, self.m_sec)
        hem = L._lerp_keys(flare, 0.0)
        c = L._catmull(path, 0.0)
        ring = [Vector((hem[0] * math.cos(a), c.y - (hem[1] if math.sin(a) > 0 else hem[2]) * math.sin(a), z0)) for a in [i / 28 * 2 * math.pi for i in range(29)]]
        self.add(L.tube_path("hem", ring, 0.0075, seg=6, material=self.m_sec, cap=False), P_TEE)
        lm = P["limb"] * 1.06
        for s, k in SIDES.items():
            sh, el = J[f"sh{s}"], J[f"el{s}"]
            a = sh + Vector((-k * 0.07, 0.0, 0.012))
            b = sh + (el - sh) * 0.46
            sl = L.loft(f"sleeve{s}", [a, sh + (el - sh) * 0.12, b],
                        [(0, (0.074 * lm, 0.07 * lm, 0.07 * lm, 2)), (0.4, (0.071 * lm, 0.069 * lm, 0.068 * lm, 2)),
                         (1, (0.064 * lm, 0.062 * lm, 0.062 * lm, 2))],
                        rings=10, seg=18, side=(0, 1, 0), cap0=False, cap1=False, material=self.m_sec)
            self.add(sl, P_SLEEVE_L if s == "L" else P_SLEEVE_R)
            d = (el - sh).normalized()
            u = d.cross(Vector((0, 1, 0))).normalized()
            v = d.cross(u).normalized()
            cuff = [b + (u * math.cos(t) + v * math.sin(t)) * 0.064 * lm for t in [i / 18 * 2 * math.pi for i in range(19)]]
            self.add(L.tube_path("cuff", cuff, 0.0055, seg=6, material=self.m_jersey, cap=False), P_SLEEVE_L if s == "L" else P_SLEEVE_R)
        self.numbers(grow=g, jersey=False, front=None, back=(0.70, 0.14), mat=self.m_sec)

    def _torso_ring(self, zt, grow, r, mat, jersey=False):
        H = self.H
        tk = self.torso_keys(grow=grow - 0.003, front_grow=0.006, jersey=jersey)[1]
        t = (zt - 0.47 * H) / ((self.sz + 0.042) - 0.47 * H)
        rx, rf, rb, sq = L._lerp_keys(tk, t)
        ring = [Vector((rx * math.cos(a), 0.008 - (rf if math.sin(a) > 0 else rb) * math.sin(a) * 1.0, zt)) for a in [i / 24 * 2 * math.pi for i in range(25)]]
        self.add(L.tube_path("trim", ring, r, seg=6, material=mat, cap=False), P_JERSEY)

    # --- pantalón
    def _hip_piece(self, mat, band_mat, extra=0.0, z_top_k=0.62, top_extra=None):
        P, J, H = self.P, self.J, self.H
        lm = P["limb"]
        hw = abs(J["hipL"].x)
        rl = 0.1 * lm + 0.008 + extra
        te = extra * 0.4 if top_extra is None else top_extra
        z_top, z_bot = z_top_k * H, 0.47 * H
        self.add(L.loft("shorts", [Vector((0, 0.008, z_top)), Vector((0, 0.01, (z_top + z_bot) / 2)), Vector((0, 0.012, z_bot))],
                        [(0, (P["waist"] + 0.022 + te, 0.095 + te, 0.1 + te, 2.3)),
                         (0.5, (P["hip"] + 0.03 + extra, rl + 0.006, rl + 0.022, 2.6)),
                         (1, (hw * 1.08 + rl + 0.006, rl + 0.008, rl + 0.024, 3.0))],
                        rings=10, seg=28, cap0=False, cap1=True, material=mat), P_SHORTS)
        band = [Vector(((P["waist"] + 0.024 + te) * math.cos(a), 0.008 - (0.097 + te if math.sin(a) > 0 else 0.102 + te) * math.sin(a), z_top - 0.012))
                for a in [i / 28 * 2 * math.pi for i in range(29)]]
        self.add(L.tube_path("waistband", band, 0.009, seg=6, material=band_mat, cap=False), P_SHORTS)
        return hw, rl

    def bottom_base(self):
        """Pantalón corto ancho: una pieza de cadera que envuelve el arranque de las dos perneras."""
        J, H = self.J, self.H
        hw, rl = self._hip_piece(self.m_shorts, self.m_trim)
        for s, k in SIDES.items():
            hp, kn = J[f"hip{s}"], J[f"knee{s}"]
            top = Vector((k * hw * 1.08, 0.01, 0.51 * H))
            bot = hp + (kn - hp) * 0.8 + Vector((k * 0.008, 0, 0))
            part = P_SHORTLEG_L if s == "L" else P_SHORTLEG_R
            sl = L.loft(f"shortleg{s}", [top, (top + bot) / 2, bot],
                        [(0, (rl, rl, rl + 0.01, 2.2)), (1, (rl - 0.004, rl - 0.008, rl - 0.002, 2.2))],
                        rings=10, seg=22, cap0=False, cap1=False, material=self.m_shorts)
            self.add(sl, part)
            stripe = [top + Vector((k * (rl + 0.002), 0, 0.03)),
                      (top + bot) / 2 + Vector((k * (rl - 0.002), 0, 0)), bot + Vector((k * (rl - 0.003), 0, 0.01))]
            self.add(L.tube_path("stripe", stripe, 0.011, seg=6, material=self.m_trim), part)
            hem = [bot + Vector(((rl - 0.002) * math.cos(a), -(rl - 0.006) * math.sin(a), 0)) for a in [i / 20 * 2 * math.pi for i in range(21)]]
            self.add(L.tube_path("hem", hem, 0.006, seg=6, material=self.m_trim, cap=False), part)

    def bottom_alt(self):
        """Pantalón largo y holgado por debajo de la rodilla, del color secundario, con panel lateral y
        bajo del color principal (diseño propio)."""
        J, H = self.J, self.H
        # cintura más baja y ceñida que el pantalón corto: así nunca asoma por delante de la camiseta
        # (ni con los brazos arriba, cuando el bajo de la camiseta sube un poco con el pecho)
        hw, rl = self._hip_piece(self.m_sec, self.m_pri_trim, extra=0.012, z_top_k=0.595, top_extra=-0.004)
        for s, k in SIDES.items():
            hp, kn, an = J[f"hip{s}"], J[f"knee{s}"], J[f"ankle{s}"]
            top = Vector((k * hw * 1.1, 0.01, 0.51 * H))
            mid = kn + Vector((k * 0.01, 0, 0.05))
            bot = kn + (an - kn) * 0.2 + Vector((k * 0.006, 0, 0))
            part = P_LONGLEG_L if s == "L" else P_LONGLEG_R
            sl = L.loft(f"longleg{s}", [top, (top + mid) / 2, mid, bot],
                        [(0, (rl + 0.004, rl + 0.004, rl + 0.014, 2.2)), (0.6, (rl - 0.004, rl - 0.002, rl + 0.002, 2.2)),
                         (1, (rl - 0.012, rl - 0.012, rl - 0.01, 2.2))],
                        rings=16, seg=22, cap0=False, cap1=False, material=self.m_sec)
            self.add(sl, part)
            panel = [top + Vector((k * (rl + 0.004), 0, 0.02)), (top + mid) / 2 + Vector((k * (rl - 0.001), 0, 0)),
                     mid + Vector((k * (rl - 0.004), 0, 0)), bot + Vector((k * (rl - 0.011), 0, 0.012))]
            self.add(L.tube_path("panel", panel, 0.016, seg=6, material=self.m_pri_trim), part)
            r = rl - 0.011
            hem = [bot + Vector((r * math.cos(a), -r * math.sin(a), 0)) for a in [i / 20 * 2 * math.pi for i in range(21)]]
            self.add(L.tube_path("hem", hem, 0.0075, seg=6, material=self.m_pri_trim, cap=False), part)

    # --- calcetines y zapatillas
    def shoes_base(self):
        self._socks(self.m_socks, 0.1)
        for s in SIDES:
            self.shoe(s, self.P["shoes"], self.shoe_mats["base"])

    def shoes_alt(self):
        alt = self.P["alt"]
        self._socks(self.m_socks_alt, alt.get("sock_h", 0.1))
        for s in SIDES:
            self.shoe(s, alt["shoes"], self.shoe_mats["alt"])

    def _socks(self, mat, h):
        lm, H = self.P["limb"], self.H
        for s in SIDES:
            an = self.J[f"ankle{s}"]
            sk = L.loft("sock", [an + Vector((0, 0, -0.01)), an + Vector((0, 0.008, h * H))],
                        [(0, (0.04 * lm + 0.004, 0.04 * lm + 0.004, 0.04 * lm + 0.004, 2)), (1, (0.052 * lm + 0.005 + (h - 0.1) * 0.12, 0.05 * lm + 0.004 + (h - 0.1) * 0.1, 0.06 * lm + 0.005 + (h - 0.1) * 0.12, 2))],
                        rings=6, seg=14, cap0=False, cap1=False, material=mat)
            self.add(sk, P_SOCK_L if s == "L" else P_SOCK_R)

    # --- accesorios
    def acc_base(self):
        self._accessories(self.P.get("extra", []))

    def acc_alt(self):
        self._accessories(self.P["alt"].get("extra", []))

    def _accessories(self, ex):
        P, J = self.P, self.J
        lm0 = P["limb"]
        if "headband" in ex:
            path = self.head_path_keys()[0]
            hb_keys = self._resample(self.head_path_keys(0.009)[1], 0.66, 0.76)
            hb_path = [L._catmull(path, 0.66 + 0.1 * i / 4) for i in range(5)]
            self.add(L.loft("headband", hb_path, hb_keys, rings=4, seg=26, cap0=False, cap1=False, material=self.m_trim), P_HEAD)
        for s in "LR":
            if f"wristband_{s}" in ex:
                el, wr = J[f"el{s}"], J[f"wr{s}"]
                d = (wr - el).normalized()
                c0 = wr - d * 0.05
                self.add(L.loft("wristband", [c0, c0 + d * 0.045], [(0, (0.035, 0.034, 0.034, 2)), (1, (0.033, 0.032, 0.032, 2))], rings=3, seg=14,
                                side=(0, 1, 0), cap0=False, cap1=False, material=self.m_trim), P_WRIST_L if s == "L" else P_WRIST_R)
            if f"sleeve_{s}" in ex:
                sh, el, wr = J[f"sh{s}"], J[f"el{s}"], J[f"wr{s}"]
                lm = lm0 * 1.06
                g = 0.005
                path = [sh + (el - sh) * 0.12, sh + (el - sh) * 0.6, el, el + (wr - el) * 0.4, wr - (wr - el).normalized() * 0.055]
                self.add(L.loft("sleeve", path, [(0, (0.054 * lm + g, 0.053 * lm + g, 0.052 * lm + g, 2)), (0.45, (0.038 * lm + g, 0.039 * lm + g, 0.038 * lm + g, 2)),
                                                 (0.65, (0.043 * lm + g, 0.043 * lm + g, 0.041 * lm + g, 2)), (1, (0.031 * lm + g, 0.028 * lm + g, 0.028 * lm + g, 2))],
                                rings=18, seg=14, side=(0, 1, 0), cap0=False, cap1=False, material=self.m_trim), P_ARM_L if s == "L" else P_ARM_R)
            if f"knee_sleeve_{s}" in ex:
                kn, an, hp = J[f"knee{s}"], J[f"ankle{s}"], J[f"hip{s}"]
                a = kn + (hp - kn) * 0.12
                b = kn + (an - kn) * 0.3
                lm = lm0
                self.add(L.loft("kneesleeve", [a, kn, b], [(0, (0.068 * lm, 0.07 * lm, 0.066 * lm, 2)), (0.5, (0.062 * lm, 0.066 * lm, 0.058 * lm, 2)),
                                                           (1, (0.066 * lm, 0.06 * lm, 0.074 * lm, 2))], rings=8, seg=16, cap0=False, cap1=False,
                                material=self.m_trim), P_KNEE_L if s == "L" else P_KNEE_R)

    def numbers(self, grow=0.012, jersey=True, front=(0.715, 0.095), back=(0.705, 0.14), mat=None):
        P, H = self.P, self.H
        mat = mat or self.m_trim
        tpath, tk = self.torso_keys(grow=grow, front_grow=0.006, jersey=jersey)
        for front, zf, size in ([(True, front[0], front[1])] if front else []) + [(False, back[0], back[1])]:
            z = zf * H
            t = (z - 0.47 * H) / ((self.sz + 0.042) - 0.47 * H)
            rx, rf, rb, sq = L._lerp_keys(tk, t)
            cy = L._catmull(tpath, t).y
            cu = bpy.data.curves.new("num", 'FONT')
            cu.body = P["jersey_number"]
            cu.size = size
            cu.extrude = 0.0015
            cu.align_x = 'CENTER'
            cu.align_y = 'CENTER'
            ob = bpy.data.objects.new("num", cu)
            L.link(ob)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
            bpy.data.objects.remove(ob)
            bpy.data.curves.remove(cu)
            for v in me.vertices:
                x, yy = v.co.x, v.co.y
                u = min(abs(x) / rx, 0.98)
                if front:
                    depth = rf * (1 - u ** sq) ** (1 / sq) + 0.003 - v.co.z
                    v.co = Vector((x, cy - depth, z + yy))
                else:
                    depth = rb * (1 - u ** sq) ** (1 / sq) + 0.003 - v.co.z
                    v.co = Vector((-x, cy + depth, z + yy))
            n = bpy.data.objects.new("number", me)
            me.materials.append(mat)
            for p in me.polygons:
                p.use_smooth = False
            self.add(n, P_JERSEY)

    def shoe(self, s, spec, mats):
        P = self.P
        J = self.J
        k = SIDES[s]
        sc = P["shoe"]
        an = J[f"ankle{s}"]
        hy = an.y + 0.07 * sc
        ty = an.y - 0.205 * sc
        x = an.x + k * 0.004
        part = P_SHOE_L if s == "L" else P_SHOE_R
        style = spec["style"]
        m_sole, m_upper, m_collar, m_accent = mats["sole"], mats["upper"], mats["collar"], mats["accent"]
        sole = L.loft("sole", [Vector((x, hy, 0.02)), Vector((x, an.y - 0.05, 0.02)), Vector((x + k * 0.006, ty + 0.012, 0.022))],
                      [(0, (0.047 * sc, 0.02, 0.012, 5)), (0.55, (0.058 * sc, 0.02, 0.012, 5)), (1, (0.043 * sc, 0.018, 0.01, 4))],
                      rings=14, seg=16, material=m_sole)
        self.add(sole, part)
        upper = L.loft("upper", [Vector((x, hy - 0.004, 0.068)), Vector((x, an.y - 0.03, 0.07)), Vector((x + k * 0.004, an.y - 0.115 * sc, 0.048)),
                                 Vector((x + k * 0.006, ty + 0.022, 0.04))],
                       [(0, (0.045 * sc, 0.045, 0.052, 2.6)), (0.35, (0.05 * sc, 0.048, 0.048, 2.6)), (0.7, (0.051 * sc, 0.026, 0.03, 2.6)),
                        (1, (0.04 * sc, 0.018, 0.017, 2.4))], rings=16, seg=18, material=m_upper)
        self.add(upper, part)
        ch = {"low": 0.1, "mid": 0.13, "high": 0.165}[style]
        collar = L.loft("collar", [Vector((x, an.y + 0.012, 0.05)), Vector((x, an.y + 0.016, ch))],
                        [(0, (0.052 * sc, 0.05, 0.058, 2.4)), (1, (0.05 * sc, 0.046, 0.055, 2.4))], rings=6, seg=18, cap0=False, cap1=False,
                        material=m_collar)
        self.add(collar, part)
        rim = [Vector((x + 0.05 * sc * math.cos(a), an.y + 0.016 - (0.046 if math.sin(a) > 0 else 0.055) * math.sin(a), ch)) for a in [i / 18 * 2 * math.pi for i in range(19)]]
        self.add(L.tube_path("collarrim", rim, 0.008, seg=6, material=m_accent, cap=False), part)
        # punta de otro tono y relámpago lateral (diseño propio)
        self.add(L.ellipsoid("toecap", (x + k * 0.006, ty + 0.035, 0.035), (0.041 * sc, 0.03, 0.022), 14, 8, m_collar), part)
        for side in (1, -1):
            sx = x + side * 0.052 * sc
            bolt = [Vector((sx, hy + 0.0, 0.045)), Vector((sx + side * 0.002, an.y - 0.01, 0.085)), Vector((sx + side * 0.001, an.y - 0.035, 0.06)),
                    Vector((sx - side * 0.002, an.y - 0.1 * sc, 0.07))]
            self.add(L.tube_path("bolt", bolt, 0.0075, seg=5, material=m_accent), part)
        # cordones
        for i in range(4):
            y = an.y - 0.04 - i * 0.03 * sc
            z = 0.094 - i * 0.012
            self.add(L.box("lace", (x, y, z), (0.052 * sc, 0.008, 0.006), m_sole, rot=(-20, 0, 0)), part)

    # ------------------------------------------------------------------ montaje
    def build(self):
        L.reset_scene()
        L.clear_mat_cache()
        self.__init__(self.id)
        self.body()
        self.head()
        self.clothes()
        # una malla por grupo: cuerpo + cada variante de cada prenda (mismo esqueleto)
        meshes = {}
        for gname, objs in self.groups.items():
            if not objs:
                continue
            ob = L.join(f"{self.id}_{gname}", objs)
            L.link(ob)
            self.bake_colors(ob)
            meshes[gname] = ob
        body = meshes["body"]
        arm = L.build_armature(f"{self.id}_rig", self.bones())
        side_b = lambda s, names: [f"{side_name(s)}{n}" for n in names]
        part_bones = {
            P_TORSO: ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm",
                      "LeftUpperLeg", "RightUpperLeg"],
            P_JERSEY: ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm"],
            P_SHORTS: ["Hips", "Spine", "LeftUpperLeg", "RightUpperLeg"],
            P_HEAD: "Head",
            # cuerpo de la camiseta de manga corta: solo el tronco (si hereda del brazo, el bajo sube al levantarlo)
            P_TEE: ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder"],
            P_NECK: ["UpperChest", "Neck", "Head"],
        }
        for s in SIDES:
            o = s == "L"
            part_bones[P_ARM_L if o else P_ARM_R] = side_b(s, ["Shoulder", "UpperArm", "LowerArm", "Hand"]) + ["UpperChest"]
            part_bones[P_ARMTRIM_L if o else P_ARMTRIM_R] = side_b(s, ["Shoulder", "UpperArm"]) + ["UpperChest", "Chest"]
            part_bones[P_LEG_L if o else P_LEG_R] = ["Hips"] + side_b(s, ["UpperLeg", "LowerLeg", "Foot"])
            part_bones[P_SHORTLEG_L if o else P_SHORTLEG_R] = ["Hips"] + side_b(s, ["UpperLeg"])
            part_bones[P_KNEE_L if o else P_KNEE_R] = side_b(s, ["UpperLeg", "LowerLeg"])
            part_bones[P_WRIST_L if o else P_WRIST_R] = side_b(s, ["LowerArm"])
            part_bones[P_PALM_L if o else P_PALM_R] = side_b(s, ["Hand"])
            part_bones[P_FING_L if o else P_FING_R] = side_b(s, ["Hand", "Fingers1", "Fingers2"])
            part_bones[P_THUMB_L if o else P_THUMB_R] = side_b(s, ["Hand", "Thumb1", "Thumb2"])
            part_bones[P_SHOE_L if o else P_SHOE_R] = side_b(s, ["Foot", "Toes"])
            part_bones[P_SOCK_L if o else P_SOCK_R] = side_b(s, ["LowerLeg", "Foot"])
            part_bones[P_SLEEVE_L if o else P_SLEEVE_R] = side_b(s, ["Shoulder", "UpperArm"]) + ["UpperChest"]
            part_bones[P_LONGLEG_L if o else P_LONGLEG_R] = ["Hips"] + side_b(s, ["UpperLeg", "LowerLeg"])
        # el tronco ya no sigue al brazo o al muslo entero: sigue a su hueso de medio giro
        part_bones[P_TORSO] = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder",
                               "LeftUpperArmHalf", "RightUpperArmHalf", "LeftUpperLegHalf", "RightUpperLegHalf"]
        chains = {}
        for s in SIDES:
            n = side_name(s)
            pts = self.arm_geom(s)[0]
            s_sh, s_el, s_wr = L.arc_len(pts, 1), L.arc_len(pts, 2), L.arc_len(pts, 3)
            lm = self.P["limb"]
            tw0, tw1 = s_el + 0.06, s_wr - 0.035   # torsión repartida por el antebrazo
            chains[P_ARM_L if s == "L" else P_ARM_R] = (pts, [
                (s_sh, 0.06, f"{n}Shoulder", f"{n}UpperArmHalf", f"{n}UpperArm"),
                (s_el, 0.05 * lm, f"{n}UpperArm", f"{n}ElbowHalf", f"{n}LowerArm"),
                ((tw0 + tw1) / 2, (tw1 - tw0) / 2, f"{n}LowerArm", None, f"{n}ForeArmTwist"),
                (s_wr, 0.03, f"{n}ForeArmTwist", None, f"{n}Hand")])
            pts = self.leg_geom(s)[0]
            s_hp, s_kn, s_an = L.arc_len(pts, 1), L.arc_len(pts, 2), L.arc_len(pts, 3)
            chains[P_LEG_L if s == "L" else P_LEG_R] = (pts, [
                (s_hp, 0.075, "Hips", f"{n}UpperLegHalf", f"{n}UpperLeg"),
                (s_kn, 0.06 * lm, f"{n}UpperLeg", f"{n}KneeHalf", f"{n}LowerLeg"),
                (s_an - 0.02, 0.03, f"{n}LowerLeg", None, f"{n}Foot")])
        def custom(part, co):
            c = chains.get(part)
            return L.chain_weights(co, *c)[0] if c else None
        skin_parts = {P_TORSO, P_NECK, P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R}
        L.skin_by_parts(body, arm, part_bones, custom=custom)
        # la ropa: primero fuera de la piel (en reposo), luego con los pesos de la piel de debajo
        bvh = L.skin_bvh(body, {P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R})
        limb_cloth = {P_SLEEVE_L, P_SLEEVE_R, P_KNEE_L, P_KNEE_R, P_WRIST_L, P_WRIST_R, P_SOCK_L, P_SOCK_R,
                      P_ARM_L, P_ARM_R}
        cloth_parts = {P_JERSEY, P_SHORTS, P_ARMTRIM_L, P_ARMTRIM_R, P_SHORTLEG_L, P_SHORTLEG_R, P_KNEE_L, P_KNEE_R,
                       P_WRIST_L, P_WRIST_R, P_SOCK_L, P_SOCK_R, P_SLEEVE_L, P_SLEEVE_R, P_LONGLEG_L, P_LONGLEG_R, P_TEE}
        self.pushed = {}
        for gname, ob in meshes.items():
            if gname == "body":
                continue
            self.pushed[gname] = L.push_out(ob, bvh, 0.004, limb_cloth)
            # el bajo de la camiseta (alternativa) va con la cadera: al levantar los brazos no sube y no
            # deja a la vista la cintura del pantalón
            L.skin_by_parts(ob, arm, part_bones, custom=custom)
            L.transfer_weights(ob, body, cloth_parts, skin_parts, pin={P_TEE: (0.6 * self.H, 0.7 * self.H, "Hips")})
        self.body_ob, self.arm_ob = body, arm
        self.meshes = meshes
        events = anims.build_all(self, arm)
        self.bake_helpers(arm, events)
        return body, arm, events

    def bake_helpers(self, arm, events):
        """Rellena en cada animación los huesos auxiliares, fotograma a fotograma, a partir del giro local
        de su hueso de referencia (mismo eje en reposo): mitad del giro, o mitad de la torsión."""
        from mathutils import Quaternion
        sc = bpy.context.scene
        ad = arm.animation_data
        for name in events:
            act = bpy.data.actions.get(name)
            if act is None:
                continue
            ad.action = act
            f0, f1 = int(act.frame_range[0]), int(math.ceil(act.frame_range[1]))
            for f in range(f0, f1 + 1):
                sc.frame_set(f)
                for s in SIDES:
                    n = side_name(s)
                    for hb, src, mode in self.HELPERS:
                        q = arm.pose.bones[f"{n}{src}"].rotation_quaternion.normalized()
                        if mode == "twist":   # componente de giro alrededor del eje del hueso (Y)
                            q = Quaternion((q.w, 0.0, q.y, 0.0))
                            q = q.normalized() if q.magnitude > 1e-6 else Quaternion()
                        if q.w < 0:
                            q = -q
                        pb = arm.pose.bones[f"{n}{hb}"]
                        pb.rotation_quaternion = Quaternion().slerp(q, 0.5)
                        pb.keyframe_insert("rotation_quaternion", frame=f)
        ad.action = None

    def bake_colors(self, ob):
        """Pasa el color de cada material al color de vértice (alfa = marca de equipo) y deja un único
        material: un personaje = una llamada de dibujo."""
        me = ob.data
        attr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
        cols = [0.0] * (len(me.vertices) * 4)
        for p in me.polygons:
            m = me.materials[p.material_index]
            r, g, b = L.srgb(m["rgb"])
            a = m.get("team", 1.0)
            for vi in p.vertices:
                cols[vi * 4:vi * 4 + 4] = [r, g, b, a]
        attr.data.foreach_set("color", cols)
        me.color_attributes.active_color = attr
        cm = bpy.data.materials.new("cr_character")
        cm.use_nodes = True
        nt = cm.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        at = nt.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "Col"
        nt.links.new(at.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.6
        me.materials.clear()
        me.materials.append(cm)
        for p in me.polygons:
            p.material_index = 0


class _Rand:
    def __init__(self, seed):
        self.s = seed or 1

    def f(self):
        self.s = (self.s * 1103515245 + 12345) & 0x7fffffff
        return self.s / 0x7fffffff


def export(cid):
    b = Builder(cid)
    body, arm, events = b.build()
    os.makedirs(OUT_BLEND, exist_ok=True)
    os.makedirs(OUT_GLB, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_BLEND, f"{cid}.blend"))
    for o in bpy.context.scene.objects:
        o.select_set(o == arm or o in b.meshes.values())
    bpy.context.view_layer.objects.active = arm
    arm.animation_data.action = None
    L.Poser(arm).clear()
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT_GLB, f"{cid}.glb"), export_format='GLB', use_selection=True,
        export_animation_mode='ACTIONS', export_anim_single_armature=True, export_force_sampling=True,
        export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_yup=True,
        export_skins=True, export_def_bones=False, export_optimize_animation_size=False,
    )
    base_tris = L.tri_count(body) + sum(L.tri_count(b.meshes[f"{sl}_base"]) for sl in SLOTS if f"{sl}_base" in b.meshes)
    info = dict(tris=base_tris, verts=len(body.data.vertices), bones=len(arm.data.bones), height=b.H,
                parts={k: L.tri_count(o) for k, o in b.meshes.items()})
    ev_path = os.path.join(OUT_GLB, "anim_events.json")
    allev = {}
    if os.path.exists(ev_path):
        allev = json.load(open(ev_path))
    allev[cid] = dict(info=info, anims=events)
    json.dump(allev, open(ev_path, "w"), indent=1, sort_keys=True)
    print(f"[{cid}] tris={info['tris']} verts={info['verts']} bones={info['bones']} anims={len(events)}")
    return b


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if not a.startswith("-")] or list(CHARACTERS)
    for cid in ids:
        export(cid)
