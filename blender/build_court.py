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


DECO = ("bld_", "tank", "billboard", "light_")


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


def main():
    L.reset_scene()
    random.seed(7)
    m_asph = tex_mat("asphalt", "asphalt", 0.92)
    m_court = tex_mat("court", "court", 0.75)
    m_chain = tex_mat("chainlink", "chainlink", 0.5, alpha=True)
    m_net = tex_mat("net", "net", 0.6, alpha=True)
    m_graf = tex_mat("graffiti", "graffiti", 0.85)
    m_win = tex_mat("windows", "windows", 0.8, emit=True)
    m_soda = tex_mat("ad_soda", "ad_soda", 0.6, emit=True)
    m_league = tex_mat("ad_league", "ad_league", 0.6, emit=True)
    m_metal = L.mat("metal_dark", "#3a3f47", 0.45, 0.6)
    m_pole = L.mat("pole_orange", "#ff6a1a", 0.5, 0.2)
    m_board = L.mat("board", "#f2ede4", 0.3)
    m_frame = L.mat("board_frame", "#1d1f24", 0.4, 0.4)
    m_rim = L.mat("rim", "#ff5a12", 0.35, 0.6)
    m_pad = L.mat("pad", "#16c6d8", 0.7)
    m_wood = L.mat("bench_wood", "#9a6a3e", 0.7)
    m_concrete = L.mat("concrete", "#5a5a60", 0.9)
    m_concrete2 = L.mat("concrete_dark", "#3d3d44", 0.9)
    m_roof = L.mat("roof", "#2a2a30", 0.9)
    m_lamp = L.mat("lamp", "#fff1d0", 0.3, emit="#ffe6b8", emit_strength=4.0)
    m_bin = L.mat("bin", "#2f6f5a", 0.6, 0.2)

    # suelo y pista ------------------------------------------------------------------
    quad("ground", [(-40, 30, 0), (40, 30, 0), (40, -50, 0), (-40, -50, 0)],
         [(0, 80 / 6), (80 / 6, 80 / 6), (80 / 6, 0), (0, 0)], m_asph)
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

    # muro de grafiti y edificios -----------------------------------------------------
    wall("graffiti_wall", (-8, 7.0), (8, 7.0), 0, 8, m_graf, flip=True)
    add(L.box("wall_cap", (0, 7.2, 8.1), (16.4, 0.5, 0.25), m_concrete2))
    building("bld_back_l", -26, 9, -9, 18, 16, m_concrete, m_win, m_roof)
    building("bld_back_r", 9, 9, 24, 20, 22, m_concrete, m_win, m_roof)
    building("bld_back_c", -8, 9, 8, 16, 12, m_concrete2, m_win, m_roof)
    building("bld_left", -30, -22, -15, 6, 14, m_concrete2, m_win, m_roof)
    building("bld_right", 15, -26, 28, 6, 18, m_concrete, m_win, m_roof)
    # depósito de agua sobre el edificio derecho (silueta reconocible)
    cyl("tank", (17, 12, 22.6), (17, 12, 25.2), 1.6, 14, L.mat("tank", "#6b4a33", 0.85))
    add(L.loft("tank_roof", [Vector((17, 12, 25.2)), Vector((17, 12, 26.4))], [(0, (1.75, 1.75, 1.75, 2)), (1, (0.05, 0.05, 0.05, 2))],
               rings=2, seg=14, material=m_roof))
    for dx in (-1, 1):
        for dy in (-1, 1):
            cyl("tank_leg", (17 + dx * 1.1, 12 + dy * 1.1, 22), (17 + dx * 1.1, 12 + dy * 1.1, 22.6), 0.08, 6, m_metal)
    # carteles
    for (name, m, cx, cy, rotz) in (("billboard_soda", m_soda, -14.95, -6.0, 90), ("billboard_league", m_league, 14.95, -8.0, -90)):
        w, h, z0 = 6.0, 3.0, 6.5
        c = Vector((cx, cy, 0))
        d = Vector((0, 1, 0)) if rotz == 90 else Vector((0, -1, 0))
        a = c - d * w / 2
        b = c + d * w / 2
        wall(name, (a.x, a.y), (b.x, b.y), z0, z0 + h, m, flip=(rotz == 90))
        add(L.box(name + "_frame", (cx + (0.06 if rotz == 90 else -0.06), cy, z0 + h / 2), (0.1, w + 0.2, h + 0.2), m_frame))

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
    out_blend = os.path.join(ROOT, "blender", "out", "court_block7.blend")
    out_glb = os.path.join(ROOT, "game", "assets", "court", "court_block7.glb")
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
    json.dump(data, open(os.path.join(ROOT, "game", "data", "court.json"), "w"), indent=1)
    print(f"court tris={tris}")


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "game", "data"), exist_ok=True)
    main()
