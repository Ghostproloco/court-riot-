"""COURT RIOT · librería común para los scripts de Blender.

Todo se construye por código para poder regenerar los recursos sin tocar nada a mano.
Convenciones (Blender): Z arriba, el personaje mira hacia -Y, su izquierda es +X, metros.
El exportador glTF lo convierte a Y arriba (el personaje mira a +Z en Godot).
"""
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Quaternion, Euler

# ---------------------------------------------------------------- escena

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = 30
    sc.unit_settings.system = 'METRIC'
    return sc


def link(obj, coll=None):
    (coll or bpy.context.scene.collection).objects.link(obj)
    return obj


# ---------------------------------------------------------------- materiales

_MATS = {}


def mat(name, color, rough=0.6, metal=0.0, emit=None, emit_strength=1.0, alpha=None, image=None):
    """Material Principled con nombre estable. Se reutiliza si ya existe (materiales compartidos)."""
    key = name
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*srgb(color), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*srgb(emit), 1.0)
        b.inputs["Emission Strength"].default_value = emit_strength
    if image is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
        if alpha == "image":
            nt.links.new(tex.outputs["Alpha"], b.inputs["Alpha"])
            m.blend_method = 'CLIP' if hasattr(m, "blend_method") else None
    elif alpha is not None:
        b.inputs["Alpha"].default_value = alpha
    m.diffuse_color = (*srgb(color), 1.0)
    _MATS[key] = m
    return m


def srgb(c):
    """Acepta '#rrggbb' o tupla 0-1 en sRGB y devuelve lineal (lo que esperan los nodos)."""
    if isinstance(c, str):
        c = c.lstrip('#')
        c = tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4))

    def lin(x):
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return tuple(lin(x) for x in c[:3])


def clear_mat_cache():
    _MATS.clear()


# ---------------------------------------------------------------- geometría

def _catmull(pts, t):
    """Interpola una polilínea con Catmull-Rom. t en [0,1]."""
    n = len(pts) - 1
    if n == 0:
        return Vector(pts[0])
    f = t * n
    i = min(int(f), n - 1)
    u = f - i
    p0 = Vector(pts[max(i - 1, 0)]); p1 = Vector(pts[i]); p2 = Vector(pts[i + 1]); p3 = Vector(pts[min(i + 2, n)])
    return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u)


def _lerp_keys(keys, t):
    """keys: lista de (t, valor) ordenada. Interpolación suave entre claves."""
    if t <= keys[0][0]:
        return keys[0][1]
    for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
        if t <= t1:
            u = (t - t0) / max(t1 - t0, 1e-9)
            u = u * u * (3 - 2 * u)
            if isinstance(v0, (tuple, list)):
                return tuple(a + (b - a) * u for a, b in zip(v0, v1))
            return v0 + (v1 - v0) * u
    return keys[-1][1]


def loft(name, path, prof, rings=24, seg=20, side=(1, 0, 0), cap0=True, cap1=True, material=None):
    """Tubo orgánico. path: puntos del eje (Catmull-Rom). prof: claves (t, (rx, rfront, rback, sq))
    rx = radio lateral, rfront = radio hacia delante (-Y), rback = hacia atrás, sq = exponente de
    superelipse (2 = elipse, >2 más cuadrado). side: vector de referencia para orientar la sección.
    Devuelve el objeto malla (sin enlazar a la escena)."""
    bm = bmesh.new()
    side = Vector(side)
    loops = []
    for r in range(rings):
        t = r / (rings - 1)
        c = _catmull(path, t)
        tan = (_catmull(path, min(t + 0.01, 1)) - _catmull(path, max(t - 0.01, 0))).normalized()
        u = (side - tan * side.dot(tan)).normalized()
        v = tan.cross(u).normalized()
        rx, rf, rb, sq = _lerp_keys(prof, t)
        ring = []
        for s in range(seg):
            a = 2 * math.pi * s / seg
            ca, sa = math.cos(a), math.sin(a)
            e = 2.0 / sq
            cx = math.copysign(abs(ca) ** e, ca)
            sy = math.copysign(abs(sa) ** e, sa)
            ry = rf if sy > 0 else rb
            # v apunta a "delante" cuando side=X y el eje va hacia +Z (tan x u = Z x X = Y -> negamos)
            p = c + u * (cx * rx) - v * (sy * ry)
            ring.append(bm.verts.new(p))
        loops.append(ring)
    for a, b in zip(loops, loops[1:]):
        for s in range(seg):
            bm.faces.new((a[s], a[(s + 1) % seg], b[(s + 1) % seg], b[s]))
    if cap0:
        c0 = bm.verts.new(sum((v.co for v in loops[0]), Vector()) / seg)
        for s in range(seg):
            bm.faces.new((loops[0][(s + 1) % seg], loops[0][s], c0))
    if cap1:
        c1 = bm.verts.new(sum((v.co for v in loops[-1]), Vector()) / seg)
        for s in range(seg):
            bm.faces.new((loops[-1][s], loops[-1][(s + 1) % seg], c1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return ob


def ellipsoid(name, center, radii, seg=16, rings=10, material=None, rot=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * radii[0], v.co.y * radii[1], v.co.z * radii[2]))
        if rot:
            v.co = Euler([math.radians(a) for a in rot]).to_matrix() @ v.co
        v.co += Vector(center)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return ob


def box(name, center, size, material=None, bevel=0.0, rot=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect='EDGES')
    for v in bm.verts:
        if rot:
            v.co = Euler([math.radians(a) for a in rot]).to_matrix() @ v.co
        v.co += Vector(center)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return ob


def tube_path(name, pts, radius, seg=8, material=None, cap=True, taper=None):
    """Tubo fino a lo largo de puntos (cejas, cordones, aro, red...). taper: (r0, r1) opcional."""
    r0, r1 = taper if taper else (radius, radius)
    prof = [(0, (r0, r0, r0, 2)), (1, (r1, r1, r1, 2))]
    n = max(len(pts) * 3, 4)
    # vector lateral estable: perpendicular al segmento medio
    d = (Vector(pts[-1]) - Vector(pts[0])).normalized()
    side = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    return loft(name, pts, prof, rings=n, seg=seg, side=side, cap0=cap, cap1=cap, material=material)


def subdivide(ob, levels=1):
    m = ob.modifiers.new("sub", 'SUBSURF')
    m.levels = levels
    m.render_levels = levels
    apply_mods(ob)


def apply_mods(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    if ob.name not in bpy.context.scene.collection.objects and not ob.users_collection:
        link(ob)
    dg.update()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)


def join(name, objs):
    """Une varias mallas (conservando materiales) en una sola."""
    bm = bmesh.new()
    mats = []
    for o in objs:
        me = o.data
        idx_map = []
        for m in me.materials:
            if m not in mats:
                mats.append(m)
            idx_map.append(mats.index(m))
        tmp = bmesh.new()
        tmp.from_mesh(me)
        tmp.transform(o.matrix_world)
        for f in tmp.faces:
            f.material_index = idx_map[f.material_index] if idx_map else 0
        me2 = bpy.data.meshes.new("_t")
        tmp.to_mesh(me2)
        tmp.free()
        bm.from_mesh(me2)
        bpy.data.meshes.remove(me2)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    for o in objs:
        d = o.data
        if o.users_collection:
            for c in o.users_collection:
                c.objects.unlink(o)
        bpy.data.objects.remove(o)
        if d.users == 0:
            bpy.data.meshes.remove(d)
    return ob


def tag_part(ob, part):
    """Guarda en cada vértice qué 'parte' es, para pesar el esqueleto por partes."""
    a = ob.data.attributes.new("part", 'INT', 'POINT')
    a.data.foreach_set("value", [part] * len(ob.data.vertices))
    return ob


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


# ---------------------------------------------------------------- esqueleto

def build_armature(name, bones):
    """bones: lista de (nombre, cabeza, cola, padre, roll_grados)."""
    arm = bpy.data.armatures.new(name)
    ob = bpy.data.objects.new(name, arm)
    link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones
    for bn, h, t, parent, roll in bones:
        b = eb.new(bn)
        b.head = Vector(h)
        b.tail = Vector(t)
        b.roll = math.radians(roll)
        if parent:
            b.parent = eb[parent]
            b.use_connect = False
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.display_type = 'STICK'
    return ob


def _seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
    return (p - (a + ab * t)).length


def skin_by_parts(mesh_ob, arm_ob, part_bones, power=6.0, maxinf=3, pin=None, custom=None):
    """Pesos deterministas: cada vértice se reparte entre los huesos permitidos para su parte,
    según la distancia a cada segmento de hueso (1/d^power), máximo `maxinf` influencias.
    Evita los fallos del 'bone heat' con mallas que se intersectan.
    pin = {parte: (z_lleno, z_libre, hueso)}: por debajo de z_lleno el vértice va entero a `hueso` y
    hasta z_libre se mezcla (p. ej. el bajo de una camiseta sujeto a la cadera)."""
    pin = pin or {}
    me = mesh_ob.data
    parts = [0] * len(me.vertices)
    me.attributes["part"].data.foreach_get("value", parts)
    segs = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm_ob.data.bones}
    groups = {}
    for v, part in zip(me.vertices, parts):
        cands = part_bones[part]
        if isinstance(cands, str):
            cands = [cands]
        cw = custom(part, v.co) if custom else None
        if cw:
            ws = cw
        elif len(cands) == 1:
            ws = [(cands[0], 1.0)]
        else:
            ws = []
            for bn in cands:
                a, b = segs[bn]
                d = _seg_dist(v.co, a, b)
                ws.append((bn, 1.0 / (d + 0.004) ** power))
            ws.sort(key=lambda x: -x[1])
            ws = ws[:maxinf]
            tot = sum(w for _, w in ws)
            ws = [(n, w / tot) for n, w in ws if w / tot > 0.01]
        if part in pin:
            z0, z1, pb = pin[part]
            t = min(1.0, max(0.0, (v.co.z - z0) / max(z1 - z0, 1e-4)))
            acc = {}
            for n, w in ws:
                acc[n] = acc.get(n, 0.0) + w * t
            acc[pb] = acc.get(pb, 0.0) + (1.0 - t)
            ws = sorted(((n, w) for n, w in acc.items() if w > 0.01), key=lambda x: -x[1])[:maxinf]
            tot = sum(w for _, w in ws)
            ws = [(n, w / tot) for n, w in ws]
        for bn, w in ws:
            g = groups.get(bn) or mesh_ob.vertex_groups.new(name=bn)
            groups[bn] = g
            g.add([v.index], w, 'REPLACE')
    attach(mesh_ob, arm_ob)


def attach(mesh_ob, arm_ob):
    mod = mesh_ob.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm_ob
    mesh_ob.parent = arm_ob


# ---------------------------------------------------------------- animación

class Poser:
    """Poses en ejes del armature en reposo (X = izquierda del personaje, -Y delante, Z arriba).
    rot(bone, x, y, z) gira el hueso alrededor de esos ejes (grados), relativo a su padre.
    Para el lado derecho usa rot_side('R', ...), que refleja Y y Z."""

    def __init__(self, arm_ob):
        self.ob = arm_ob
        self.rest = {b.name: b.matrix_local.to_3x3() for b in arm_ob.data.bones}
        for pb in arm_ob.pose.bones:
            pb.rotation_mode = 'QUATERNION'

    def clear(self):
        for pb in self.ob.pose.bones:
            pb.rotation_quaternion = Quaternion()
            pb.location = Vector()

    def rot(self, bone, x=0.0, y=0.0, z=0.0, twist=0.0, order='XYZ'):
        R = Euler((math.radians(x), math.radians(y), math.radians(z)), order).to_matrix()
        M = self.rest[bone]
        q = (M.inverted() @ R @ M).to_quaternion()
        if twist:
            q = q @ Quaternion((0, 1, 0), math.radians(twist))
        self.ob.pose.bones[bone].rotation_quaternion = q

    def rot_side(self, side, bone, x=0.0, y=0.0, z=0.0, twist=0.0, order='XYZ'):
        s = 1 if side == 'L' else -1
        self.rot(f"{'Left' if side == 'L' else 'Right'}{bone}", x, y * s, z * s, twist * s, order)

    def rot_axis(self, bone, axis, deg):
        """Gira alrededor de un eje arbitrario dado en el espacio del armature en reposo."""
        M = self.rest[bone]
        q = Quaternion(M.inverted() @ Vector(axis).normalized(), math.radians(deg))
        self.ob.pose.bones[bone].rotation_quaternion = q

    def hips(self, x=0.0, y=0.0, z=0.0):
        """Desplaza la cadera (armature space) -> location local del hueso Hips."""
        M = self.rest["Hips"]
        self.ob.pose.bones["Hips"].location = M.inverted() @ Vector((x, y, z))

    def key(self, frame):
        for pb in self.ob.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=frame)
        self.ob.pose.bones["Hips"].keyframe_insert("location", frame=frame)


def new_action(arm_ob, name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    if arm_ob.animation_data is None:
        arm_ob.animation_data_create()
    arm_ob.animation_data.action = act
    return act


def smooth(t):
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- anatomía (entrega 2)

def limb_loft(name, path, keys, out_hint, rings=48, seg=16, sq=2.2, cap0=True, cap1=True, material=None):
    """Miembro con sección de cuatro radios (fuera, dentro, delante, detrás), para dar forma de músculo:
    deltoides, bíceps, codo con olécranon, antebrazo, rodilla y gemelo.
    keys: (t, (r_out, r_in, r_front, r_back)). out_hint: vector que dice hacia dónde queda «fuera»
    (lateral) para este miembro; delante es siempre -Y proyectado sobre la sección."""
    bm = bmesh.new()
    out_hint = Vector(out_hint)
    loops = []
    for r in range(rings):
        t = r / (rings - 1)
        c = _catmull(path, t)
        tan = (_catmull(path, min(t + 0.01, 1)) - _catmull(path, max(t - 0.01, 0))).normalized()
        f = Vector((0, -1, 0))
        f = (f - tan * f.dot(tan))
        if f.length < 1e-4:
            f = Vector((0, 0, 1)) - tan * tan.z
        f.normalize()
        o = tan.cross(f).normalized()
        if o.dot(out_hint) < 0:
            o = -o
        ro, ri, rf, rb = _lerp_keys(keys, t)
        ring = []
        e = 2.0 / sq
        for s in range(seg):
            a = 2 * math.pi * s / seg
            ca, sa = math.cos(a), math.sin(a)
            cx = math.copysign(abs(ca) ** e, ca)
            sy = math.copysign(abs(sa) ** e, sa)
            rx = ro if cx > 0 else ri
            ry = rf if sy > 0 else rb
            ring.append(bm.verts.new(c + o * (cx * rx) + f * (sy * ry)))
        loops.append(ring)
    for a, b in zip(loops, loops[1:]):
        for s in range(seg):
            bm.faces.new((a[s], a[(s + 1) % seg], b[(s + 1) % seg], b[s]))
    if cap0:
        c0 = bm.verts.new(sum((v.co for v in loops[0]), Vector()) / seg)
        for s in range(seg):
            bm.faces.new((loops[0][(s + 1) % seg], loops[0][s], c0))
    if cap1:
        c1 = bm.verts.new(sum((v.co for v in loops[-1]), Vector()) / seg)
        for s in range(seg):
            bm.faces.new((loops[-1][s], loops[-1][(s + 1) % seg], c1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return ob


def chain_weights(co, pts, joints):
    """Pesos a lo largo de una cadena (brazo o pierna) con huesos de «medio giro».
    pts: polilínea del eje; joints: lista de (s_articulación, ancho, hueso_antes, hueso_medio, hueso_después)
    en longitud de arco. Cada articulación mezcla con la base de Bézier cuadrática
    ((1-u)^2, 2u(1-u), u^2): en el centro pesa medio el hueso intermedio, que gira la mitad, y la piel
    describe un arco en vez de aplastarse. Fuera de las zonas de mezcla manda el hueso del tramo.
    Devuelve (lista [(hueso, peso)], s)."""
    best, s_best, acc = 1e9, 0.0, 0.0
    for a, b in zip(pts, pts[1:]):
        ab = b - a
        L2 = max(ab.length_squared, 1e-12)
        u = max(0.0, min(1.0, (co - a).dot(ab) / L2))
        d = (co - (a + ab * u)).length
        if d < best:
            best, s_best = d, acc + u * math.sqrt(L2)
        acc += math.sqrt(L2)
    s = s_best
    for sj, w, A, M, B in joints:
        if s < sj + w:
            if s <= sj - w:
                return [(A, 1.0)], s
            u = (s - (sj - w)) / (2 * w)
            if M is None:   # mezcla lineal suave (torsión del antebrazo, tobillo)
                u = u * u * (3 - 2 * u)
                return [(n, x) for n, x in ((A, 1 - u), (B, u)) if x > 0.005], s
            ws = [(A, (1 - u) ** 2), (M, 2 * u * (1 - u)), (B, u * u)]
            return [(n, x) for n, x in ws if x > 0.005], s
    return [(joints[-1][4], 1.0)], s


def arc_len(pts, upto):
    return sum((b - a).length for a, b in zip(pts[:upto], pts[1:upto + 1]))


def push_out(cloth_ob, skin_bvh, gap, parts=None, max_push=0.03):
    """La ropa nunca queda dentro de la piel en reposo: cada vértice que esté a menos de `gap` por fuera
    de la superficie más cercana del cuerpo se empuja hacia fuera por la normal."""
    n = 0
    pv = [0] * len(cloth_ob.data.vertices)
    cloth_ob.data.attributes["part"].data.foreach_get("value", pv)
    for v, part in zip(cloth_ob.data.vertices, pv):
        if parts is not None and part not in parts:
            continue
        loc, nrm, idx, d = skin_bvh.find_nearest(v.co)
        if loc is None:
            continue
        side = (v.co - loc).dot(nrm)
        if side < gap and gap - side < max_push:
            v.co = v.co + nrm * (gap - side)
            n += 1
    return n


def transfer_weights(dst_ob, src_ob, parts, src_parts, k=4, pin=None):
    """Pesos de la ropa copiados de la piel más cercana (media de k vértices): la prenda se mueve con el
    cuerpo de debajo y no la atraviesa al doblar codos, rodillas u hombros."""
    from mathutils import kdtree
    pin = pin or {}
    sme = src_ob.data
    sp = [0] * len(sme.vertices)
    sme.attributes["part"].data.foreach_get("value", sp)
    kd = kdtree.KDTree(len(sme.vertices))
    for v, part in zip(sme.vertices, sp):
        if part in src_parts:
            kd.insert(v.co, v.index)
    kd.balance()
    gname = {g.index: g.name for g in src_ob.vertex_groups}
    sw = [{gname[g.group]: g.weight for g in v.groups if g.weight > 0} for v in sme.vertices]
    me = dst_ob.data
    pv = [0] * len(me.vertices)
    me.attributes["part"].data.foreach_get("value", pv)
    groups = {g.name: g for g in dst_ob.vertex_groups}
    for v, part in zip(me.vertices, pv):
        if part not in parts:
            continue
        for g in list(groups.values()):
            g.remove([v.index])
        acc = {}
        tot = 0.0
        for co, idx, d in kd.find_n(v.co, k):
            w = 1.0 / (d + 0.003) ** 2
            tot += w
            for bn, x in sw[idx].items():
                acc[bn] = acc.get(bn, 0.0) + x * w
        if part in pin:
            z0, z1, pb = pin[part]
            t = min(1.0, max(0.0, (v.co.z - z0) / max(z1 - z0, 1e-4)))
            acc = {bn: x * t for bn, x in acc.items()}
            acc[pb] = acc.get(pb, 0.0) + (1.0 - t) * tot
        ws = sorted(acc.items(), key=lambda x: -x[1])[:4]
        s = sum(x for _, x in ws)
        for bn, x in ws:
            if x / s < 0.01:
                continue
            g = groups.get(bn) or dst_ob.vertex_groups.new(name=bn)
            groups[bn] = g
            g.add([v.index], x / s, 'REPLACE')


def skin_bvh(ob, parts):
    """Árbol de búsqueda con solo las caras de piel (tronco, cuello, brazos, piernas) de un cuerpo."""
    from mathutils.bvhtree import BVHTree
    me = ob.data
    pv = [0] * len(me.vertices)
    me.attributes["part"].data.foreach_get("value", pv)
    verts = [v.co.copy() for v in me.vertices]
    polys = [list(p.vertices) for p in me.polygons if all(pv[i] in parts for i in p.vertices)]
    return BVHTree.FromPolygons(verts, polys)


def tube_loop(name, pts, radius, seg=6, closed=True, material=None):
    """Tubo fino por una curva cualquiera con marcos de transporte paralelo (no degenera cuando la curva
    va en cualquier dirección). Para ribetes de sisas y bordes cerrados."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = []
    for i in range(n):
        a = pts[(i - 1) % n] if (closed or i > 0) else pts[i]
        b = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
        tans.append((b - a).normalized())
    ref = Vector((0, 0, 1)) if abs(tans[0].z) < 0.9 else Vector((1, 0, 0))
    u = (ref - tans[0] * ref.dot(tans[0])).normalized()
    frames = []
    for i in range(n):
        if i:
            u = (u - tans[i] * u.dot(tans[i]))
            u = u.normalized() if u.length > 1e-8 else frames[-1][0]
        frames.append((u.copy(), tans[i].cross(u).normalized()))
    bm = bmesh.new()
    rings = []
    for p, (u, v) in zip(pts, frames):
        rings.append([bm.verts.new(p + (u * math.cos(2 * math.pi * k / seg) + v * math.sin(2 * math.pi * k / seg)) * radius)
                      for k in range(seg)])
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for a, b in pairs:
        # en un lazo cerrado el último marco puede ir girado respecto al primero: busca el desfase mínimo
        off = min(range(seg), key=lambda o: sum((a[k].co - b[(k + o) % seg].co).length for k in range(seg))) if b is rings[0] else 0
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1 + off) % seg], b[(k + off) % seg]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return ob
