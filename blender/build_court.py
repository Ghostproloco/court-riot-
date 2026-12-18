"""COURT RIOT · cancha urbana al atardecer (Block 7).

Uso: bpyenv/bin/python blender/build_court.py
Salida: blender/out/court_block7.blend, game/assets/court/court_block7.glb, game/data/court.json

Coordenadas Blender: aro en (0, 0, 3.05); línea de fondo en y = +1.575; la pista va hacia -Y.
En Godot (Y arriba): z_godot = -y_blender, así que la cámara mira desde +Z hacia la canasta.
La decoración queda fuera del espacio jugable; las colisiones NO salen de esta malla: están en court.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

import crlib as L

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TEX = os.path.join(ROOT, "game", "assets", "court", "tex")

RIM_H = 3.05
RIM_R = 0.229
BASE_Y = 1.575
COURT_W, COURT_L = 15.0, 14.0
BOARD = dict(w=1.8, h=1.05, t=0.05, bottom=2.9, face_y=0.375)

OBJS = []


def img(name):
    return bpy.data.images.load(os.path.join(TEX, name + ".png"), check_existing=True)


def tex_mat(name, image, rough=0.8, emit=False, alpha=False, color=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img(image)
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    if emit:
        nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 1.0
    if alpha:
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = 'ROUND'
        nt.links.new(t.outputs["Alpha"], r.inputs[0])
        nt.links.new(r.outputs[0], b.inputs["Alpha"])
    return m


def add(ob):
    L.link(ob)
    OBJS.append(ob)
    return ob


def quad(name, corners, uvs, material):
    """Cuadrilátero con UV. corners: 4 puntos (en orden), uvs: 4 pares."""
    bm = bmesh.new()
    vs = [bm.verts.new(c) for c in corners]
    f = bm.faces.new(vs)
    uv = bm.loops.layers.uv.new("UVMap")
    for loop, u in zip(f.loops, uvs):
        loop[uv].uv = u
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material)
    return add(bpy.data.objects.new(name, me))


def wall(name, a, b, z0, z1, material, tile=None, flip=False):
    """Pared vertical entre a y b (x,y). tile: metros por repetición de textura (None = estirar)."""
    a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
    ln = (b - a).length
    hu = ln / tile[0] if tile else 1
    hv = (z1 - z0) / tile[1] if tile else 1
    c = [Vector((a.x, a.y, z0)), Vector((b.x, b.y, z0)), Vector((b.x, b.y, z1)), Vector((a.x, a.y, z1))]
    uv = [(0, 0), (hu, 0), (hu, hv), (0, hv)]
    if flip:
        c = [c[1], c[0], c[3], c[2]]
        uv = [uv[1], uv[0], uv[3], uv[2]]
    return quad(name, c, uv, material)


def building(name, x0, y0, x1, y1, h, mat_wall, mat_win, roof):
    """Edificio de fondo: caja con ventanas por fachada y remate."""
    for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        wall(name + "_f", (ax, ay), (bx, by), 0, h, mat_win, tile=(4.0, 4.0))
    add(L.box(name + "_roof", ((x0 + x1) / 2, (y0 + y1) / 2, h + 0.3), (abs(x1 - x0) + 0.4, abs(y1 - y0) + 0.4, 0.6), roof))
    add(L.box(name + "_base", ((x0 + x1) / 2, (y0 + y1) / 2, 0.6), (abs(x1 - x0) + 0.1, abs(y1 - y0) + 0.1, 1.2), mat_wall))


DECO = ("bld_", "tank", "billboard", "light_", "tree_")


def merge_static():
    groups = {}
    for o in list(bpy.context.scene.objects):
        if o.type != 'MESH' or o.name.startswith("crowd"):
            continue
        mats = tuple(sorted(m.name for m in o.data.materials if m))
        deco = o.name.startswith(DECO)
        groups.setdefault((mats, deco), []).append(o)
    before = sum(1 for o in bpy.context.scene.objects if o.type == 'MESH')
    for (mats, deco), obs in groups.items():
        if len(obs) < 2:
            continue
        name = ("deco_" if deco else "static_") + "_".join(mats)[:40]
        L.link(L.join(name, obs))
    after = sum(1 for o in bpy.context.scene.objects if o.type == 'MESH')
    print(f"[cancha] piezas: {before} -> {after}")


def cyl(name, p0, p1, r, seg, material):
    return add(L.loft(name, [Vector(p0), Vector(p1)], [(0, (r, r, r, 2)), (1, (r, r, r, 2))], rings=2, seg=seg, material=material))


def decor_block7(M, FX, FBACK, FNEAR, FH):
    # muro de grafiti y edificios -----------------------------------------------------
    wall("graffiti_wall", (-8, 7.0), (8, 7.0), 0, 8, M["graf"], flip=True)
    add(L.box("wall_cap", (0, 7.2, 8.1), (16.4, 0.5, 0.25), M["concrete2"]))
    building("bld_back_l", -26, 9, -9, 18, 16, M["concrete"], M["win"], M["roof"])
    building("bld_back_r", 9, 9, 24, 20, 22, M["concrete"], M["win"], M["roof"])
    building("bld_back_c", -8, 9, 8, 16, 12, M["concrete2"], M["win"], M["roof"])
    building("bld_left", -30, -22, -15, 6, 14, M["concrete2"], M["win"], M["roof"])
    building("bld_right", 15, -26, 28, 6, 18, M["concrete"], M["win"], M["roof"])
    # depósito de agua sobre el edificio derecho (silueta reconocible)
    cyl("tank", (17, 12, 22.6), (17, 12, 25.2), 1.6, 14, L.mat("tank", "#6b4a33", 0.85))
    add(L.loft("tank_roof", [Vector((17, 12, 25.2)), Vector((17, 12, 26.4))], [(0, (1.75, 1.75, 1.75, 2)), (1, (0.05, 0.05, 0.05, 2))],
               rings=2, seg=14, material=M["roof"]))
    for dx in (-1, 1):
        for dy in (-1, 1):
            cyl("tank_leg", (17 + dx * 1.1, 12 + dy * 1.1, 22), (17 + dx * 1.1, 12 + dy * 1.1, 22.6), 0.08, 6, M["metal"])
    # carteles
    for (name, m, cx, cy, rotz) in (("billboard_soda", M["soda"], -14.95, -6.0, 90), ("billboard_league", M["league"], 14.95, -8.0, -90)):
        w, h, z0 = 6.0, 3.0, 6.5
        c = Vector((cx, cy, 0))
        d = Vector((0, 1, 0)) if rotz == 90 else Vector((0, -1, 0))
        a = c - d * w / 2
        b = c + d * w / 2
        wall(name, (a.x, a.y), (b.x, b.y), z0, z0 + h, m, flip=(rotz == 90))
        add(L.box(name + "_frame", (cx + (0.06 if rotz == 90 else -0.06), cy, z0 + h / 2), (0.1, w + 0.2, h + 0.2), M["frame"]))



def tower(name, x0, y0, x1, y1, z0, z1, face, roof, tile):
    """Torre de fondo: cuatro fachadas con textura repetida y tapa."""
    for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        wall(name + "_f", (ax, ay), (bx, by), z0, z1, face, tile=tile)
    add(L.box(name + "_roof", ((x0 + x1) / 2, (y0 + y1) / 2, z1 + 0.25), (abs(x1 - x0) + 0.3, abs(y1 - y0) + 0.3, 0.5), roof))


CONT = (6.06, 2.44, 2.59)


def container(name, x, y, z0, along_x, face, body, both=True):
    """Contenedor marítimo de 20 pies: cuerpo liso y laterales largos con textura (el que mira a la cancha)."""
    L_, W_, H_ = CONT
    if along_x:
        add(L.box(name, (x, y, z0 + H_ / 2), (L_ - 0.02, W_ - 0.02, H_ - 0.02), body))
        wall(name + "_side", (x - L_ / 2, y - W_ / 2), (x + L_ / 2, y - W_ / 2), z0, z0 + H_, face, flip=True)
        if both:
            wall(name + "_side", (x - L_ / 2, y + W_ / 2), (x + L_ / 2, y + W_ / 2), z0, z0 + H_, face)
    else:
        add(L.box(name, (x, y, z0 + H_ / 2), (W_ - 0.02, L_ - 0.02, H_ - 0.02), body))
        side = -1 if x > 0 else 1
        xf = x + side * W_ / 2
        a, b = ((xf, y + L_ / 2), (xf, y - L_ / 2)) if x > 0 else ((xf, y - L_ / 2), (xf, y + L_ / 2))
        wall(name + "_side", a, b, z0, z0 + H_, face)


def sign(name, m, frame, a, b, z0, z1, back):
    """Cartel plano entre a y b (x, y), con «a» a la izquierda de quien lo mira; back: hacia dónde va el marco."""
    wall(name, a, b, z0, z1, m)
    (ax, ay), (bx, by) = a, b
    sx = max(abs(bx - ax), 0.1) + 0.2
    sy = max(abs(by - ay), 0.1) + 0.2
    add(L.box(name + "_frame", ((ax + bx) / 2 + back[0] * 0.07, (ay + by) / 2 + back[1] * 0.07, (z0 + z1) / 2), (sx, sy, z1 - z0 + 0.2), frame))


def string_lights(name, pts, sag, bulb, cable, every=0.9):
    """Guirnalda de bombillas entre postes: catenaria simple y bombillas emisivas."""
    for (a, b) in zip(pts[:-1], pts[1:]):
        a, b = Vector(a), Vector(b)
        n = max(2, int((b - a).length / every))
        path = []
        for i in range(n + 1):
            t = i / n
            p = a.lerp(b, t)
            p.z -= sag * 4 * t * (1 - t)
            path.append(p)
            if 0 < i < n:
                add(L.ellipsoid("lamp_bulb", (p.x, p.y, p.z - 0.09), (0.07, 0.07, 0.09), 6, 4, bulb))
        add(L.tube_path(name, path, 0.012, seg=4, material=cable, cap=False))


def decor_pier9(M, FX, FBACK, FNEAR, FH):
    """PIER 9: muelle de carga de noche. Contenedores detrás de la canasta, grúa, agua a la izquierda
    con la ciudad al otro lado, guirnaldas sobre la valla y rótulos de neón."""
    faces = [tex_mat("cont_%d" % i, "cont_%d" % i, 0.7) for i in range(5)]
    bodies = [L.mat("cont_body_%d" % i, c, 0.7, 0.2) for i, c in enumerate(("#8a2e24", "#1e5a8a", "#22603e", "#a8721c", "#55565c"))]
    k = 0
    # muro de contenedores detrás de la canasta (tres alturas, hueco arriba en el centro para el rótulo)
    for row in range(3):
        for i, x in enumerate((-15.5, -9.3, -3.1, 3.1, 9.3, 15.5)):
            if row == 2 and abs(x) < 4:
                continue
            if row == 2 and abs(x) > 15:
                continue
            c = (i * 2 + row * 3) % 5
            container("bld_cont", x, 9.6, row * CONT[2], True, faces[c], bodies[c], both=False)
            k += 1
    m_neon = tex_mat("ad_neon_pier9", "neon_pier9", 0.5, emit=True)
    sign("billboard_neon", m_neon, M["frame"], (-3.6, 8.2), (3.6, 8.2), 5.4, 9.0, (0, 1))
    for x in (-2.8, 2.8):
        add(L.box("billboard_post", (x, 8.4, 5.3), (0.12, 0.12, 0.2), M["metal"]))
    # contenedores a la derecha (de lado) y el puesto de fideos
    for row in range(2):
        for j, y in enumerate((-1.0, -7.2, -13.4, -19.6)):
            if row == 1 and j == 3:
                continue
            c = (j + row * 2 + 1) % 5
            container("bld_cont", 18.6, y, row * CONT[2], False, faces[c], bodies[c])
    m_noodle = tex_mat("ad_neon_noodle", "neon_noodle", 0.5, emit=True)
    sign("billboard_noodle", m_noodle, M["frame"], (17.3, -3.2), (17.3, -8.2), 5.5, 8.0, (1, 0))
    # borde del muelle, bolardos y agua
    m_edge = L.mat("dock_edge", "#4a4b50", 0.9)
    wall("ground_edge", (-17, 30), (-17, -50), -1.6, 0.0, m_edge)
    m_yellow = L.mat("bollard", "#e0b020", 0.6, 0.3)
    for y in range(-40, 27, 7):
        cyl("bollard", (-16.4, y, 0), (-16.4, y, 0.6), 0.2, 8, m_yellow)
    m_water = tex_mat("water", "water", 0.15, emit=True)
    quad("ground_water", [(-160, 140, -0.9), (-17, 140, -0.9), (-17, -60, -0.9), (-160, -60, -0.9)],
         [(0, 200 / 20), (143 / 20, 200 / 20), (143 / 20, 0), (0, 0)], m_water)
    # la ciudad al otro lado del agua (solo siluetas con ventanas)
    rnd = random.Random(19)
    y = -40
    while y < 110:
        w = rnd.uniform(8, 16)
        x0 = rnd.uniform(-125, -95)
        h = rnd.uniform(12, 46)
        tower("bld_far", x0, y, x0 + rnd.uniform(10, 18), y + w, -1.0, h, M["win"], M["roof"], (4.0, 4.0))
        y += w + rnd.uniform(1, 6)
    # grúa pórtico (silueta amarilla) detrás a la izquierda, con el brazo sobre el agua
    m_crane = L.mat("crane", "#d99a1c", 0.6, 0.3)
    for (x, yy) in ((-24, 14), (-14, 14), (-24, 22), (-14, 22)):
        add(L.box("bld_crane_leg", (x, yy, 11), (0.9, 0.9, 22), m_crane))
    for yy in (14, 22):
        add(L.box("bld_crane_beam", (-19, yy, 21.5), (11, 0.9, 1.2), m_crane))
    add(L.box("bld_crane_boom", (-34, 18, 24), (44, 2.2, 1.6), m_crane))
    add(L.box("bld_crane_cab", (-21, 18, 22.4), (3, 3, 2.4), M["concrete2"]))
    for x in range(-52, -12, 4):
        add(L.box("bld_crane_truss", (x, 18, 23.0), (0.25, 2.2, 0.25), m_crane))
    # guirnaldas sobre la valla
    bulb = L.mat("lamp_bulb", "#fff0c8", 0.3, emit="#ffcf7a", emit_strength=5.0)
    cable = L.mat("cable", "#1a1a1e", 0.8)
    z = FH + 0.35
    string_lights("lamp_cable", [(-FX, FNEAR + 1, z), (-FX, -8, z), (-FX, -2, z), (-FX, FBACK, z)], 0.35, bulb, cable)
    string_lights("lamp_cable", [(-FX, FBACK, z), (-4.8, FBACK, z), (0, FBACK, z), (4.8, FBACK, z), (FX, FBACK, z)], 0.3, bulb, cable)
    string_lights("lamp_cable", [(FX, FBACK, z), (FX, -2, z), (FX, -8, z), (FX, FNEAR + 1, z)], 0.35, bulb, cable)


def decor_skyline(M, FX, FBACK, FNEAR, FH):
    """SKYLINE: cancha en una azotea de día. Caseta de escalera con mural detrás de la canasta, rascacielos de
    cristal alrededor, máquinas de aire acondicionado, antena y jardineras."""
    m_gravel = tex_mat("ground_gravel", "gravel", 0.95)
    for sx in (-1, 1):
        xa, xb = sorted((sx * 10.4, sx * 16.8))
        quad("ground_gravel", [(xa, 12.6, 0.003), (xb, 12.6, 0.003), (xb, -39.6, 0.003), (xa, -39.6, 0.003)],
             [(0, 52 / 4), ((xb - xa) / 4, 52 / 4), ((xb - xa) / 4, 0), (0, 0)], m_gravel)
    m_par = L.mat("parapet", "#c9c4ba", 0.85)
    for sx in (-1, 1):
        add(L.box("parapet", (sx * 17.15, -13.5, 0.55), (0.3, 53.3, 1.1), m_par))
        cyl("rail", (sx * 17.15, 13.15, 1.25), (sx * 17.15, -40.15, 1.25), 0.035, 6, M["metal"])
    add(L.box("parapet", (0, 13.15, 0.55), (34.6, 0.3, 1.1), m_par))
    add(L.box("parapet", (0, -40.15, 0.55), (34.6, 0.3, 1.1), m_par))
    # caseta de la escalera con el mural, depósito y antena
    m_mural = tex_mat("graffiti_mural", "mural_skyline", 0.8)
    wall("graffiti_wall", (-7, 7.0), (7, 7.0), 0, 6.2, m_mural, flip=True)
    add(L.box("stair_house", (0, 9.6, 3.1), (14.0, 5.1, 6.2), M["concrete"]))
    add(L.box("wall_cap", (0, 9.6, 6.3), (14.4, 5.5, 0.25), M["concrete2"]))
    add(L.box("stair_door", (5.2, 7.04, 1.1), (1.1, 0.06, 2.2), M["frame"]))
    cyl("tank", (3.5, 10.0, 7.4), (3.5, 10.0, 9.8), 1.4, 14, L.mat("tank", "#7a5a40", 0.85))
    add(L.loft("tank_roof", [Vector((3.5, 10.0, 9.8)), Vector((3.5, 10.0, 10.8))], [(0, (1.55, 1.55, 1.55, 2)), (1, (0.05, 0.05, 0.05, 2))],
               rings=2, seg=14, material=M["roof"]))
    for dx in (-1, 1):
        for dy in (-1, 1):
            cyl("tank_leg", (3.5 + dx * 0.9, 10 + dy * 0.9, 6.4), (3.5 + dx * 0.9, 10 + dy * 0.9, 7.4), 0.07, 6, M["metal"])
    cyl("light_mast", (-4.5, 10.5, 6.4), (-4.5, 10.5, 17.0), 0.08, 6, M["metal"])
    add(L.ellipsoid("light_red", (-4.5, 10.5, 17.1), (0.16, 0.16, 0.16), 8, 6, L.mat("lamp_red", "#ff3020", 0.3, emit="#ff2a10", emit_strength=6.0)))
    # máquinas de aire acondicionado (derecha) y jardineras (izquierda)
    m_ac = L.mat("ac_unit", "#b8bcc2", 0.5, 0.3)
    m_fan = L.mat("ac_fan", "#2a2d33", 0.6)
    for y in (-2.0, -5.5, -9.0, -24.0):
        add(L.box("ac_unit", (13.6, y, 0.6), (1.8, 2.6, 1.2), m_ac, bevel=0.03))
        cyl("ac_fan", (13.6, y, 1.2), (13.6, y, 1.24), 0.6, 12, m_fan)
    m_wood = L.mat("planter", "#7a5236", 0.8)
    m_leaf = L.mat("leaf", "#3f8a3c", 0.8)
    for y in (-3.0, -8.5, -22.0):
        add(L.box("planter", (-13.4, y, 0.35), (1.2, 3.4, 0.7), m_wood))
        for k in range(3):
            add(L.ellipsoid("bush", (-13.4, y - 1.0 + k, 1.0), (0.55, 0.55, 0.5), 8, 6, m_leaf))
    # rascacielos alrededor (salen de muy abajo: la azotea está a gran altura)
    glass = [tex_mat("glass_%d" % i, "glass_%d" % i, 0.25) for i in range(4)]
    rnd = random.Random(23)
    spots = [(-48, 18, 18, 16), (-26, 30, 14, 12), (-6, 40, 16, 14), (16, 30, 14, 14), (36, 20, 16, 18),
             (-60, -14, 16, 20), (44, -12, 14, 18), (-44, -42, 18, 16), (40, -44, 16, 14),
             (-78, 44, 22, 18), (70, 40, 20, 20), (8, 78, 24, 18), (-36, 72, 18, 16), (52, 72, 18, 18)]
    for i, (x0, y0, w, d) in enumerate(spots):
        top = rnd.uniform(-6, 60) if i < 9 else rnd.uniform(25, 90)
        if i in (1, 4):
            top = max(top, 26.0)    # llevan cartel
        tower("bld_tower", x0, y0, x0 + w, y0 + d, -90.0, top, glass[i % 4], M["roof"], (24.0, 25.0))
    # carteles en las torres cercanas, mirando a la cancha
    m_cup = tex_mat("ad_cup", "ad_cup", 0.6, emit=True)
    m_air = tex_mat("ad_air", "ad_air", 0.6, emit=True)
    sign("billboard_cup", m_cup, M["frame"], (35.85, 35.0), (35.85, 23.0), 14.0, 20.0, (1, 0))
    sign("billboard_air", m_air, M["frame"], (-24.0, 29.85), (-14.0, 29.85), 18.0, 23.0, (0, 1))


def decor_underpass(M, FX, FBACK, FNEAR, FH):
    """(v0.24) UNDERPASS: cancha bajo un paso elevado de noche. Tablero del puente por encima de la canasta,
    pilares con grafiti, muro de hormigón, farolas de sodio y edificios con ventanas a los lados."""
    m_bridge = tex_mat("bridge", "bridge", 0.9)
    arts = [tex_mat("pillar_%d" % i, "pillar_%d" % i, 0.85) for i in range(3)]
    # tablero del puente: corre a lo largo de X por detrás de la canasta y algo por encima de la pista
    add(L.box("bld_deck", (0, 12.0, 11.2), (120, 14, 1.4), m_bridge))
    add(L.box("bld_deck_lip", (0, 5.1, 10.4), (120, 0.4, 0.6), M["concrete2"]))
    add(L.box("bld_deck_lip", (0, 18.9, 10.4), (120, 0.4, 0.6), M["concrete2"]))
    # pretil con farolas encima del puente
    add(L.box("bld_rail", (0, 5.3, 12.4), (120, 0.25, 1.0), M["concrete"]))
    for x in range(-50, 51, 10):
        cyl("light_pole", (x, 5.4, 12.0), (x, 5.4, 15.5), 0.1, 6, M["metal"])
        add(L.box("light_head", (x, 5.0, 15.5), (0.4, 1.0, 0.25), M["lamp"]))
    # pilares (cara a la cancha con grafiti)
    k = 0
    for x in (-24, -12, 12, 24):
        add(L.box("bld_pillar", (x, 8.0, 5.25), (1.6, 1.6, 10.5), M["concrete"]))
        wall("bld_pillar_art", (x - 0.8, 7.19), (x + 0.8, 7.19), 0.2, 6.2, arts[k % 3], flip=True)
        k += 1
    for x in (-24, -12, 0, 12, 24):
        add(L.box("bld_pillar", (x, 16.0, 5.25), (1.6, 1.6, 10.5), M["concrete"]))
    # muro bajo detrás de la canasta con el rótulo de neón
    add(L.box("bld_backwall", (0, 7.4, 1.6), (22, 0.5, 3.2), M["concrete2"]))
    m_neon = tex_mat("ad_neon_underpass", "neon_underpass", 0.5, emit=True)
    sign("billboard_neon", m_neon, M["frame"], (-4.5, 7.1), (4.5, 7.1), 3.6, 8.1, (0, 1))
    for x in (-3.8, 3.8):
        add(L.box("billboard_post", (x, 7.3, 3.4), (0.14, 0.14, 0.6), M["metal"]))
    # bloques de pisos a los lados (siluetas con ventanas)
    building("bld_left", -34, -30, -18, 4, 18, M["concrete2"], M["win"], M["roof"])
    building("bld_right", 18, -34, 32, 2, 15, M["concrete"], M["win"], M["roof"])
    building("bld_far_l", -60, 22, -30, 40, 26, M["concrete2"], M["win"], M["roof"])
    building("bld_far_r", 28, 22, 58, 42, 30, M["concrete"], M["win"], M["roof"])
    # bidones y palés junto a la valla
    m_drum = L.mat("drum", "#2f5a8a", 0.6, 0.3)
    for (x, y) in ((-12.0, -3.0), (-12.4, -4.1), (12.2, -12.0), (12.6, 0.5)):
        cyl("drum", (x, y, 0), (x, y, 0.9), 0.3, 10, m_drum)
    m_pallet = L.mat("pallet", "#8a6a44", 0.9)
    for (x, y, z) in ((12.4, -6.0, 0.07), (12.4, -6.0, 0.21), (-12.6, -9.0, 0.07)):
        add(L.box("pallet", (x, y, z), (1.2, 1.0, 0.14), m_pallet))


def tree(x, y, h, r, trunk, leaf, rnd):
    """(v0.24) Árbol sencillo: tronco y copa de varias esferas."""
    cyl("tree_trunk", (x, y, 0), (x, y, h * 0.55), 0.18 + r * 0.04, 8, trunk)
    for i in range(4):
        add(L.ellipsoid("tree_leaf", (x + rnd.uniform(-0.6, 0.6) * r, y + rnd.uniform(-0.6, 0.6) * r, h * 0.62 + rnd.uniform(0, 0.4) * r),
                        (r * rnd.uniform(0.7, 1.0), r * rnd.uniform(0.7, 1.0), r * rnd.uniform(0.6, 0.85)), 10, 7, leaf))


def decor_park(M, FX, FBACK, FNEAR, FH):
    """(v0.24) GREEN PARK: cancha en un parque por la mañana. Árboles alrededor, camino de losas, quiosco,
    fuente, carteles y los edificios de la ciudad al fondo."""
    rnd = random.Random(31)
    trunk = L.mat("trunk", "#5a4030", 0.9)
    leaves = [L.mat("leaf_%d" % i, c, 0.85) for i, c in enumerate(("#3f8a3c", "#4f9a44", "#2f7034", "#6aa84a"))]
    m_path = tex_mat("ground_path", "path", 0.9)
    quad("ground_path", [(-FX - 3.2, 30, 0.003), (-FX - 1.0, 30, 0.003), (-FX - 1.0, -50, 0.003), (-FX - 3.2, -50, 0.003)],
         [(0, 80 / 2.2), (1, 80 / 2.2), (1, 0), (0, 0)], m_path)
    for (x, y, h, r) in ((-14, 9, 7.5, 2.4), (-6, 11, 8.5, 2.8), (4, 10, 7.0, 2.5), (13, 8.5, 8.0, 2.6), (20, 14, 9.0, 3.0),
                         (-22, 12, 9.5, 3.2), (-17, -4, 7.0, 2.2), (-18, -14, 8.0, 2.6), (17, -2, 7.5, 2.4), (18, -15, 8.5, 2.7),
                         (-26, -24, 9.0, 3.0), (25, -26, 9.0, 3.0), (0, 18, 10.0, 3.4), (-30, 2, 9.0, 3.0), (30, 4, 9.0, 3.0)):
        tree(x, y, h, r, trunk, leaves[int(abs(x * 7 + y)) % 4], rnd)
    # quiosco con tejado a dos aguas (cajas) y carteles
    add(L.box("bld_kiosk", (16.5, 6.0, 1.4), (3.2, 2.4, 2.8), L.mat("kiosk", "#e2d4b8", 0.8)))
    add(L.box("bld_kiosk_roof", (16.5, 6.0, 3.0), (3.8, 3.0, 0.3), L.mat("kiosk_roof", "#c94b3c", 0.7)))
    m_park = tex_mat("ad_park", "ad_park", 0.6)
    m_juice = tex_mat("ad_juice", "ad_juice", 0.6)
    sign("billboard_park", m_park, M["frame"], (-4.0, 6.4), (4.0, 6.4), 2.6, 6.6, (0, 1))
    for x in (-3.4, 3.4):
        add(L.box("billboard_post", (x, 6.55, 1.3), (0.14, 0.14, 2.6), M["metal"]))
    sign("billboard_juice", m_juice, M["frame"], (14.85, 7.3), (14.85, 4.7), 1.6, 2.6, (1, 0))
    # fuente redonda a la izquierda
    m_stone = L.mat("stone", "#b8b0a0", 0.85)
    cyl("fountain", (-16, -9, 0), (-16, -9, 0.55), 2.0, 20, m_stone)
    cyl("fountain_water", (-16, -9, 0.5), (-16, -9, 0.56), 1.8, 20, L.mat("pond", "#5a9ac0", 0.1))
    cyl("fountain_col", (-16, -9, 0.5), (-16, -9, 1.6), 0.25, 10, m_stone)
    # ciudad al fondo
    for i, (x0, y0, x1, y1, h) in enumerate(((-70, 40, -50, 55, 34), (-44, 46, -26, 60, 46), (-18, 50, 0, 64, 40), (6, 48, 24, 62, 52),
                                              (30, 42, 50, 58, 38), (56, 36, 74, 52, 30))):
        building("bld_city", x0, y0, x1, y1, h, M["concrete"] if i % 2 else M["concrete2"], M["win"], M["roof"])


def palm(x, y, h, lean, trunk, leaf):
    """(v0.24) Palmera: tronco curvo y hojas alargadas en estrella."""
    pts = [Vector((x + lean[0] * (t ** 1.6) * h * 0.25, y + lean[1] * (t ** 1.6) * h * 0.25, t * h)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
    add(L.tube_path("tree_palm", pts, 0.2, seg=8, material=trunk))
    top = pts[-1]
    for k in range(7):
        a = k / 7 * 2 * math.pi
        d = Vector((math.cos(a), math.sin(a), 0))
        add(L.ellipsoid("tree_frond", (top.x + d.x * 1.3, top.y + d.y * 1.3, top.z - 0.35), (1.5, 0.32, 0.07), 8, 4, leaf,
                        rot=(0, 18, math.degrees(a))))


def decor_beach(M, FX, FBACK, FNEAR, FH):
    """(v0.24) SUNSET BEACH: cancha junto al mar al atardecer. Arena, paseo de madera, mar detrás de la canasta,
    palmeras, torre de socorrista y sombrillas."""
    m_sea = tex_mat("water_sea", "sea", 0.15, emit=True)
    quad("ground_sea", [(-200, 200, -0.4), (200, 200, -0.4), (200, 14, -0.4), (-200, 14, -0.4)],
         [(0, 186 / 24), (400 / 24, 186 / 24), (400 / 24, 0), (0, 0)], m_sea)
    m_walk = tex_mat("ground_boardwalk", "boardwalk", 0.85)
    quad("ground_boardwalk", [(-60, -15.5, 0.02), (60, -15.5, 0.02), (60, -19.5, 0.02), (-60, -19.5, 0.02)],
         [(0, 4 / 3), (120 / 3, 4 / 3), (120 / 3, 0), (0, 0)], m_walk)
    trunk = L.mat("palm_trunk", "#8a6a48", 0.9)
    leaf = L.mat("palm_leaf", "#3e8a3a", 0.8)
    for (x, y, h, lean) in ((-13, 7, 8.5, (0.4, 0.6)), (-17, -2, 9.5, (-0.6, 0.2)), (13, 8, 9.0, (-0.3, 0.6)), (17, -6, 8.0, (0.6, -0.1)),
                            (-20, -18, 10.0, (-0.4, -0.3)), (21, -20, 9.0, (0.5, 0.2)), (6, 12, 10.5, (0.2, 0.5)), (-6, 13, 9.0, (-0.3, 0.6))):
        palm(x, y, h, lean, trunk, leaf)
    # torre del socorrista
    m_white = L.mat("tower_white", "#f2ede4", 0.7)
    m_red = L.mat("tower_red", "#e04a3a", 0.7)
    for dx in (-0.8, 0.8):
        for dy in (-0.8, 0.8):
            cyl("tower_leg", (14 + dx, 2 + dy, 0), (14 + dx * 0.8, 2 + dy * 0.8, 2.6), 0.08, 6, m_white)
    add(L.box("bld_tower_cab", (14, 2, 3.4), (2.0, 2.0, 1.6), m_red))
    add(L.box("bld_tower_roof", (14, 2, 4.35), (2.4, 2.4, 0.2), m_white))
    # sombrillas
    cols = ("#ff6a1a", "#16c6d8", "#f2ede4", "#e83e8e")
    for i, (x, y) in enumerate(((-12.5, -8), (-13, -13), (12.8, -10), (13.5, -15), (-14, 3))):
        cyl("umbrella_pole", (x, y, 0), (x, y, 2.3), 0.04, 6, M["metal"])
        add(L.loft("umbrella", [Vector((x, y, 1.9)), Vector((x, y, 2.4))], [(0, (1.3, 1.3, 1.3, 2)), (1, (0.04, 0.04, 0.04, 2))],
                   rings=2, seg=12, material=L.mat("umbrella_%d" % i, cols[i % 4], 0.7)))
    m_beach = tex_mat("ad_beach", "ad_beach", 0.6)
    m_surf = tex_mat("ad_surf", "ad_surf", 0.6)
    sign("billboard_beach", m_beach, M["frame"], (-4.5, 6.6), (4.5, 6.6), 3.0, 7.5, (0, 1))
    for x in (-3.8, 3.8):
        add(L.box("billboard_post", (x, 6.75, 1.5), (0.16, 0.16, 3.0), M["metal"]))
    sign("billboard_surf", m_surf, M["frame"], (-15.85, -24.0), (-15.85, -30.0), 2.0, 5.0, (-1, 0))
    # casetas del paseo y un faro lejano
    for i, x in enumerate((-30, -22, 22, 30)):
        add(L.box("bld_hut", (x, -22, 1.4), (4.0, 3.0, 2.8), L.mat("hut_%d" % i, ("#f2d6a0", "#a8d8e0", "#f2c0b0", "#d8e8c0")[i], 0.8)))
        add(L.box("bld_hut_roof", (x, -22, 2.95), (4.4, 3.4, 0.3), M["roof"]))
    cyl("bld_lighthouse", (-70, 90, 0), (-70, 90, 22), 2.2, 14, m_white)
    add(L.ellipsoid("bld_lighthouse_lamp", (-70, 90, 23), (1.4, 1.4, 1.4), 10, 6, L.mat("lh_lamp", "#fff0c0", 0.3, emit="#ffd080", emit_strength=6.0)))


DECOR = {"block7": decor_block7, "pier9": decor_pier9, "skyline": decor_skyline,
         "underpass": decor_underpass, "park": decor_park, "beach": decor_beach}

THEMES = {
    # court: textura de la pista; ground: (material, textura, metros por repetición, rugosidad)
    "block7": dict(court="court", ground=("asphalt", "asphalt", 6.0, 0.92), pole="#ff6a1a", pad="#16c6d8", lamp="#ffe6b8"),
    "pier9": dict(court="court_pier9", ground=("ground_dock", "dock", 8.0, 0.85), pole="#f2b822", pad="#e83e8e", lamp="#ffd9a0"),
    "skyline": dict(court="court_skyline", ground=("ground_roof", "roofdeck", 5.0, 0.9), pole="#16c6d8", pad="#ff6a1a", lamp="#fff6e0"),
    "underpass": dict(court="court_underpass", ground=("ground_under", "underground", 6.0, 0.9), pole="#ffb21a", pad="#e23c30", lamp="#ffb060"),
    "park": dict(court="court_park", ground=("ground_grass", "grass", 4.0, 0.95), pole="#2f7034", pad="#f2ede4", lamp="#fff6e0"),
    "beach": dict(court="court_beach", ground=("ground_sand", "sand", 4.0, 0.95), pole="#f2ede4", pad="#ff6a1a", lamp="#ffe0b0"),
}


def main(theme="block7"):
    T = THEMES[theme]
    L.reset_scene()
    L.clear_mat_cache()
    random.seed(7)
    m_asph = tex_mat(T["ground"][0], T["ground"][1], T["ground"][3])
    m_court = tex_mat("court", T["court"], 0.75)
    m_chain = tex_mat("chainlink", "chainlink", 0.5, alpha=True)
    m_net = tex_mat("net", "net", 0.6, alpha=True)
    b7 = theme == "block7"
    m_graf = tex_mat("graffiti", "graffiti", 0.85) if b7 else None
    m_win = tex_mat("windows", "windows", 0.8, emit=True)
    m_soda = tex_mat("ad_soda", "ad_soda", 0.6, emit=True) if b7 else None
    m_league = tex_mat("ad_league", "ad_league", 0.6, emit=True) if b7 else None
    m_metal = L.mat("metal_dark", "#3a3f47", 0.45, 0.6)
    m_pole = L.mat("pole_orange", T["pole"], 0.5, 0.2)
    m_board = L.mat("board", "#f2ede4", 0.3)
    m_frame = L.mat("board_frame", "#1d1f24", 0.4, 0.4)
    m_rim = L.mat("rim", "#ff5a12", 0.35, 0.6)
    m_pad = L.mat("pad", T["pad"], 0.7)
    m_wood = L.mat("bench_wood", "#9a6a3e", 0.7)
    m_concrete = L.mat("concrete", "#5a5a60", 0.9)
    m_concrete2 = L.mat("concrete_dark", "#3d3d44", 0.9)
    m_roof = L.mat("roof", "#2a2a30", 0.9)
    m_lamp = L.mat("lamp", "#fff1d0", 0.3, emit=T["lamp"], emit_strength=4.0)
    m_bin = L.mat("bin", "#2f6f5a", 0.6, 0.2)

    # suelo y pista ------------------------------------------------------------------
    gx0, gx1, gy0, gy1 = {"block7": (-40, 40, -50, 30), "pier9": (-17, 40, -50, 30), "skyline": (-17, 17, -40, 13),
                      "underpass": (-60, 60, -50, 30), "park": (-80, 80, -60, 70), "beach": (-60, 60, -50, 14)}[theme]
    gt = T["ground"][2]
    quad("ground", [(gx0, gy1, 0), (gx1, gy1, 0), (gx1, gy0, 0), (gx0, gy0, 0)],
         [(0, (gy1 - gy0) / gt), ((gx1 - gx0) / gt, (gy1 - gy0) / gt), ((gx1 - gx0) / gt, 0), (0, 0)], m_asph)
    y_top, y_bot = BASE_Y, BASE_Y - COURT_L
    quad("court", [(-COURT_W / 2, y_top, 0.004), (COURT_W / 2, y_top, 0.004), (COURT_W / 2, y_bot, 0.004), (-COURT_W / 2, y_bot, 0.004)],
         [(0, 1), (1, 1), (1, 0), (0, 0)], m_court)

    # canasta ------------------------------------------------------------------------
    fy = BOARD["face_y"]
    by = fy + BOARD["t"] / 2
    bz = BOARD["bottom"] + BOARD["h"] / 2
    add(L.box("backboard", (0, by, bz), (BOARD["w"], BOARD["t"], BOARD["h"]), m_board, bevel=0.01))
    for (cx, cz, sx, sz) in ((0, BOARD["bottom"] + 0.015, BOARD["w"] + 0.04, 0.05), (0, BOARD["bottom"] + BOARD["h"] - 0.015, BOARD["w"] + 0.04, 0.05),
                             (-BOARD["w"] / 2, bz, 0.05, BOARD["h"]), (BOARD["w"] / 2, bz, 0.05, BOARD["h"])):
        add(L.box("frame", (cx, by, cz), (sx, BOARD["t"] + 0.02, sz), m_frame))
    # recuadro sobre el aro
    iw, ih, iz = 0.59, 0.45, RIM_H + 0.03
    for (cx, cz, sx, sz) in ((0, iz, iw, 0.05), (0, iz + ih, iw, 0.05), (-iw / 2, iz + ih / 2, 0.05, ih), (iw / 2, iz + ih / 2, 0.05, ih)):
        add(L.box("square", (cx, fy - 0.003, cz), (sx, 0.006, sz), m_rim))
    add(L.box("board_pad", (0, by, BOARD["bottom"] - 0.04), (BOARD["w"], BOARD["t"] + 0.08, 0.1), m_pad))
    # aro: toro
    ring = [Vector((RIM_R * math.cos(a), RIM_R * math.sin(a), RIM_H)) for a in [i / 32 * 2 * math.pi for i in range(33)]]
    add(L.tube_path("rim", ring, 0.011, seg=8, material=m_rim, cap=False))
    add(L.box("rim_bracket", (0, fy - 0.07, RIM_H - 0.02), (0.18, 0.15, 0.04), m_rim))
    # red: cono abierto con textura de malla
    bm = bmesh.new()
    seg, rings = 24, 6
    uvl = bm.loops.layers.uv.new("UVMap")
    vs = []
    for r in range(rings):
        u = r / (rings - 1)
        rad = RIM_R * (1 - 0.36 * u) - 0.004
        z = RIM_H - 0.01 - 0.44 * u
        vs.append([bm.verts.new((rad * math.cos(2 * math.pi * s / seg), rad * math.sin(2 * math.pi * s / seg), z)) for s in range(seg)])
    for r in range(rings - 1):
        for s in range(seg):
            f = bm.faces.new((vs[r][s], vs[r][(s + 1) % seg], vs[r + 1][(s + 1) % seg], vs[r + 1][s]))
            for lp, (a, b) in zip(f.loops, ((s, r), (s + 1, r), (s + 1, r + 1), (s, r + 1))):
                lp[uvl].uv = (a / seg * 4, 1 - b / (rings - 1))
    me = bpy.data.meshes.new("net")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m_net)
    add(bpy.data.objects.new("net", me))
    # poste y brazo
    py = BASE_Y + 1.05
    add(L.box("pole", (0, py, 1.85), (0.22, 0.22, 3.7), m_pole, bevel=0.02))
    add(L.box("pole_arm", (0, (py + by) / 2, 3.45), (0.16, py - by, 0.16), m_pole))
    add(L.box("pole_brace", (0, (py + by) / 2 + 0.3, 3.05), (0.08, py - by - 0.4, 0.08), m_pole, rot=(-38, 0, 0)))
    add(L.box("pole_pad", (0, py, 1.0), (0.4, 0.4, 2.0), m_pad, bevel=0.03))
    add(L.box("pole_base", (0, py + 0.2, 0.1), (0.9, 1.2, 0.2), m_metal))

    # valla metálica ------------------------------------------------------------------
    FX, FBACK, FNEAR, FH = 9.6, 4.6, -14.5, 3.6
    fence_lines = [((-FX, FNEAR), (-FX, FBACK)), ((-FX, FBACK), (FX, FBACK)), ((FX, FBACK), (FX, FNEAR))]
    for (a, b) in fence_lines:
        wall("fence", a, b, 0.05, FH, m_chain, tile=(1.6, 1.6))
        wall("fence_back", a, b, 0.05, FH, m_chain, tile=(1.6, 1.6), flip=True)
        ln = math.dist(a, b)
        n = int(ln / 3) + 1
        for i in range(n + 1):
            t = i / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            cyl("post", (x, y, 0), (x, y, FH + 0.1), 0.045, 8, m_metal)
        cyl("rail", (a[0], a[1], FH), (b[0], b[1], FH), 0.035, 8, m_metal)

    # decorado propio de cada cancha (todo fuera del espacio jugable) ------------------------
    DECOR[theme](dict(concrete=m_concrete, concrete2=m_concrete2, roof=m_roof, metal=m_metal, frame=m_frame, lamp=m_lamp,
                      win=m_win, graf=m_graf, soda=m_soda, league=m_league, pole=m_pole), FX, FBACK, FNEAR, FH)

    # focos, bancos, papeleras --------------------------------------------------------
    for (x, y) in ((-FX - 0.6, 2.5), (FX + 0.6, 2.5), (-FX - 0.6, -10.5), (FX + 0.6, -10.5)):
        cyl("light_pole", (x, y, 0), (x, y, 8.5), 0.12, 10, m_metal)
        inward = -1 if x > 0 else 1
        add(L.box("light_head", (x + inward * 0.5, y, 8.6), (1.4, 0.6, 0.45), m_frame))
        add(L.box("light_lens", (x + inward * 0.5, y, 8.36), (1.25, 0.5, 0.05), m_lamp))
    for (x, y) in ((-8.6, -2.0), (-8.6, -7.0), (8.6, -4.5)):
        add(L.box("bench_seat", (x, y, 0.45), (0.45, 2.2, 0.08), m_wood, bevel=0.01))
        add(L.box("bench_back", (x + (-0.22 if x < 0 else 0.22), y, 0.75), (0.06, 2.2, 0.35), m_wood))
        for dy in (-0.9, 0.9):
            add(L.box("bench_leg", (x, y + dy, 0.22), (0.4, 0.06, 0.44), m_metal))
    for (x, y) in ((-8.7, 0.6), (8.7, -9.0), (8.7, 1.2)):
        cyl("bin", (x, y, 0), (x, y, 0.95), 0.3, 12, m_bin)
        add(L.loft("bin_lid", [Vector((x, y, 0.95)), Vector((x, y, 1.05))], [(0, (0.33, 0.33, 0.33, 2)), (1, (0.25, 0.25, 0.25, 2))],
                   rings=2, seg=12, material=m_metal))

    # gradas laterales y público simplificado (una sola malla con color por vértice) -------
    crowd_parts = []
    m_bleach = L.mat("bleacher", "#4a4f58", 0.6, 0.3)
    for side in (-1, 1):
        for step in range(3):
            x = side * (11.0 + step * 0.7)
            add(L.box("bleacher", (x, -5.0, 0.25 + step * 0.45), (0.7, 12.0, 0.5 + step * 0.9 - step * 0.45 + 0.0), m_bleach))
    rnd = random.Random(5)
    shirt = ["#ff6a1a", "#16c6d8", "#f2ede4", "#2a2d33", "#c94b3c", "#e2b33c", "#3d7b5a", "#7a4cc2"]
    skins = ["#f0c8a0", "#c48a5f", "#8a5536", "#5b3926", "#3d2418", "#e0ad86"]
    for side in (-1, 1):
        for step in range(3):
            for i in range(9):
                if rnd.random() < 0.3:
                    continue
                x = side * (11.0 + step * 0.7)
                y = -10.5 + i * 1.3 + rnd.uniform(-0.25, 0.25)
                z0 = 0.5 + step * 0.45
                sc = rnd.uniform(0.92, 1.08)
                c_sh = L.mat("crowd_" + rnd.choice(shirt), rnd.choice(shirt), 0.8)
                body = L.loft("fan", [Vector((x, y, z0)), Vector((x, y, z0 + 0.55 * sc)), Vector((x, y, z0 + 0.85 * sc))],
                              [(0, (0.2, 0.14, 0.14, 2)), (0.6, (0.22, 0.15, 0.15, 2.4)), (1, (0.08, 0.07, 0.07, 2))], rings=6, seg=8, material=c_sh)
                c_sk = L.mat("crowd_skin_" + str(len(crowd_parts) % 6), skins[len(crowd_parts) % 6], 0.6)
                head = L.ellipsoid("fanhead", (x, y, z0 + 1.0 * sc), (0.11, 0.12, 0.13), 8, 6, c_sk)
                arm_up = rnd.random() < 0.35
                if arm_up:
                    ax = x - side * 0.0
                    crowd_parts.append(L.loft("fanarm", [Vector((ax, y + 0.2, z0 + 0.7 * sc)), Vector((ax, y + 0.26, z0 + 1.3 * sc))],
                                              [(0, (0.05, 0.05, 0.05, 2)), (1, (0.045, 0.045, 0.045, 2))], rings=2, seg=6, material=c_sk))
                crowd_parts += [body, head]
    for o in crowd_parts:
        L.link(o)
    crowd = L.join("crowd", crowd_parts)
    me = crowd.data
    attr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    cols = [0.0] * (len(me.vertices) * 4)
    for p in me.polygons:
        r, g, b, _ = me.materials[p.material_index].diffuse_color
        for vi in p.vertices:
            cols[vi * 4:vi * 4 + 4] = [r, g, b, 1.0]
    attr.data.foreach_set("color", cols)
    cm = bpy.data.materials.new("crowd")
    cm.use_nodes = True
    vc = cm.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    cm.node_tree.links.new(vc.outputs["Color"], cm.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    me.materials.clear()
    me.materials.append(cm)
    for p in me.polygons:
        p.material_index = 0
    add(crowd)

    # unir piezas estáticas por material ----------------------------------------------
    # Cada objeto suelto es una llamada de dibujo (y otra en el mapa de sombras). La cancha tenía ~130
    # piezas (postes, patas de banco, focos...). Se unen las que comparten material; el decorado lejano
    # (edificios, depósito, carteles, focos) va aparte con el prefijo deco_ para no proyectar sombra.
    merge_static()

    # exportar -------------------------------------------------------------------------
    out_blend = os.path.join(ROOT, "blender", "out", "court_%s.blend" % theme)
    out_glb = os.path.join(ROOT, "game", "assets", "court", "court_%s.glb" % theme)
    bpy.ops.wm.save_as_mainfile(filepath=out_blend)
    for o in bpy.context.scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', use_selection=False, export_yup=True,
                              export_vertex_color='ACTIVE', export_apply=True, export_image_format='AUTO')
    tris = sum(L.tri_count(o) for o in bpy.context.scene.objects if o.type == 'MESH')
    # datos de colisión y medidas para el juego (en coordenadas de Godot: z = -y_blender)
    data = dict(
        rim=dict(center=[0, RIM_H, 0], radius=RIM_R, tube=0.011),
        backboard=dict(center=[0, BOARD["bottom"] + BOARD["h"] / 2, -(fy + BOARD["t"] / 2)], size=[BOARD["w"], BOARD["h"], BOARD["t"]]),
        pole=dict(center=[0, 1.85, -py], size=[0.4, 3.7, 0.4]),
        court=dict(baseline_z=-BASE_Y, halfcourt_z=COURT_L - BASE_Y, half_width=COURT_W / 2,
                   three_radius=6.75, three_corner_x=COURT_W / 2 - 0.9, key_width=4.9, key_length=5.8),
        bounds=dict(x=[-FX + 0.5, FX - 0.5], z=[-FBACK + 0.5, -FNEAR - 0.5]),
        tris=tris,
    )
    # las medidas de juego son las mismas en todas las canchas: court.json sale de Block 7 y el resto se comprueba
    jp = os.path.join(ROOT, "game", "data", "court.json")
    if theme == "block7":
        json.dump(data, open(jp, "w"), indent=1)
    else:
        ref = json.load(open(jp))
        for k in ("rim", "backboard", "pole", "court", "bounds"):
            assert ref[k] == json.loads(json.dumps(data[k])), "medidas distintas en " + k
    print(f"court {theme} tris={tris}")


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "game", "data"), exist_ok=True)
    args = [a for a in sys.argv[1:] if a in THEMES] or ["block7"]
    for t in args:
        main(t)
