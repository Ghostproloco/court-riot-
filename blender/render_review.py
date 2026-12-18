"""COURT RIOT · imágenes de revisión de un personaje (Cycles CPU, sin pantalla).

Uso: bpyenv/bin/python blender/render_review.py kai [--poses] [--views] [--new]
Genera blender/review/<id>_views.png (frente, 3/4, perfil, espalda), <id>_face.png y <id>_poses.png
(fotogramas clave de las animaciones con un balón colocado donde lo pondrá el juego).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Vector, Matrix
from PIL import Image, ImageDraw

import crlib as L

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
REV = os.path.join(ROOT, "blender", "review")
TMP = os.path.join(REV, "_tmp")

POSES = [("idle", 0), ("idle_ball", 0), ("idle_ball", 10), ("run", 4), ("run_ball", 12), ("walk", 8),
         ("defense", 5), ("shoot", 7), ("shoot", 15), ("shoot", 17), ("layup", 13), ("dunk", 8),
         ("dunk", 17), ("dunk", 22), ("dunk", 27), ("pass", 5), ("catch", 2), ("block", 12),
         ("rebound", 14), ("steal", 6), ("crossover", 7), ("celebrate", 14), ("brake", 4), ("shoot", 30),
         ("spin", 3), ("spin", 7), ("spin", 11), ("screen", 0), ("screen_hit", 3), ("post", 0),
         ("post", 12), ("hook", 5), ("hook", 8), ("hook", 14), ("hook", 19), ("hook", 24)]

BALL_R = 0.12

# --regates: los seis regates (v0.5), fotogramas de salida, suelo, recogida y final, más el desequilibrio
DRIB_POSES = [("crossover", 3), ("crossover", 5), ("crossover", 7), ("crossover", 10),
              ("legs", 4), ("legs", 6), ("legs", 8), ("legs", 11),
              ("behind", 4), ("behind", 7), ("behind", 9), ("behind", 12),
              ("hesi", 3), ("hesi", 6), ("hesi", 9), ("hesi", 12),
              ("spin", 3), ("spin", 7), ("spin", 11), ("spin", 15),
              ("retreat", 2), ("retreat", 4), ("retreat", 9), ("retreat", 12),
              ("inout", 3), ("inout", 6), ("inout", 9), ("inout", 12),
              ("crossover_L", 7), ("legs_L", 8), ("stumble", 4), ("stumble", 9)]

# --detalle: primeros planos de articulaciones (codo, rodilla, mano, hombro) en poses dobladas (entrega 2)
DETAIL_SHOTS = [  # (animación, fotograma, hueso a encuadrar, ángulo de cámara, distancia)
    ("shoot", 7, "RightLowerArm", 60, 1.1), ("shoot", 7, "RightLowerArm", -30, 1.1),
    ("idle_ball", 0, "RightLowerArm", 70, 1.1), ("pass", 5, "LeftLowerArm", -40, 1.1),
    ("crossover", 4, "LeftLowerArm", -20, 1.2), ("dunk", 8, "RightLowerArm", 40, 1.2),
    ("shoot", 15, "RightUpperArm", 70, 1.2), ("block", 12, "LeftUpperArm", -60, 1.3),
    ("defense", 5, "RightLowerLeg", 50, 1.4), ("run", 4, "LeftLowerLeg", 90, 1.4),
    ("idle_ball", 0, "RightHand", 40, 0.6), ("catch", 2, "LeftHand", -20, 0.7)]

# --manos: primeros planos de las manos (v0.12, dedos separados) en poses con la mano abierta, cerrada y botando
HAND_SHOTS = [("idle", 0, "RightHand", 60, 0.45), ("idle", 0, "RightHand", -110, 0.45),
              ("idle_ball", 0, "RightHand", 50, 0.5), ("idle_ball", 4, "RightHand", 90, 0.5),
              ("catch", 2, "LeftHand", -30, 0.55), ("catch", 2, "RightHand", 30, 0.55),
              ("celebrate", 14, "RightHand", 40, 0.5), ("shoot", 15, "RightHand", 60, 0.55),
              ("dunk", 8, "RightHand", 40, 0.6), ("defense", 5, "LeftHand", -40, 0.5),
              ("run", 4, "RightHand", 90, 0.5), ("pass", 5, "RightHand", 40, 0.55)]

# --ropa=alt|base: revisión de deformación del vestuario (v0.4) en las poses más exigentes
CLOTH_POSES = [("idle", 0), ("run", 4), ("run_ball", 12), ("defense", 5), ("shoot", 7), ("shoot", 15), ("shoot", 17),
               ("layup", 13), ("dunk", 8), ("dunk", 17), ("dunk", 22), ("crossover", 7), ("rebound", 14), ("post", 12),
               ("spin", 7), ("hook", 14), ("block", 12), ("celebrate", 14)]


def setup(cid):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT, "blender", "out", f"{cid}.blend"))
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'AgX'
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.11, 0.12, 0.14, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN'))
    sun.data.energy = 3.2
    sun.data.color = (1.0, 0.86, 0.72)
    sun.rotation_euler = (math.radians(50), math.radians(-20), math.radians(-35))
    L.link(sun)
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", 'SUN'))
    rim.data.energy = 2.0
    rim.data.color = (0.5, 0.85, 1.0)
    rim.rotation_euler = (math.radians(70), 0, math.radians(160))
    L.link(rim)
    floor = L.box("floor", (0, 0, -0.01), (8, 8, 0.02), L.mat("floor", "#2a2c31", 0.9))
    L.link(floor)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    L.link(cam)
    sc.camera = cam
    ball = L.ellipsoid("ball", (0, 0, 0), (BALL_R, BALL_R, BALL_R), 24, 14, L.mat("ballm", "#2f6bff", 0.6))
    L.link(ball)
    arm = [o for o in sc.objects if o.type == 'ARMATURE'][0]
    # colores de equipo por defecto (naranja / asfalto), como hace el shader del juego
    for o in sc.objects:
        if o.type == 'MESH' and "Col" in o.data.color_attributes:
            at = o.data.color_attributes["Col"]
            for c in at.data:
                r, g, b, a = c.color
                if a < 0.25:
                    c.color = (*L.srgb("#ff6a1a"), 1)
                elif a < 0.75:
                    c.color = (*L.srgb("#1d1f24"), 1)
    return sc, cam, arm, ball


def look(cam, pos, target, lens=50):
    cam.location = Vector(pos)
    d = Vector(target) - Vector(pos)
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = lens


def palm(arm, side):
    n = "Left" if side == "L" else "Right"
    pb = arm.pose.bones
    h = arm.matrix_world @ pb[f"{n}Hand"].head
    f1 = arm.matrix_world @ pb[f"{n}Fingers1"].head
    f2 = arm.matrix_world @ pb[f"{n}Fingers2"].head
    d = (f1 - h).normalized()
    nv = (f2 - f1) - d * (f2 - f1).dot(d)
    nv = nv.normalized()
    c = h.lerp(f1, 0.6)
    return c, nv


def ball_pos(arm, anim, frame, ev):
    """Misma regla que el juego (game/scripts/player/player_visual.gd, ball_visual)."""
    e = ev.get(anim, {})
    two = e.get("two_hand_until")
    t = frame / 30
    if anim in ("idle", "run", "walk", "defense", "block", "steal", "brake", "celebrate", "screen", "screen_hit") \
            or anim.startswith("stumble"):
        return None
    if two and t <= e["events"].get(two, 99):
        a, na = palm(arm, "L")
        b, nb = palm(arm, "R")
        return (a + b) / 2
    if anim == "catch":
        a, _ = palm(arm, "L"); b, _ = palm(arm, "R")
        return (a + b) / 2
    if anim == "rebound":
        if t < e["events"]["grab"]:
            return None
        a, _ = palm(arm, "L"); b, _ = palm(arm, "R")
        return (a + b) / 2
    if e.get("ball"):
        # regates: tramos libres del balón (sale de una mano, bota en un punto del suelo, llega a otra)
        hand = e.get("hand_from", "R")
        for b in e["ball"]:
            if t < b["rel"]:
                hand = b["from"]
                break
            fl = Vector((b["pt"][0], b["pt"][1], BALL_R))
            if t < b["floor"]:
                cur = bpy.context.scene.frame_current
                bpy.context.scene.frame_set(round(b["rel"] * 30))
                bpy.context.view_layer.update()
                c0, n0 = palm(arm, b["from"])
                p0 = c0 + n0 * (BALL_R + 0.012)
                bpy.context.scene.frame_set(cur)
                bpy.context.view_layer.update()
                u = (t - b["rel"]) / max(b["floor"] - b["rel"], 1e-6)
                return p0.lerp(fl, u * u * 0.15 + u * 0.85)    # igual que el juego
            if t < b["catch"]:
                c1, n1 = palm(arm, b["to"])
                u = (t - b["floor"]) / max(b["catch"] - b["floor"], 1e-6)
                return fl.lerp(c1 + n1 * (BALL_R + 0.012), u)
            hand = b["to"]
        c, nv = palm(arm, hand)
        return c + nv * (BALL_R + 0.012)
    hand = e.get("hand", "R")
    c, nv = palm(arm, hand)
    if anim.startswith(("idle_ball", "run_ball", "post")):
        ph = (t % e["length"]) / e["length"]
        hh = c.z - BALL_R
        z = BALL_R + hh * ((ph - 0.5) / 0.5) ** 2
        return Vector((c.x + nv.x * 0.05, c.y + nv.y * 0.05, z))
    return c + nv * (BALL_R + 0.012)


def render(sc, path, w, h):
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    cid = sys.argv[1]
    import json
    ev = json.load(open(os.path.join(ROOT, "game", "assets", "characters", "anim_events.json")))[cid]["anims"]
    os.makedirs(TMP, exist_ok=True)
    sc, cam, arm, ball = setup(cid)
    H = arm.dimensions.z if arm.dimensions.z > 1 else 1.9
    H = max(o.dimensions.z for o in sc.objects if o.type == 'MESH' and o.name.endswith("_body"))
    outfit = "base"
    for a in sys.argv:
        if a.startswith("--ropa="):
            outfit = a.split("=")[1]
    for o in sc.objects:   # solo una variante de cada prenda a la vista
        if o.type == 'MESH' and o.name.startswith(cid + "_") and o.name.endswith(("_base", "_alt")):
            o.hide_render = not o.name.endswith("_" + outfit)
    if any(a.startswith("--ropa=") for a in sys.argv):
        tiles, labels = [], []
        for i, ang in enumerate((0, 140)):
            a = math.radians(ang)
            look(cam, (math.sin(a) * 5.2, -math.cos(a) * 5.2, H * 0.55), (0, 0, H * 0.5), 85)
            p = os.path.join(TMP, f"rv{i}.png")
            render(sc, p, 300, 400)
            tiles.append(p)
            labels.append("frente" if ang == 0 else "espalda")
        for anim, fr in CLOTH_POSES:
            arm.animation_data.action = bpy.data.actions[anim]
            sc.frame_set(fr)
            bpy.context.view_layer.update()
            bp = ball_pos(arm, anim, fr, ev)
            ball.location = bp if bp is not None else Vector((0, 0, -50))
            a = math.radians(32)
            look(cam, (math.sin(a) * 5.6, -math.cos(a) * 5.6, H * 0.62), (0, 0, H * 0.58), 62)
            p = os.path.join(TMP, f"r_{anim}_{fr}.png")
            render(sc, p, 300, 400)
            tiles.append(p)
            labels.append(f"{anim} {fr}")
        grid(tiles, os.path.join(REV, f"{cid}_ropa_{outfit}.png"), 5, f"{cid.upper()} · vestuario {outfit}", labels)
        return
    tiles = []
    arm.animation_data.action = bpy.data.actions["idle"]
    sc.frame_set(0)
    if "--views" in sys.argv or len(sys.argv) == 2:
        for i, ang in enumerate((0, 35, 90, 180)):
            a = math.radians(ang)
            look(cam, (math.sin(a) * 5.2, -math.cos(a) * 5.2, H * 0.55), (0, 0, H * 0.5), 85)
            p = os.path.join(TMP, f"v{i}.png")
            render(sc, p, 360, 560)
            tiles.append(p)
        grid(tiles, os.path.join(REV, f"{cid}_views.png"), 4, f"{cid.upper()} · vistas")
        look(cam, (0.35, -1.05, H - 0.1), (0, 0, H - 0.12), 70)
        render(sc, os.path.join(REV, f"{cid}_face.png"), 520, 520)
    if "--regates" in sys.argv:
        tiles, labels = [], []
        for anim, fr in DRIB_POSES:
            arm.animation_data.action = bpy.data.actions[anim]
            sc.frame_set(fr)
            bpy.context.view_layer.update()
            bp = ball_pos(arm, anim, fr, ev)
            ball.location = bp if bp is not None else Vector((0, 0, -50))
            a = math.radians(40)     # 3/4 de frente y algo alta: se ve por dónde pasa el balón
            look(cam, (math.sin(a) * 5.4, -math.cos(a) * 5.4, H * 0.8), (0, 0, H * 0.42), 58)
            p = os.path.join(TMP, f"d_{anim}_{fr}.png")
            render(sc, p, 300, 400)
            tiles.append(p)
            labels.append(f"{anim} {fr}")
        grid(tiles, os.path.join(REV, f"{cid}_regates.png"), 4, f"{cid.upper()} · regates (v0.5)", labels)
        return
    if "--detalle" in sys.argv or "--manos" in sys.argv:
        tiles, labels = [], []
        for anim, fr, bone, ang, dist in (HAND_SHOTS if "--manos" in sys.argv else DETAIL_SHOTS):
            arm.animation_data.action = bpy.data.actions[anim]
            sc.frame_set(fr)
            bpy.context.view_layer.update()
            bp = ball_pos(arm, anim, fr, ev)
            ball.location = bp if bp is not None else Vector((0, 0, -50))
            tgt = arm.matrix_world @ arm.pose.bones[bone].head
            a = math.radians(ang)
            look(cam, (tgt.x + math.sin(a) * dist, tgt.y - math.cos(a) * dist, tgt.z + 0.12), tgt, 50)
            p = os.path.join(TMP, f"x_{anim}_{fr}_{bone}.png")
            render(sc, p, 300, 300)
            tiles.append(p)
            labels.append(f"{anim} {fr} · {bone}")
        tag = next((a.split("=")[1] for a in sys.argv if a.startswith("--tag=")), "")
        kind = "manos" if "--manos" in sys.argv else "detalle"
        grid(tiles, os.path.join(REV, f"{cid}_{kind}{tag}.png"), 6, f"{cid.upper()} · {kind}", labels)
        return
    if "--celebra" in sys.argv:      # (v0.22) celebraciones nuevas
        tiles, labels = [], []
        for anim, fr in [("cel_flex", 15), ("cel_flex", 27), ("cel_shh", 20), ("cel_shh", 30), ("cel_chest", 12), ("cel_chest", 32)]:
            arm.animation_data.action = bpy.data.actions[anim]
            sc.frame_set(fr)
            bpy.context.view_layer.update()
            ball.location = Vector((0, 0, -50))
            a = math.radians(20)
            look(cam, (math.sin(a) * 5.0, -math.cos(a) * 5.0, H * 0.7), (0, 0, H * 0.62), 50)
            pth = os.path.join(TMP, f"c_{anim}_{fr}.png")
            render(sc, pth, 300, 400)
            tiles.append(pth)
            labels.append(f"{anim} {fr}")
        grid(tiles, os.path.join(REV, f"{cid}_celebraciones.png"), 6, f"{cid.upper()} · celebraciones (v0.22)", labels)
        return
    new_only = "--new" in sys.argv   # solo los movimientos propios de v0.3 (giro, pantalla, espaldas, gancho)
    if "--poses" in sys.argv or new_only or len(sys.argv) == 2:
        tiles = []
        labels = []
        sel = [x for x in POSES if x[0].split("_")[0] in ("spin", "screen", "post", "hook")] if new_only else POSES
        for anim, fr in sel:
            arm.animation_data.action = bpy.data.actions[anim]
            sc.frame_set(fr)
            bpy.context.view_layer.update()
            bp = ball_pos(arm, anim, fr, ev)
            ball.location = bp if bp is not None else Vector((0, 0, -50))
            a = math.radians(32)
            look(cam, (math.sin(a) * 5.6, -math.cos(a) * 5.6, H * 0.62), (0, 0, H * 0.58), 62)
            p = os.path.join(TMP, f"p_{anim}_{fr}.png")
            render(sc, p, 300, 400)
            tiles.append(p)
            labels.append(f"{anim} {fr}")
        out = f"{cid}_moves.png" if new_only else f"{cid}_poses.png"
        grid(tiles, os.path.join(REV, out), 6, f"{cid.upper()} · poses clave", labels)


def grid(paths, out, cols, title, labels=None):
    ims = [Image.open(p).convert("RGB") for p in paths]
    w, h = ims[0].size
    rows = (len(ims) + cols - 1) // cols
    G = Image.new("RGB", (w * cols, h * rows + 28), (20, 21, 24))
    d = ImageDraw.Draw(G)
    d.text((8, 8), title, fill=(242, 237, 228))
    for i, im in enumerate(ims):
        x, y = (i % cols) * w, (i // cols) * h + 28
        G.paste(im, (x, y))
        if labels:
            d.text((x + 6, y + 4), labels[i], fill=(255, 140, 60))
    G.save(out)
    print("->", out)


if __name__ == "__main__":
    main()
