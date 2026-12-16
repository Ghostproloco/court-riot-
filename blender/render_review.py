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
         ("rebound", 14), ("steal", 6), ("crossover", 4), ("celebrate", 14), ("brake", 4), ("shoot", 30),
         ("spin", 3), ("spin", 7), ("spin", 11), ("screen", 0), ("screen_hit", 3), ("post", 0),
         ("post", 12), ("hook", 5), ("hook", 8), ("hook", 14), ("hook", 19), ("hook", 24)]

BALL_R = 0.12

# --ropa=alt|base: revisión de deformación del vestuario (v0.4) en las poses más exigentes
CLOTH_POSES = [("idle", 0), ("run", 4), ("run_ball", 12), ("defense", 5), ("shoot", 7), ("shoot", 15), ("shoot", 17),
               ("layup", 13), ("dunk", 8), ("dunk", 17), ("dunk", 22), ("crossover", 4), ("rebound", 14), ("post", 12),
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
    ball = L.ellipsoid("ball", (0, 0, 0), (BALL_R, BALL_R, BALL_R), 24, 14, L.mat("ballm", "#e0661c", 0.6))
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
    """Misma regla que el juego (game/scripts/ball/ball_attach.gd)."""
    e = ev.get(anim, {})
    two = e.get("two_hand_until")
    t = frame / 30
    if anim in ("idle", "run", "walk", "defense", "block", "steal", "brake", "celebrate", "screen", "screen_hit"):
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
    hand = e.get("hand", "R")
    if anim.startswith("crossover"):
        hand = e.get("hand_from", "R") if t < e["events"]["switch"] else ("L" if e.get("hand_from", "R") == "R" else "R")
    c, nv = palm(arm, hand)
    if anim.startswith(("idle_ball", "run_ball", "post")) or anim.startswith("crossover"):
        ph = (t % e["length"]) / e["length"]
        hh = c.z - BALL_R
        z = BALL_R + hh * ((ph - 0.5) / 0.5) ** 2
        if anim.startswith("crossover"):
            z = BALL_R + hh * abs(math.cos(math.pi * t / e["length"]))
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
