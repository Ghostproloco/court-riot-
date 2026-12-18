"""COURT RIOT · personajes anime (v0.8) a partir de las bases CC0 de VRoid.

Qué hace, por personaje:
 1. Importa la base (cuerpo + cara) y el pelo elegidos en vroid_cast.py (archivos .vrm = glTF).
 2. Quita la ropa de la base (solo queda la piel), fija la expresión de la cara y pone los brazos en la
    pose de reposo de nuestro esqueleto (la de build_character.py), para que las 40 animaciones valgan.
 3. Gira el modelo (VRoid mira a +Y; nosotros a -Y), lo engrosa según la complexión y lo escala a la
    estatura del personaje.
 4. Crea NUESTRO esqueleto de 40 huesos en las articulaciones del modelo y le pasa los pesos de VRoid
    (renombrando sus grupos de vértices).
 5. Genera la ropa de baloncesto sobre la piel (camiseta de tirantes, camiseta de manga corta, pantalón
    corto y largo, calcetines) con los colores de equipo en el alfa del color de vértice, y reutiliza las
    zapatillas y accesorios de build_character.py.
 6. Junta la cara en un atlas de textura de 1024 px (<id>_atlas.png): el resto del personaje usa color por
    vértice. Un material por personaje.
 7. Genera las animaciones (anims.py) y exporta el GLB con el mismo formato que antes.

Uso:  bpyenv/bin/python blender/build_vroid.py kai [rocco ...]
"""
import json
import math
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

import crlib as L
import anims
from characters import CHARACTERS
from vroid_cast import CAST
import build_character as BC
from build_character import SIDES, SLOTS, VARIANTS, side_name, TEAM_NONE, TEAM_PRI, TEAM_SEC

SRC = os.path.join(BC.ROOT, "blender", "src")
ATLAS = 1024
WHITE_UV = (0.97, 0.03)       # rincón blanco del atlas: lo usan las partes sin textura

# grupos de vértices de VRoid -> nuestros huesos (lo que no está aquí: ver _target())
VG = {"J_Bip_C_Hips": "Hips", "J_Bip_C_Spine": "Spine", "J_Bip_C_Chest": "Chest", "J_Bip_C_UpperChest": "UpperChest",
      "J_Bip_C_Neck": "Neck", "J_Bip_C_Head": "Head"}
for _s, _n in (("L", "Left"), ("R", "Right")):
    VG.update({f"J_Bip_{_s}_Shoulder": f"{_n}Shoulder", f"J_Bip_{_s}_UpperArm": f"{_n}UpperArm",
               f"J_Bip_{_s}_LowerArm": f"{_n}LowerArm", f"J_Bip_{_s}_Hand": f"{_n}Hand",
               f"J_Bip_{_s}_UpperLeg": f"{_n}UpperLeg", f"J_Bip_{_s}_LowerLeg": f"{_n}LowerLeg",
               f"J_Bip_{_s}_Foot": f"{_n}Foot", f"J_Bip_{_s}_ToeBase": f"{_n}Toes",
               f"J_Bip_{_s}_Thumb1": f"{_n}Thumb1", f"J_Bip_{_s}_Thumb2": f"{_n}Thumb2", f"J_Bip_{_s}_Thumb3": f"{_n}Thumb3"})
    # (v0.12) cada dedo con sus tres falanges (antes los cuatro iban juntos, como una manopla). El corazón
    # conserva los nombres Fingers1/Fingers2 (el juego los usa para la palma) y gana Middle3.
    for _f in ("Index", "Ring", "Little"):
        for _k in (1, 2, 3):
            VG[f"J_Bip_{_s}_{_f}{_k}"] = f"{_n}{_f}{_k}"
    VG[f"J_Bip_{_s}_Middle1"] = f"{_n}Fingers1"
    VG[f"J_Bip_{_s}_Middle2"] = f"{_n}Fingers2"
    VG[f"J_Bip_{_s}_Middle3"] = f"{_n}Middle3"

FINGERS = ("Index", "Ring", "Little")


def _target(name, is_hair):
    if is_hair:
        return "Head"
    if name in VG:
        return VG[name]
    if "Bust" in name:
        return "UpperChest"
    if name.startswith("J_Adj") or "Hair" in name:
        return "Head"
    return "Hips"


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def import_vrm(path):
    """Importa un .vrm como glTF; devuelve (armature, {nombre_base: malla}) de lo importado."""
    before = set(bpy.data.objects)
    tmp = os.path.join(bpy.app.tempdir or "/tmp", "_cr_import.glb")
    shutil.copy(path, tmp)
    bpy.ops.import_scene.gltf(filepath=tmp)
    os.remove(tmp)
    new = [o for o in bpy.data.objects if o not in before]
    arm = [o for o in new if o.type == 'ARMATURE'][0]
    meshes = {}
    for o in new:
        if o.type == 'MESH':
            meshes[o.name.split(".")[0]] = o
    # nombres de las claves de forma (el importador las deja como target_N): están en el JSON del archivo
    import struct
    raw = open(path, "rb").read(4096 * 1024)
    jl = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(open(path, "rb").read(20 + jl)[20:])
    names = {}
    for m in j["meshes"]:
        tn = m.get("extras", {}).get("targetNames") or m["primitives"][0].get("extras", {}).get("targetNames")
        if tn:
            names[m["name"].split(".")[0]] = tn
    for key, ob in meshes.items():
        sk = ob.data.shape_keys
        if sk and key in names:
            for i, kb in enumerate(sk.key_blocks[1:]):
                if i < len(names[key]):
                    kb.name = names[key][i].split("_Fcl_")[-1] if "_Fcl_" in names[key][i] else names[key][i]
    return arm, meshes


def delete_faces(ob, pred):
    """Borra las caras de `ob` para las que pred(material_name, face) es cierto."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    mats = [m.name if m else "" for m in me.materials]
    kill = [f for f in bm.faces if pred(mats[f.material_index] if f.material_index < len(mats) else "", f)]
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    bm.to_mesh(me)
    bm.free()


def bake_world(ob):
    """Desemparenta y aplica la transformación del objeto a la malla (queda en coordenadas de mundo)."""
    mw = ob.matrix_world.copy()
    ob.parent = None
    ob.data.transform(mw)
    ob.matrix_world = Matrix.Identity(4)


def apply_armature(ob):
    """Aplica la deformación del esqueleto a la malla (sin operadores: malla evaluada) y quita el modificador.
    Conserva los grupos de vértices."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    old = ob.data
    ob.modifiers.clear()
    if old.shape_keys:
        ob.shape_key_clear()
    ob.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)


class VroidBuilder(BC.Builder):
    def __init__(self, cid):
        self.id = cid
        self.P = CHARACTERS[cid]
        self.C = CAST[cid]
        self.H = self.P["height"]
        L.clear_mat_cache()
        self.groups = {"body": []}
        self.cur = "body"
        P = self.P
        # materiales de la ropa (mismo esquema de colores que build_character.py)
        self.m_jersey = self.tm("jersey", "#ffffff", 0.7, TEAM_PRI)
        self.m_trim = self.tm("trim", "#ffffff", 0.6, TEAM_SEC)
        self.m_shorts = self.tm("shorts", "#d9d9d9", 0.7, TEAM_PRI)
        self.m_sec = self.tm("sec_fabric", "#ffffff", 0.75, TEAM_SEC)
        self.m_socks = self.tm("socks", P["socks"], 0.8)
        self.m_socks_alt = self.tm("socks_alt", P["alt"]["socks"], 0.8)
        self.shoe_mats = {}
        for var, spec in (("base", P["shoes"]), ("alt", P["alt"]["shoes"])):
            self.shoe_mats[var] = dict(
                upper=self.tm(f"shoe_upper_{var}", spec["upper"], 0.45), sole=self.tm(f"shoe_sole_{var}", spec["sole"], 0.6),
                accent=self.tm(f"shoe_accent_{var}", spec["accent"], 0.4), collar=self.tm(f"shoe_collar_{var}", spec["collar"], 0.6))

    # ------------------------------------------------------------------ 1-3: base anime en nuestra pose
    def load_base(self):
        C = self.C
        base = "Base_Male" if C["base"] == "male" else "Base_Female"
        arm, ms = import_vrm(os.path.join(SRC, base + ".vrm"))
        body, face = ms["Body"], ms["Face"]
        for k, o in ms.items():
            if k not in ("Body", "Face"):
                bpy.data.objects.remove(o)
        # piel sola (fuera ropa; el pelo de la base solo si es el elegido)
        keep_hair = C["hair"] == "base"
        delete_faces(body, lambda mn, f: not ("SKIN" in mn or (keep_hair and "HAIR" in mn)))
        delete_faces(face, lambda mn, f: "EyeExtra" in mn)
        # expresión fija
        sk = face.data.shape_keys
        if sk:
            for kb in sk.key_blocks[1:]:
                kb.value = 0.0
                for want, v in C.get("expr", {}).items():
                    if kb.name.lower() == want.lower():
                        kb.value = v
            basis = sk.key_blocks[0]
            n = len(face.data.vertices)
            co = np.zeros(n * 3, np.float32)
            basis.data.foreach_get("co", co)
            mix = co.copy()
            for kb in sk.key_blocks[1:]:
                if kb.value > 0:
                    kc = np.zeros(n * 3, np.float32)
                    kb.data.foreach_get("co", kc)
                    mix += (kc - co) * kb.value
            face.shape_key_clear()
            face.data.vertices.foreach_set("co", mix)
        self._sculpt_face(face)
        hair = None
        if C["hair"] not in ("base", "buzz"):
            harm, hms = import_vrm(os.path.join(SRC, C["hair"] + ".vrm"))
            hair = [o for k, o in hms.items() if k.startswith("Hair")][0]
            hback = hms.get("Body")     # la capa de atrás del pelo va dentro del cuerpo de la muestra
            for k, o in hms.items():
                if o not in (hair, hback):
                    bpy.data.objects.remove(o)
            drop = C.get("hair_drop", ())
            for o in [x for x in (hair, hback) if x is not None]:
                apply_armature(o)       # en reposo: solo la deja en su sitio
                bake_world(o)
            delete_faces(hair, lambda mn, f: any(d in mn for d in drop))
            if hback is not None:
                delete_faces(hback, lambda mn, f: "HAIR" not in mn)
                if len(hback.data.polygons):
                    # unir a la malla del pelo (materiales incluidos; los pesos se rehacen: todo a la cabeza)
                    off = len(hair.data.materials)
                    for m in hback.data.materials:
                        hair.data.materials.append(m)
                    bm = bmesh.new()
                    bm.from_mesh(hair.data)
                    tmp = bmesh.new()
                    tmp.from_mesh(hback.data)
                    for f in tmp.faces:
                        f.material_index += off
                    me2 = bpy.data.meshes.new("_hb")
                    tmp.to_mesh(me2)
                    tmp.free()
                    bm.from_mesh(me2)
                    bm.to_mesh(hair.data)
                    bm.free()
                    bpy.data.meshes.remove(me2)
                bpy.data.objects.remove(hback)
            bpy.data.objects.remove(harm)
            # pelo pesado (algunas muestras pasan de 15.000 triángulos): se simplifica a ~9.000 para el móvil
            tris = sum(len(p.vertices) - 2 for p in hair.data.polygons)
            if tris > 9500:
                mod = hair.modifiers.new("dec", 'DECIMATE')
                mod.ratio = 9000.0 / tris
                apply_armature(hair)
        self._pose_arms(arm)
        for o in (body, face):
            apply_armature(o)
        # articulaciones (mundo, ya en nuestra pose de brazos)
        pb = arm.pose.bones
        mw = arm.matrix_world
        self.vj = {b.name: mw @ b.head for b in pb}
        self.vj_tail = {b.name: mw @ b.tail for b in pb}
        for o in (body, face):
            bake_world(o)
        bpy.data.objects.remove(arm)
        # VRoid mira a +Y: giro de 180° (así la izquierda del personaje queda en +X, como en nuestro esqueleto)
        R = Matrix.Rotation(math.pi, 4, 'Z')
        objs = [o for o in (body, face, hair) if o is not None]
        for o in objs:
            o.data.transform(R)
        for d in (self.vj, self.vj_tail):
            for k in d:
                d[k] = R @ d[k]
        self.body_src, self.face_src, self.hair_src = body, face, hair
        self.vobjs = objs

    def _pose_arms(self, arm):
        """Brazos de la T de VRoid a la pose de reposo de nuestro esqueleto (brazo 52° abajo, antebrazo 60°,
        algo hacia delante). En VRoid delante es +Y y la izquierda del personaje es -X."""
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='POSE')
        for s, k in (("L", -1), ("R", 1)):
            d1 = Vector((k * math.cos(math.radians(52)), 0.06, -math.sin(math.radians(52)))).normalized()
            d2 = Vector((k * math.cos(math.radians(60)), 0.14, -math.sin(math.radians(60)))).normalized()
            # (los huesos importados no apuntan a su hijo: la dirección sale de la cabeza del hijo)
            for bn, child, want in ((f"J_Bip_{s}_UpperArm", f"J_Bip_{s}_LowerArm", d1), (f"J_Bip_{s}_LowerArm", f"J_Bip_{s}_Hand", d2)):
                bpy.context.view_layer.update()
                pbn = arm.pose.bones[bn]
                cur = (arm.pose.bones[child].head - pbn.head).normalized()
                q = cur.rotation_difference(want)
                M = pbn.matrix.copy()
                rot = q.to_matrix().to_4x4()
                head = M.translation.copy()
                M.translation = Vector()
                M = rot @ M
                M.translation = head
                pbn.matrix = M
        bpy.context.view_layer.update()
        bpy.ops.object.mode_set(mode='OBJECT')

    # ------------------------------------------------------------------ complexión y estatura
    def shape_body(self):
        C = self.C
        bulk, headk = C.get("bulk", 1.0), C.get("head", 1.0)
        vj = self.vj
        # segmentos de huesos (cabeza, cola) para engrosar en radial
        segs = {}
        for n in vj:
            if n.startswith("J_Bip"):
                segs[n] = (vj[n], self.vj_tail[n])
        no_bulk = ("Head", "Neck", "Hand", "Index", "Middle", "Ring", "Little", "Thumb", "Foot", "ToeBase", "Eye")
        # (v0.12) cuerpo de jugador: brazos, antebrazos, muslos y gemelos más gruesos y pecho algo más ancho
        # (las bases de VRoid son muy delgadas). «ath» de cada personaje gradúa el efecto.
        ath = C.get("ath", 1.0)
        SEG = (("UpperArm", 0.16), ("LowerArm", 0.10), ("UpperLeg", 0.07), ("LowerLeg", 0.07), ("UpperChest", 0.05), ("Chest", 0.04))

        girth = C.get("girth", {})      # (Reborn) complexión propia: multiplicador por segmento

        def seg_k(n):
            g = 1.0
            for key, x in girth.items():
                if key in n:
                    g = x
                    break
            for key, x in SEG:
                if key in n:
                    return (1.0 + x * ath) * g
            return g
        # (Reborn) tronco más ancho que profundo (espalda en V del jugador fuerte); 1.0 = como antes
        tw, td = C.get("torso_w", 1.0), C.get("torso_d", 1.0)
        TORSO = ("Spine", "Chest", "UpperChest")
        neck = vj["J_Bip_C_Neck"]
        for o in self.vobjs:
            me = o.data
            gi = {g.index: g.name for g in o.vertex_groups}
            for v in me.vertices:
                p = v.co.copy()
                acc = Vector()
                wsum = 0.0
                hw = 0.0
                for g in v.groups:
                    n = gi.get(g.group, "")
                    w = g.weight
                    if w <= 0:
                        continue
                    if "Head" in n or "Hair" in n or "Adj" in n:
                        hw += w
                    elif "Neck" in n:
                        hw += 0.5 * w
                    b = bulk * seg_k(n) if (n in segs and not any(t in n for t in no_bulk)) else 1.0
                    tors = n in segs and any(n.endswith(x) for x in TORSO) and (tw != 1.0 or td != 1.0)
                    if n in segs and (b != 1.0 or tors):
                        a, c = segs[n]
                        ab = c - a
                        t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
                        q = a + ab * t
                        r = (p - q) * b
                        if tors:
                            r = Vector((r.x * tw, r.y * td, r.z))
                        acc += (q + r) * w
                    else:
                        acc += p * w
                    wsum += w
                if wsum > 0:
                    p = acc / wsum
                if o is self.hair_src:
                    hw = 1.0
                if headk != 1.0 and hw > 0:
                    k = 1.0 + (headk - 1.0) * min(1.0, hw)
                    p = neck + (p - neck) * k
                v.co = p
        self._retarget_limbs(C.get("prop", {}))
        self._shoulders_hands(C.get("shoulder_dx", 0.022 * ath), C.get("hand_k", 1.0 + 0.08 * ath))
        hs = C.get("hair_scale", 1.0)
        if hs != 1.0 and self.hair_src is not None:
            hc = vj["J_Bip_C_Head"] + Vector((0, 0, 0.08))
            for v in self.hair_src.data.vertices:
                v.co = hc + (v.co - hc) * hs
        # estatura: la coronilla (sin pelo) a H
        top = max(v.co.z for v in self.face_src.data.vertices)
        sc = self.H / top
        S = Matrix.Scale(sc, 4)
        for o in self.vobjs:
            o.data.transform(S)
        for d in (self.vj, self.vj_tail):
            for k in d:
                d[k] = S @ d[k]
        self.head_top = self.H

    # (Reborn) proporciones de referencia (fracción de la estatura; ver game/tools/char_lab.gd → REF).
    # Las bases de VRoid traen el brazo (hombro-codo) muy corto (0,126 H, humano ≈ 0,186 H) y el antebrazo
    # largo: el codo queda alto y el antebrazo parece desproporcionado. El muslo es corto y la espinilla larga.
    PROP = dict(upper=0.165, fore=0.137, thigh=0.243)

    def _retarget_limbs(self, prop):
        """(Reborn) Cambia la longitud de brazo, antebrazo y muslo ESTIRANDO a lo largo de cada hueso: un
        vértice del brazo se mueve según su posición en el segmento (nada en el hombro, todo en el codo) y su
        peso; lo que cuelga del codo se mueve entero. La pierna conserva su longitud total (solo sube o baja
        la rodilla), así que los pies siguen en el suelo y la estatura no cambia."""
        P = dict(self.PROP)
        P.update(prop)
        vj, vt = self.vj, self.vj_tail
        top = max(v.co.z for v in self.face_src.data.vertices)
        log = []
        for v in ("L", "R"):
            def J(n):
                return vj[f"J_Bip_{v}_{n}"]
            sh, el, wr = J("UpperArm"), J("LowerArm"), J("Hand")
            hp, kn, an = J("UpperLeg"), J("LowerLeg"), J("Foot")
            u1, u2 = (el - sh), (wr - el)
            d1 = u1.normalized() * (P["upper"] * top - u1.length)
            d2 = u2.normalized() * (P["fore"] * top - u2.length)
            l1, l2 = (kn - hp), (an - kn)
            dk = l1.normalized() * (P["thigh"] * top - l1.length)
            # la rodilla se mueve a lo largo del muslo; para conservar el largo total de la pierna, el tobillo
            # no se mueve y la espinilla absorbe la diferencia (casi la misma dirección)
            log.append((v, round(u1.length / top, 3), round(u2.length / top, 3), round(l1.length / top, 3)))
            hand_keys = ("Hand", "Index", "Middle", "Ring", "Little", "Thumb")

            def disp(name, p):
                if f"_{v}_" not in name:
                    return None
                if name.endswith("UpperArm"):
                    t = max(0.0, min(1.0, (p - sh).dot(u1) / u1.length_squared))
                    return d1 * t
                if name.endswith("LowerArm"):
                    t = max(0.0, min(1.0, (p - el).dot(u2) / u2.length_squared))
                    return d1 + d2 * t
                if any(k in name for k in hand_keys):
                    return d1 + d2
                if name.endswith("UpperLeg"):
                    t = max(0.0, min(1.0, (p - hp).dot(l1) / l1.length_squared))
                    return dk * t
                if name.endswith("LowerLeg"):
                    t = max(0.0, min(1.0, (p - kn).dot(l2) / l2.length_squared))
                    return dk * (1.0 - t)
                return None
            for o in self.vobjs:
                gi = {g.index: g.name for g in o.vertex_groups}
                for vert in o.data.vertices:
                    acc = Vector()
                    tot = 0.0
                    moved = False
                    p = vert.co.copy()
                    for g in vert.groups:
                        if g.weight <= 0:
                            continue
                        tot += g.weight
                        dd = disp(gi.get(g.group, ""), p)
                        if dd is not None:
                            acc += dd * g.weight
                            moved = True
                    if moved and tot > 0:
                        vert.co = p + acc / tot
            for d in (vj, vt):
                for key in list(d.keys()):
                    if f"_{v}_" not in key:
                        continue
                    if any(k in key for k in hand_keys) or (d is vt and key.endswith("LowerArm")):
                        d[key] = d[key] + d1 + d2
                    elif (d is vj and key.endswith("LowerArm")) or (d is vt and key.endswith("UpperArm")):
                        d[key] = d[key] + d1
                    elif (d is vj and key.endswith("LowerLeg")) or (d is vt and key.endswith("UpperLeg")):
                        d[key] = d[key] + dk
        print("proporciones antes (brazo, antebrazo, muslo / estatura):", log)

    def _shoulders_hands(self, dx, hk):
        """(v0.12) Hombros más anchos (el brazo entero se separa dx del cuerpo; la clavícula, a medias) y manos
        algo más grandes (escala hk desde la muñeca). Se mueven igual la malla y las articulaciones."""
        vj, vt = self.vj, self.vj_tail
        for v in ("L", "R"):
            sx = 1.0 if vj[f"J_Bip_{v}_UpperArm"].x > vj["J_Bip_C_Neck"].x else -1.0
            off = Vector((sx * dx, 0, 0))
            wr = vj[f"J_Bip_{v}_Hand"].copy()
            hand_keys = ("Hand", "Index", "Middle", "Ring", "Little", "Thumb")
            for o in self.vobjs:
                gi = {g.index: g.name for g in o.vertex_groups}
                for vert in o.data.vertices:
                    arm = 0.0
                    hand = 0.0
                    tot = 0.0
                    for g in vert.groups:
                        n = gi.get(g.group, "")
                        if g.weight <= 0:
                            continue
                        tot += g.weight
                        if f"_{v}_" not in n:
                            continue
                        if "Shoulder" in n:
                            arm += 0.5 * g.weight
                        elif any(t in n for t in ("UpperArm", "LowerArm") + hand_keys):
                            arm += g.weight
                        if any(t in n for t in hand_keys):
                            hand += g.weight
                    if tot <= 0 or (arm <= 0 and hand <= 0):
                        continue
                    arm /= tot
                    hand /= tot
                    p = vert.co.copy()
                    if hand > 0:
                        p = p + (wr + (p - wr) * hk - p) * hand
                    vert.co = p + off * arm
            for d in (vj, vt):
                for k in list(d.keys()):
                    if f"_{v}_" not in k:
                        continue
                    if any(t in k for t in hand_keys) and k != f"J_Bip_{v}_Hand":
                        d[k] = wr + (d[k] - wr) * hk
                    if any(t in k for t in ("UpperArm", "LowerArm") + hand_keys):
                        d[k] = d[k] + off
                    elif "Shoulder" in k and d is vt:
                        d[k] = d[k] + off                 # la cola de la clavícula es el hombro; la raíz no se mueve

    def _sculpt_face(self, face):
        """(Reborn) Rasgos propios por personaje sobre la cara de VRoid (antes todas eran la misma cara con otro
        color). C["face"]: eyes (tamaño de los ojos), tilt (grados; + = rabillo exterior arriba, mirada afilada),
        jaw (anchura de la mandíbula), chin (alargar la barbilla, fracción de la distancia ojos-boca),
        brow (subir/bajar las cejas, misma unidad) y cheek (anchura de los pómulos)."""
        F = self.C.get("face")
        if not F:
            return
        me = face.data
        mats = [m.name if m else "" for m in me.materials]
        vmat = {}
        for p in me.polygons:
            for i in p.vertices:
                vmat.setdefault(i, mats[p.material_index])
        V = me.vertices
        EYE = ("EyeIris", "EyeWhite", "EyeHighlight", "FaceEyelash", "FaceEyeline")

        def ids(keys):
            return [i for i, mn in vmat.items() if any(k in mn for k in keys)]
        iris = ids(("EyeIris",))
        mouth = ids(("FaceMouth",))
        if not iris or not mouth:
            print("cara: sin ojos o boca, no se esculpe")
            return
        ec = {}
        for sd in (1, -1):
            pts = [V[i].co for i in iris if V[i].co.x * sd > 0]
            ec[sd] = sum(pts, Vector()) / max(len(pts), 1)
        eye_z = (ec[1].z + ec[-1].z) / 2
        mz = sum((V[i].co.z for i in mouth)) / len(mouth)
        D = max(eye_z - mz, 1e-4)
        skin_y = [V[i].co.y for i, mn in vmat.items() if "SKIN" in mn]
        y_front, y_back = min(skin_y), max(skin_y)
        z_min = min(V[i].co.z for i in vmat)
        eyes, tilt = F.get("eyes", 1.0), math.radians(F.get("tilt", 0.0))
        jaw, chin, brow, cheek = F.get("jaw", 1.0), F.get("chin", 0.0), F.get("brow", 0.0), F.get("cheek", 1.0)
        eye_ids = set(ids(EYE))
        brow_ids = set(ids(("FaceBrow",)))
        for i, mn in vmat.items():
            v = V[i]
            co = v.co.copy()
            if i in eye_ids:
                sd = 1 if co.x > 0 else -1
                c = ec[sd]
                d = co - c
                ca, sa = math.cos(tilt * sd), math.sin(tilt * sd)
                dx, dz = d.x * ca - d.z * sa, d.x * sa + d.z * ca
                co = Vector((c.x + dx * eyes, co.y, c.z + dz * eyes))
            elif i in brow_ids:
                sd = 1 if co.x > 0 else -1
                co.z += brow * D
                # las cejas siguen la inclinación de los ojos (la mitad)
                co.z += math.sin(tilt * 0.5) * (co.x - ec[sd].x) * sd
            # parte delantera (no toca la nuca ni la costura del cuello)
            fr = max(0.0, min(1.0, (y_back - co.y) / max(y_back - y_front, 1e-4) * 2.5))
            # la costura con el cuello (lo más bajo de la cara) no se mueve: no se abre un hueco con el cuerpo
            fr *= max(0.0, min(1.0, (co.z - z_min) / (0.45 * D)))
            if co.z < mz + 0.35 * D:
                t = max(0.0, min(1.0, (mz + 0.35 * D - co.z) / (1.35 * D)))
                co.x *= 1.0 + (jaw - 1.0) * t * fr
            if co.z < mz:
                t = max(0.0, min(1.0, (mz - co.z) / (0.9 * D)))
                co.z -= chin * D * t * fr
            if abs(co.z - (eye_z - 0.45 * D)) < 0.6 * D and i not in eye_ids:
                t = 1.0 - abs(co.z - (eye_z - 0.45 * D)) / (0.6 * D)
                co.x *= 1.0 + (cheek - 1.0) * t * fr
            v.co = co
        print("cara esculpida:", {k: F[k] for k in F})

    # ------------------------------------------------------------------ esqueleto
    def compute_joints(self):
        vj = self.vj
        J = {}

        def g(n):
            return vj[n].copy()
        J["hips"] = g("J_Bip_C_Hips")
        J["spine"] = g("J_Bip_C_Spine")
        J["chest"] = g("J_Bip_C_Chest")
        J["uchest"] = g("J_Bip_C_UpperChest")
        J["neck"] = g("J_Bip_C_Neck")
        J["head"] = g("J_Bip_C_Head")
        J["top"] = Vector((J["head"].x, J["head"].y, self.H))
        for s in SIDES:
            v = "L" if s == "L" else "R"
            J[f"clav{s}"] = g(f"J_Bip_{v}_Shoulder")
            J[f"sh{s}"] = g(f"J_Bip_{v}_UpperArm")
            J[f"el{s}"] = g(f"J_Bip_{v}_LowerArm")
            J[f"wr{s}"] = g(f"J_Bip_{v}_Hand")
            mid1 = g(f"J_Bip_{v}_Middle1")
            J[f"hd{s}"] = (mid1 - J[f"wr{s}"]).normalized()
            J[f"hl{s}"] = (vj[f"J_Bip_{v}_Middle3_end"] - J[f"wr{s}"]).length if f"J_Bip_{v}_Middle3_end" in vj else 0.19
            J[f"palm_end{s}"] = mid1
            J[f"fmid{s}"] = g(f"J_Bip_{v}_Middle2")
            J[f"ftip{s}"] = vj.get(f"J_Bip_{v}_Middle3_end", self.vj_tail[f"J_Bip_{v}_Middle3"]).copy()
            J[f"th0{s}"] = g(f"J_Bip_{v}_Thumb1")
            J[f"th1{s}"] = g(f"J_Bip_{v}_Thumb2")
            J[f"th2{s}"] = g(f"J_Bip_{v}_Thumb3")
            J[f"th3{s}"] = vj.get(f"J_Bip_{v}_Thumb3_end", self.vj_tail[f"J_Bip_{v}_Thumb3"]).copy()
            J[f"m3{s}"] = g(f"J_Bip_{v}_Middle3")
            for f in FINGERS:
                for k in (1, 2, 3):
                    J[f"{f}{k}{s}"] = g(f"J_Bip_{v}_{f}{k}")
                J[f"{f}4{s}"] = vj.get(f"J_Bip_{v}_{f}3_end", self.vj_tail[f"J_Bip_{v}_{f}3"]).copy()
            J[f"hip{s}"] = g(f"J_Bip_{v}_UpperLeg")
            J[f"knee{s}"] = g(f"J_Bip_{v}_LowerLeg")
            J[f"ankle{s}"] = g(f"J_Bip_{v}_Foot")
            J[f"ball{s}"] = g(f"J_Bip_{v}_ToeBase")
            te = vj.get(f"J_Bip_{v}_ToeBase_end", self.vj_tail[f"J_Bip_{v}_ToeBase"]).copy()
            J[f"toe{s}"] = Vector((te.x, te.y, 0.02))
        self.J = J
        self.sz = J["neck"].z
        self.chin_z = J["head"].z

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
            B += [
                (f"{n}Shoulder", J[f"clav{s}"], J[f"sh{s}"], "UpperChest", 0),
                (f"{n}UpperArm", J[f"sh{s}"], J[f"el{s}"], f"{n}Shoulder", 0),
                (f"{n}LowerArm", J[f"el{s}"], J[f"wr{s}"], f"{n}UpperArm", 0),
                (f"{n}Hand", J[f"wr{s}"], J[f"palm_end{s}"], f"{n}LowerArm", 0),
                (f"{n}Fingers1", J[f"palm_end{s}"], J[f"fmid{s}"], f"{n}Hand", 0),
                (f"{n}Fingers2", J[f"fmid{s}"], J[f"m3{s}"], f"{n}Fingers1", 0),
                (f"{n}Middle3", J[f"m3{s}"], J[f"ftip{s}"], f"{n}Fingers2", 0),
                (f"{n}Thumb1", J[f"th0{s}"], J[f"th1{s}"], f"{n}Hand", 0),
                (f"{n}Thumb2", J[f"th1{s}"], J[f"th2{s}"], f"{n}Thumb1", 0),
                (f"{n}Thumb3", J[f"th2{s}"], J[f"th3{s}"], f"{n}Thumb2", 0),
                (f"{n}UpperLeg", J[f"hip{s}"], J[f"knee{s}"], "Hips", 0),
                (f"{n}LowerLeg", J[f"knee{s}"], J[f"ankle{s}"], f"{n}UpperLeg", 0),
                (f"{n}Foot", J[f"ankle{s}"], J[f"ball{s}"], f"{n}LowerLeg", 0),
                (f"{n}Toes", J[f"ball{s}"], J[f"toe{s}"], f"{n}Foot", 0),
            ]
            for f in FINGERS:
                B += [(f"{n}{f}1", J[f"{f}1{s}"], J[f"{f}2{s}"], f"{n}Hand", 0),
                      (f"{n}{f}2", J[f"{f}2{s}"], J[f"{f}3{s}"], f"{n}{f}1", 0),
                      (f"{n}{f}3", J[f"{f}3{s}"], J[f"{f}4{s}"], f"{n}{f}2", 0)]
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

    def remap_weights(self, ob, is_hair=False):
        """Grupos de VRoid -> nuestros huesos (sumando los que caen en el mismo)."""
        gi = {g.index: g.name for g in ob.vertex_groups}
        per = []
        for v in ob.data.vertices:
            acc = {}
            for g in v.groups:
                t = _target(gi.get(g.group, ""), is_hair)
                acc[t] = acc.get(t, 0.0) + g.weight
            tot = sum(acc.values())
            if tot <= 1e-6:
                acc, tot = {"Head" if is_hair else "Hips": 1.0}, 1.0
            per.append({k: w / tot for k, w in acc.items() if w / tot > 0.005})
        ob.vertex_groups.clear()
        groups = {}
        for i, acc in enumerate(per):
            for k, w in acc.items():
                if k not in groups:
                    groups[k] = ob.vertex_groups.new(name=k)
                groups[k].add([i], w, 'REPLACE')

    # ------------------------------------------------------------------ utilidades de malla
    def add(self, ob, part=None):
        side = {BC.P_SHOE_L: "L", BC.P_SOCK_L: "L", BC.P_ARMTRIM_L: "L",
                BC.P_SHOE_R: "R", BC.P_SOCK_R: "R", BC.P_ARMTRIM_R: "R"}.get(part)
        if side:
            ob["cr_side"] = side      # (Reborn) _transfer: la pieza solo sigue a los huesos de su lado
        self.groups.setdefault(self.cur, []).append(ob)
        return ob

    def _vweights(self, ob):
        gi = {g.index: g.name for g in ob.vertex_groups}
        return [{gi[g.group]: g.weight for g in v.groups if g.weight > 0} for v in ob.data.vertices]

    @staticmethod
    def _sumw(w, keys):
        return sum(x for k, x in w.items() if any(t in k for t in keys))

    def skin_region(self, name, pred, offset, mat, src=None, override=None, smooth=0, min_off=0.006, cuts=()):
        """Prenda pegada al cuerpo: copia las caras de la piel que cumplen pred(centro, pesos, normal), las
        separa offset(co, normal, pesos) metros por su normal y conserva los pesos de la piel (la prenda se
        deforma igual que el cuerpo de debajo). override(co, normal) -> (hex, equipo) o None, por vértice."""
        src = src or self.skin
        W = self._vweights(src)
        bm = bmesh.new()
        bm.from_mesh(src.data)
        # cortes rectos (bajos, cintura, puños): se parte la malla por esos planos antes de elegir caras
        # (v0.12) un corte puede ser una altura z o un plano (punto, normal): p. ej. perpendicular al antebrazo
        for z in cuts:
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            pco, pno = (Vector((0, 0, z)), Vector((0, 0, 1))) if not isinstance(z, tuple) else (Vector(z[0]), Vector(z[1]))
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=pco, plane_no=pno, dist=0.0005)
        bm.verts.index_update()
        bm.verts.ensure_lookup_table()
        dl = bm.verts.layers.deform.active
        if dl is not None:
            gi = {g.index: g.name for g in src.vertex_groups}
            W = [{gi[g]: x for g, x in v[dl].items() if x > 0} for v in bm.verts]
        kill = []
        for f in bm.faces:
            c = f.calc_center_median()
            w = {}
            for v in f.verts:
                for k, x in W[v.index].items():
                    w[k] = w.get(k, 0.0) + x / len(f.verts)
            if not pred(c, w, f.normal):
                kill.append(f)
        idx_w = {}
        for v in bm.verts:
            idx_w[v] = W[v.index]
        bmesh.ops.delete(bm, geom=kill, context='FACES')
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context='VERTS')
        bm.normal_update()
        ov = {}
        for v in bm.verts:
            w = idx_w[v]
            n = v.normal.copy()
            co0 = v.co.copy()
            v.co = v.co + n * offset(co0, n, w)
            if override:
                r = override(co0, n)
                if r:
                    ov[v.index] = r
        if smooth:
            self._smooth_cloth(bm, smooth, min_off * self.k if src is None else 0.0)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        L.link(ob)
        for g in src.vertex_groups:
            ob.vertex_groups.new(name=g.name)
        me.materials.append(mat)
        for p in me.polygons:
            p.material_index = 0
            p.use_smooth = True
        ob["vcol_override"] = json.dumps({str(k): v for k, v in ov.items()})
        self.add(ob)
        return ob

    def _smooth_cloth(self, bm, iters, min_off):
        """Tela en vez de piel pintada: suaviza la prenda (los bordes solo a lo largo del borde, para que no
        queden dientes) y la vuelve a sacar por fuera de la piel si se ha metido."""
        bnd = {v for v in bm.verts if v.is_boundary}
        nb = {}
        for v in bm.verts:
            if v in bnd:
                nb[v] = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
            else:
                nb[v] = [e.other_vert(v) for e in v.link_edges]
        for _ in range(iters):
            new = {}
            for v, ns in nb.items():
                if len(ns) >= 2:
                    avg = sum((u.co for u in ns), Vector()) / len(ns)
                    new[v] = v.co.lerp(avg, 0.5)
            for v, c in new.items():
                v.co = c
        if min_off > 0 and getattr(self, "_sk_bvh", None) is not None:
            for v in bm.verts:
                hit = self._sk_bvh.find_nearest(v.co)
                if hit[0] is None:
                    continue
                pnt, nrm = hit[0], hit[1]
                d = (v.co - pnt).dot(nrm)
                if d < min_off:
                    v.co = pnt + nrm * min_off
        bm.normal_update()

    def _seg_t(self, co, a, b):
        ab = b - a
        return (co - a).dot(ab) / max(ab.length_squared, 1e-9)

    # ------------------------------------------------------------------ ropa
    def clothes(self):
        J, H = self.J, self.H
        self.k = H / 1.85
        for slot in SLOTS:
            for var in VARIANTS:
                self.cur = f"{slot}_{var}"
                getattr(self, f"{slot}_{var}")()
        self.cur = "body"

    def _armw(self, w):
        return self._sumw(w, ("UpperArm", "LowerArm", "Hand", "Fingers", "Thumb", "Index", "Middle", "Ring", "Little"))

    def _legw(self, w):
        return self._sumw(w, ("UpperLeg", "LowerLeg", "Foot", "Toes"))

    def _headw(self, w):
        return self._sumw(w, ("Head", "Neck"))

    def _torso_pred(self, sleeve_t):
        J, k = self.J, self.k
        nz, ny = J["neck"].z, J["neck"].y
        top_z = J["uchest"].z + 0.015 * k       # por encima de aquí, solo tirantes (o manga)

        def pred(c, w, n):
            if self._sumw(w, ("Head",)) > 0.2 or self._legw(w) > 0.55 or c.z < self._hem():
                return False
            if c.z > nz + 0.01 * k:
                return False
            # cuello redondo (más bajo delante)
            if abs(c.x) < 0.075 * k and c.z > nz - (0.07 if c.y < ny else 0.025) * k:
                return False
            if sleeve_t is None:
                if self._armw(w) > 0.12:
                    return False
                if c.z > top_z:
                    if c.y > ny and abs(c.x) <= 0.13 * k and c.z < nz - 0.035 * k:
                        return True                                 # espalda más alta que el pecho
                    return 0.062 * k <= abs(c.x) <= 0.13 * k        # tirantes
                return True
            # manga corta: brazo solo hasta sleeve_t del húmero
            if self._sumw(w, ("LowerArm", "Hand", "Fingers", "Thumb", "Index", "Middle", "Ring", "Little")) > 0.15:
                return False
            for s in SIDES:
                if self._sumw(w, (f"{side_name(s)}UpperArm",)) > 0.3:
                    return self._seg_t(c, J[f"sh{s}"], J[f"el{s}"]) < sleeve_t
            return True
        return pred

    def _jersey_override(self, c, n):
        return None

    def top_base(self):
        k = self.k
        ob = self.skin_region("jersey", self._torso_pred(None), lambda co, n, w: 0.014 * k + 0.008 * k * max(0.0, -n.y) + self._hang(co), self.m_jersey,
                              override=self._trim_edge, smooth=6, min_off=0.008,
                              cuts=(self._hem(),))
        self._numbers(ob)

    def top_alt(self):
        k = self.k
        ob = self.skin_region("tee", self._torso_pred(0.55), lambda co, n, w: 0.018 * k + 0.008 * k * max(0.0, -n.y), self.m_jersey,
                              override=self._trim_edge, smooth=8, min_off=0.009,
                              cuts=(self._hem(),))
        self._numbers(ob, front=False)

    def _hang(self, co):
        """(v0.12) Camiseta suelta: por debajo del pecho se separa cada vez más del cuerpo (cae recta desde el
        pecho en vez de ceñirse a la cintura, como una de baloncesto)."""
        J, k = self.J, self.k
        z0, z1 = J["chest"].z, self._hem()
        u = max(0.0, min(1.0, (z0 - co.z) / max(z0 - z1, 1e-6)))
        return 0.024 * k * math.sin(math.pi * 0.85 * u)

    def _hem(self):
        """(v0.12) Bajo de la camiseta: metida por dentro del pantalón (antes bajaba hasta la entrepierna y,
        al no poder cubrir las piernas, dejaba un pico como de maillot)."""
        return self.J["hips"].z + 0.03 * self.k

    def _trim_edge(self, c, n):
        return None

    def _bottom(self, name, hem, grow, mat):
        J, k = self.J, self.k
        top = J["hips"].z + 0.075 * k
        span = top - hem

        def pred(c, w, n):
            if self._armw(w) > 0.2 or self._headw(w) > 0.1:
                return False
            return hem < c.z < top and (self._legw(w) + self._sumw(w, ("Hips", "Spine"))) > 0.5

        def off(co, n, w):
            u = max(0.0, min(1.0, (top - co.z) / span))
            band = 0.028 if co.z > top - 0.07 * k else 0.0     # (v0.12) cintura por fuera de la camiseta metida
            # (Reborn) por dentro del muslo la pernera apenas se separa: antes crecía igual por todos lados, las
            # dos perneras se tocaban y el pantalón se leía como una falda (sobre todo del color de la camiseta)
            inner = max(0.0, -n.x * (1 if co.x > 0 else -1))
            g = grow * u * (1.0 - 0.8 * inner)
            return (0.012 + g + band) * k

        def ov(co, n):
            if co.z > top - 0.035 * k:
                return ("#ffffff", TEAM_SEC)      # cintura
            if co.z < hem + 0.035 * k:
                return ("#ffffff", TEAM_SEC)      # (Reborn) remate del bajo: separa el pantalón de la pierna
            if n.x * (1 if co.x > 0 else -1) > 0.85 and co.z < top - 0.06 * k:
                return ("#ffffff", TEAM_SEC)      # franja lateral
            return None
        return self.skin_region(name, pred, off, mat, override=ov, smooth=6, min_off=0.009, cuts=(hem, top))

    def bottom_base(self):
        J = self.J
        # (Reborn) por encima de la rodilla (antes la tapaba: con la camiseta parecía un vestido)
        self._bottom("shorts", J["kneeL"].z + 0.065 * self.k, 0.038, self.m_shorts)

    def bottom_alt(self):
        J = self.J
        self._bottom("long", (J["kneeL"].z + J["ankleL"].z) * 0.5, 0.018, self.m_sec)

    def _socks_v(self, mat, h):
        J, k = self.J, self.k
        zt = J["ankleL"].z + h * self.H

        def pred(c, w, n):
            return self._legw(w) > 0.5 and c.z < zt
        self.skin_region("socks", pred, lambda co, n, w: 0.004 * k, mat, cuts=(zt,))

    def shoes_base(self):
        self._socks_v(self.m_socks, 0.1)
        for s in SIDES:
            self.shoe(s, self.P["shoes"], self.shoe_mats["base"])

    def shoes_alt(self):
        alt = self.P["alt"]
        self._socks_v(self.m_socks_alt, alt.get("sock_h", 0.1))
        for s in SIDES:
            self.shoe(s, alt["shoes"], self.shoe_mats["alt"])

    def _accessories(self, ex):
        J, k = self.J, self.k
        if "headband" in ex:
            self._headband()
        for s in SIDES:
            n = side_name(s)
            sh, el, wr = J[f"sh{s}"], J[f"el{s}"], J[f"wr{s}"]
            kn, an, hp = J[f"knee{s}"], J[f"ankle{s}"], J[f"hip{s}"]
            if f"wristband_{s}" in ex:
                # (v0.12) bordes rectos: se corta la piel por dos planos perpendiculares al antebrazo (antes el
                # borde seguía los triángulos y salía en dientes de sierra)
                ax = (wr - el).normalized()
                cw = ((tuple(el.lerp(wr, 0.72)), tuple(ax)), (tuple(el.lerp(wr, 0.93)), tuple(ax)))
                self.skin_region("wristband", lambda c, w, nn, n=n, el=el, wr=wr: self._sumw(w, (f"{n}LowerArm", f"{n}Hand")) > 0.6
                                 and 0.72 < self._seg_t(c, el, wr) < 0.93, lambda co, nn, w: 0.008 * k, self.m_trim, cuts=cw)
            if f"sleeve_{s}" in ex:
                self.skin_region("sleeve", lambda c, w, nn, n=n, sh=sh, el=el, wr=wr: self._sumw(w, (f"{n}UpperArm", f"{n}LowerArm")) > 0.6
                                 and (self._seg_t(c, sh, el) > 0.15 if self._sumw(w, (f"{n}UpperArm",)) > 0.5 else self._seg_t(c, el, wr) < 0.85),
                                 lambda co, nn, w: 0.005 * k, self.m_trim)
            if f"knee_sleeve_{s}" in ex:
                self.skin_region("kneesleeve", lambda c, w, nn, n=n, hp=hp, kn=kn, an=an: self._sumw(w, (f"{n}UpperLeg", f"{n}LowerLeg")) > 0.6
                                 and kn.z - 0.12 * k < c.z < kn.z + 0.09 * k, lambda co, nn, w: 0.008 * k, self.m_trim,
                                 cuts=(kn.z - 0.12 * k, kn.z + 0.09 * k))

    def _headband(self):
        """Cinta: anillo apoyado por fuera del pelo y la frente (rayos desde fuera hacia el centro)."""
        J, k = self.J, self.k
        tgt = [o for o in (self.face_src, self.hair_src, getattr(self, "buzz", None)) if o is not None]
        bvhs = [BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get()) for o in tgt]
        hz, top = J["head"].z, self.H
        cen = Vector((J["head"].x, J["head"].y + 0.0, 0))
        rows = []
        seg = 36
        for zk, hk in ((0.58, 0.0), (0.66, 0.0)):
            ring = []
            for i in range(seg):
                a = 2 * math.pi * i / seg
                d = Vector((math.sin(a), -math.cos(a), 0.0))
                # delante más alta (frente), detrás más baja (nuca)
                z = hz + (top - hz) * (zk + 0.1 * math.cos(a) - 0.08)
                o = Vector((cen.x, cen.y, z)) + d * 0.5
                best = None
                for b in bvhs:
                    hit = b.ray_cast(o, -d, 0.5)
                    if hit[0] is not None:
                        r = (hit[0] - Vector((cen.x, cen.y, z))).length
                        best = r if best is None else max(best, r)
                if best is None:
                    best = 0.09
                ring.append(Vector((cen.x, cen.y, z)) + d * (best + 0.005 * k))
            rows.append(ring)
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in r] for r in rows]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((vs[0][i], vs[0][j], vs[1][j], vs[1][i]))
        me = bpy.data.meshes.new("headband")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("headband", me)
        L.link(ob)
        ob.vertex_groups.new(name="Head").add(list(range(len(me.vertices))), 1.0, 'REPLACE')
        me.materials.append(self.m_trim)
        self.add(ob)

    def _numbers(self, jersey, front=True):
        """Dorsal: texto proyectado sobre la camiseta con rayos (delante y detrás)."""
        J, k, P = self.J, self.k, self.P
        bvh = BVHTree.FromObject(jersey, bpy.context.evaluated_depsgraph_get())
        W = self._vweights(jersey)
        spots = ([(True, J["chest"].z + 0.03 * k, 0.1 * k)] if front else []) + [(False, J["chest"].z + 0.04 * k, 0.15 * k)]
        for is_front, z, size in spots:
            cu = bpy.data.curves.new("num", 'FONT')
            cu.body = P["jersey_number"]
            cu.size = size
            cu.extrude = 0.0
            cu.align_x = 'CENTER'
            cu.align_y = 'CENTER'
            tob = bpy.data.objects.new("num", cu)
            L.link(tob)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            me = bpy.data.meshes.new_from_object(tob.evaluated_get(dg))
            bpy.data.objects.remove(tob)
            bpy.data.curves.remove(cu)
            sgn = -1 if is_front else 1
            # (v0.12) si algún punto del número cae fuera de la tela (escote), se baja un poco el dorsal
            orig = [v.co.copy() for v in me.vertices]
            for dz in (0.0, -0.025 * k, -0.05 * k):
                x0 = orig
                if all(bvh.ray_cast(Vector((c.x if is_front else -c.x, sgn * 0.6, z + dz + c.y)), Vector((0, -sgn, 0)), 1.0)[0] is not None
                       for c in x0):
                    z = z + dz
                    break
            ok = True
            for v in me.vertices:
                x = v.co.x if is_front else -v.co.x
                zz = z + v.co.y
                o = Vector((x, sgn * 0.6, zz))
                hit = bvh.ray_cast(o, Vector((0, -sgn, 0)), 1.0)
                if hit[0] is None:
                    ok = False
                    v.co = Vector((x, 0, zz))
                    continue
                v.co = hit[0] + Vector((0, sgn * 0.003, 0))
            if not ok:
                print(f"[{self.id}] aviso: dorsal fuera de la camiseta")
            nob = bpy.data.objects.new("number", me)
            L.link(nob)
            me.materials.append(self.m_trim)
            # pesos del punto más cercano de la camiseta
            kd = KDTree(len(jersey.data.vertices))
            for v in jersey.data.vertices:
                kd.insert(v.co, v.index)
            kd.balance()
            for g in jersey.vertex_groups:
                nob.vertex_groups.new(name=g.name)
            gmap = {g.name: g for g in nob.vertex_groups}
            for v in me.vertices:
                _, idx, _ = kd.find(v.co)
                for bn, x in W[idx].items():
                    gmap[bn].add([v.index], x, 'REPLACE')
            for p in me.polygons:
                p.use_smooth = False
            self.add(nob)

    # ------------------------------------------------------------------ pelo rapado
    def make_buzz(self):
        J, k = self.J, self.k
        hz, top = J["head"].z, self.H
        hy = J["head"].y

        def pred(c, w, n):
            a = math.atan2(c.x, -(c.y - hy))          # 0 delante, ±pi detrás
            front = (1 + math.cos(a)) / 2
            line = hz + (top - hz) * (0.12 + (0.52 if self.C["hair"] == "buzz" else 0.4) * front ** 1.6)
            return c.z > line
        off = 0.006 if self.C["hair"] == "buzz" else 0.004
        cap = (self.C.get("spikes") or {}).get("cap", 0.0)

        def thick(co, n, w):
            # (v0.13) con mechones: volumen arriba (cap) que baja a rapado en los lados (degradado)
            if cap <= 0:
                return off * k
            rel = (co.z - hz) / (top - hz)
            return (off + cap * min(1.0, max(0.0, (rel - 0.45) / 0.35)) ** 1.5) * k
        ob = self.skin_region("buzz", pred, thick, self.m_trim, src=self.face_src)
        self.groups["body"].remove(ob)
        ob.data.materials.clear()
        self.buzz = ob
        if self.C["hair"] == "buzz":
            # (v0.13) la cara de VRoid no tiene nuca (la pone la capa del cráneo del cuerpo, que luego se
            # recorta): sin esto, desde atrás se veían los ojos a través de la cabeza
            nape = self.skin_region("buzz2", lambda c, w, n: self._sumw(w, ("Head",)) > 0.5 and c.y > hy - 0.01 * k
                                    and c.z > hz + 0.015 * k,
                                    lambda co, n, w: (off + 0.002) * k, self.m_trim)
            self.groups["body"].remove(nape)
            nape.data.materials.clear()
            self.buzz2 = nape
        return ob

    # ------------------------------------------------------------------ (v0.13) pelo de mechones propio
    def make_spikes(self):
        """Pelo anime generado (no sale de ninguna muestra): mechones en punta sobre la coronilla, peinados
        hacia arriba y atrás, encima del rapado (que hace de degradado en los lados). C["spikes"]:
        n (máximo), gap (separación), r (grosor de la raíz), len (largo), up/back (hacia dónde), line (dónde
        empieza el pelo: 0 nuca … 1 coronilla), seed. Todo pesa en la cabeza."""
        S = self.C.get("spikes")
        if not S:
            return None
        import random
        J, k = self.J, self.k
        hz, top, hy = J["head"].z, self.H, J["head"].y
        rng = random.Random(S.get("seed", 7))
        cand = []
        for bz in [o for o in (self.buzz, getattr(self, "buzz2", None)) if o is not None]:
            mw = bz.matrix_world
            m3 = mw.to_3x3()
            for v in bz.data.vertices:
                co = mw @ v.co
                n = (m3 @ v.normal).normalized()
                rel = (co.z - hz) / (top - hz)
                a = math.atan2(co.x, -(co.y - hy))
                front = (1 + math.cos(a)) / 2
                if S.get("width") and abs(co.x) > S["width"] * k:
                    continue          # (v0.17) cresta: solo una franja central
                if rel > S.get("line", 0.42) + 0.2 * front ** 2 and n.z > -0.2:
                    cand.append((co, n, rel, front))
        print("candidatos de mechón:", len(cand))
        rng.shuffle(cand)
        cand.sort(key=lambda c: -c[2])          # primero la coronilla
        gap = S.get("gap", 0.024) * k
        pts = []
        for c in cand:
            if all((c[0] - q[0]).length > gap for q in pts):
                pts.append(c)
            if len(pts) >= S.get("n", 60):
                break
        verts, faces, fac = [], [], []
        sides = 6
        up = Vector((0, 0, 1))
        back = Vector((0, 1, 0))
        for co, n, rel, front in pts:
            ln = S.get("len", 0.07) * k * rng.uniform(0.8, 1.2) * (0.75 + 0.35 * rel)
            r0 = S.get("r", 0.017) * k * rng.uniform(0.85, 1.15)
            d = (n + up * S.get("up", 0.7) + back * S.get("back", 0.35) * (0.4 + front)).normalized()
            side = n.cross(d)
            if side.length < 1e-4:
                side = Vector((1, 0, 0))
            side.normalize()
            flat = d.cross(side).normalized()
            bend = (back * 0.6 - up * 0.2) * ln * 0.25
            base = co - n * 0.006 * k
            rings = [(0.0, 1.0), (0.35, 0.78), (0.7, 0.45)]
            i0 = len(verts)
            for t, rk in rings:
                c = base + d * ln * t + bend * t * t
                for j in range(sides):
                    a = 2 * math.pi * j / sides
                    verts.append(c + (side * math.cos(a) + flat * 0.55 * math.sin(a)) * r0 * rk)
                    fac.append(0.62 + 0.38 * t)
            tip = base + d * ln + bend
            verts.append(tip)
            fac.append(1.12)
            for ri in range(len(rings) - 1):
                for j in range(sides):
                    a0 = i0 + ri * sides + j
                    a1 = i0 + ri * sides + (j + 1) % sides
                    faces.append((a0, a1, a1 + sides, a0 + sides))
            last = i0 + (len(rings) - 1) * sides
            for j in range(sides):
                faces.append((last + j, last + (j + 1) % sides, len(verts) - 1))
        me = bpy.data.meshes.new("spikes")
        me.from_pydata([tuple(v) for v in verts], [], faces)
        me.update()
        for p in me.polygons:
            p.use_smooth = True
        me.uv_layers.new(name="UVMap")
        ob = bpy.data.objects.new("spikes", me)
        g = ob.vertex_groups.new(name="Head")
        g.add(list(range(len(verts))), 1.0, 'REPLACE')
        self.spikes = ob
        self._spike_f = fac
        print("mechones:", len(pts), "triángulos:", sum(len(f) - 2 for f in faces))
        return ob

    def shrink_eye_white(self):
        """(v0.13) En pieles oscuras el blanco del ojo asoma por fuera del contorno y se ve un anillo blanco:
        se encoge cada ojo hacia su centro (C["eye_white"], p. ej. 0.9)."""
        kf = self.C.get("eye_white")
        if not kf:
            return
        me = self.face_src.data
        mats = [m.name if m else "" for m in me.materials]
        ids = {0: set(), 1: set()}
        for p in me.polygons:
            if "EyeWhite" in mats[p.material_index]:
                for i in p.vertices:
                    ids[0 if me.vertices[i].co.x > 0 else 1].add(i)
        for side in ids.values():
            if not side:
                continue
            c = sum((me.vertices[i].co for i in side), Vector()) / len(side)
            for i in side:
                v = me.vertices[i]
                d = v.co - c
                v.co = c + Vector((d.x * kf, d.y, d.z * kf))

    def cut_bangs(self):
        """(v0.13) Recorta el flequillo que tapa los ojos (C["bangs_cut"] = margen sobre los ojos, en m):
        borra las caras del pelo delante de la cara, por debajo de los ojos más el margen."""
        mg = self.C.get("bangs_cut")
        if mg is None or self.hair_src is None:
            return
        me = self.face_src.data
        mats = [m.name if m else "" for m in me.materials]
        mw = self.face_src.matrix_world
        ez = []
        for p in me.polygons:
            if "EyeWhite" in mats[p.material_index]:
                ez += [(mw @ me.vertices[i].co) for i in p.vertices]
        if not ez:
            return
        etop = max(v.z for v in ez) + mg * self.k
        ey = min(v.y for v in ez)
        ex = max(abs(v.x) for v in ez) + 0.012 * self.k
        hw = self.hair_src.matrix_world
        n0 = len(self.hair_src.data.polygons)
        delete_faces(self.hair_src, lambda mn, f: (lambda c: c.z < etop and c.y < ey + 0.02 * self.k
                                                   and abs(c.x) < ex)(hw @ f.calc_center_median()))
        print("flequillo: caras quitadas", n0 - len(self.hair_src.data.polygons))

    def _snap_skin(self):
        me = self.skin.data
        self._sk_w = self._vweights(self.skin)
        self._sk_kd = KDTree(len(me.vertices))
        for v in me.vertices:
            self._sk_kd.insert(v.co, v.index)
        self._sk_kd.balance()
        self._sk_bvh = BVHTree.FromObject(self.skin, bpy.context.evaluated_depsgraph_get())

    def _transfer(self, ob, k=6):
        """Pesos de las piezas modeladas aparte (zapatillas): media de los vértices de piel más cercanos."""
        groups = {}
        # (Reborn) una pieza de un lado (zapatilla, muñequera) solo sigue a los huesos de ese lado. Antes, la
        # parte de dentro de una zapatilla cogía también la piel del otro pie (los pies están juntos en
        # reposo) y, al separar las piernas (defensa, regates), la zapatilla se estiraba de un pie al otro.
        n = max(len(ob.data.vertices), 1)
        side = ob.get("cr_side")
        if side is None:
            cx = sum((ob.matrix_world @ v.co).x for v in ob.data.vertices) / n
            sx = cx if self.J["ankleL"].x > 0 else -cx          # sx > 0: lado izquierdo del personaje
            side = "L" if sx > 0.03 else ("R" if sx < -0.03 else None)
        drop = {"L": "Right", "R": "Left"}.get(side)
        for v in ob.data.vertices:
            wco = ob.matrix_world @ v.co
            acc = {}
            tot = 0.0
            for co, idx, d in self._sk_kd.find_n(wco, k * 3 if drop else k):
                w = 1.0 / (d + 0.003) ** 2
                tot += w
                for bn, x in self._sk_w[idx].items():
                    if drop and bn.startswith(drop):
                        continue
                    acc[bn] = acc.get(bn, 0.0) + x * w
            if not acc and drop:
                acc = {("Left" if side == "L" else "Right") + "Foot": 1.0}   # solo había piel del otro pie cerca
            ws = sorted(acc.items(), key=lambda x: -x[1])[:4]
            sm = sum(x for _, x in ws) or 1.0
            for bn, x in ws:
                if x / sm < 0.01:
                    continue
                g = groups.get(bn) or ob.vertex_groups.new(name=bn)
                groups[bn] = g
                g.add([v.index], x / sm, 'REPLACE')

    # ------------------------------------------------------------------ piel tapada
    def trim_skin(self):
        """Quita la piel que tapan todas las variantes de ropa (tronco bajo la camiseta, muslos bajo el
        pantalón, pie dentro de la zapatilla): menos triángulos y nada que asome al doblarse."""
        J, k = self.J, self.k
        W = self._vweights(self.skin)
        nz = J["neck"].z

        def covered(co, w):
            if self._sumw(w, ("Head",)) > 0.5:
                return True       # la capa del cráneo que trae el cuerpo de VRoid (la cabeza es la malla de la cara)
            if self._headw(w) > 0.05 or self._armw(w) > 0.02:
                return False
            if J["hips"].z - 0.07 * k < co.z < J["uchest"].z - 0.01 * k and self._legw(w) < 0.3:
                return not (abs(co.x) < 0.1 * k and co.z > nz - 0.11 * k)
            if self._legw(w) + self._sumw(w, ("Hips",)) > 0.6 and J["kneeL"].z + 0.09 * k < co.z < J["hips"].z + 0.04 * k:
                return True
            if self._legw(w) > 0.6 and co.z < J["ankleL"].z - 0.01 * k:
                return True
            return False
        cov = [covered(v.co, W[v.index]) for v in self.skin.data.vertices]
        delete_faces(self.skin, lambda mn, f: all(cov[v.index] for v in f.verts))

    # ------------------------------------------------------------------ atlas y color por vértice
    LAYOUT = {"Face_00_SKIN": (0, 512, 512, 512), "EyeIris": (0, 256, 512, 256), "EyeWhite": (0, 0, 512, 256),
              "EyeHighlight": (512, 768, 512, 256), "FaceBrow": (512, 640, 512, 128), "FaceEyelash": (512, 512, 512, 128),
              "FaceEyeline": (512, 384, 512, 128), "FaceMouth": (512, 128, 256, 256)}

    @staticmethod
    def _img(mat):
        for n in mat.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image:
                im = n.image
                w, h = im.size
                return np.array(im.pixels[:], np.float32).reshape(h, w, 4)
        return None

    @staticmethod
    def _lin(x):
        return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)

    @staticmethod
    def _shrink(px, rw, rh):
        h, w = px.shape[:2]
        fy, fx = max(1, h // rh), max(1, w // rw)
        px = px[:rh * fy, :rw * fx]
        a = px[..., 3:4]
        pm = np.concatenate([px[..., :3] * a, a], -1)
        m = pm.reshape(rh, fy, rw, fx, 4).mean((1, 3))
        out = m.copy()
        aa = np.maximum(m[..., 3:4], 1e-4)
        out[..., :3] = np.where(m[..., 3:4] > 1e-4, m[..., :3] / aa, 0)
        return out

    def colors(self):
        C = self.C
        skin = np.array(L.srgb(C["skin"]))
        hair = np.array(L.srgb(C["hair_col"]))
        iris = np.array(L.srgb(C["iris"]))
        brow = np.array(L.srgb(C["brow"]))
        lash = np.array(L.srgb(C.get("lash", "#1c1416")))
        A = np.ones((ATLAS, ATLAS, 4), np.float32)
        face = self.face_src
        rect = {}
        tint_face = np.ones(3)
        for mi, m in enumerate(face.data.materials):
            key = next((k for k in self.LAYOUT if k in m.name), None)
            px = self._img(m) if key else None
            if px is None:
                continue
            x0, y0, rw, rh = self.LAYOUT[key]
            sub = self._shrink(px, rw, rh)
            if key in ("EyeIris", "FaceBrow"):
                lum = (0.3 * sub[..., 0] + 0.59 * sub[..., 1] + 0.11 * sub[..., 2])
                lum = lum / max(np.percentile(lum[sub[..., 3] > 0.5], 97) if (sub[..., 3] > 0.5).any() else 1.0, 1e-3)
                sub[..., :3] = np.clip(lum, 0, 1)[..., None]
            if key == "Face_00_SKIN":
                ok = px[..., 3] > 0.5
                s0 = self._lin(np.median(px[ok][:, :3], axis=0))
                tint_face = np.clip(skin / np.maximum(s0, 1e-3), 0, 1)
            A[y0:y0 + rh, x0:x0 + rw] = sub
            rect[mi] = (x0, y0, rw, rh, key)
        A[0:128, 768:1024] = 1.0
        img = bpy.data.images.new(f"{self.id}_atlas", ATLAS, ATLAS, alpha=True)
        img.pixels = A.ravel()
        img.filepath_raw = os.path.join(BC.OUT_GLB, f"{self.id}_atlas.png")
        img.file_format = 'PNG'
        img.save()
        # textura del pelo (para sacar sus luces y sombras al color por vértice)
        hpx = None
        if self.hair_src is not None:
            for m in self.hair_src.data.materials:
                hpx = self._img(m)
                if hpx is not None:
                    break
        self._hair_px = hpx

        for ob in self._colored_objects():
            me = ob.data
            if not me.uv_layers:
                me.uv_layers.new(name="UVMap")
            me.uv_layers[0].name = "UVMap"
            while len(me.uv_layers) > 1:
                me.uv_layers.remove(me.uv_layers[1])
            uv = me.uv_layers[0].data
            nl = len(me.loops)
            cols = np.ones((nl, 4), np.float32)
            uvs = np.zeros((nl, 2), np.float32)
            uv.foreach_get("uv", uvs.ravel())
            new_uv = np.tile(np.array(WHITE_UV, np.float32), (nl, 1))
            ov = json.loads(ob.get("vcol_override", "{}"))
            mats = me.materials
            hair_l = []
            for p in me.polygons:
                m = mats[p.material_index] if p.material_index < len(mats) else None
                for li in p.loop_indices:
                    vi = me.loops[li].vertex_index
                    if ob is face:
                        r = rect.get(p.material_index)
                        if r:
                            x0, y0, rw, rh, key = r
                            u, v = np.clip(uvs[li], 0, 1)
                            new_uv[li] = ((x0 + u * rw) / ATLAS, (y0 + v * rh) / ATLAS)
                            # (v0.13) contorno y pestañas casi negros: su textura es clara y sin teñir se veía un
                            # anillo blanco alrededor del ojo en las pieles oscuras
                            c = {"Face_00_SKIN": tint_face, "EyeIris": iris, "FaceBrow": brow,
                                 "FaceEyeline": lash, "FaceEyelash": lash}.get(key, np.ones(3))
                            cols[li, :3] = c
                        else:
                            cols[li, :3] = skin
                    elif ob is self.skin and not (m is not None and "HAIR" in m.name):
                        cols[li, :3] = skin
                    elif ob is getattr(self, "spikes", None):
                        cols[li, :3] = np.clip(hair * self._spike_f[vi], 0, 1)
                    elif ob is self.hair_src or ob is getattr(self, "buzz", None) or ob is getattr(self, "buzz2", None) or (m is not None and "HAIR" in m.name):
                        hair_l.append(li)
                        cols[li, :3] = hair
                    else:
                        o = ov.get(str(vi))
                        if o:
                            cols[li, :3] = L.srgb(o[0])
                            cols[li, 3] = o[1]
                        elif m is not None and "rgb" in m:
                            cols[li, :3] = L.srgb(m["rgb"])
                            cols[li, 3] = m.get("team", TEAM_NONE)
            if hair_l and ob is self.hair_src:
                # luces y sombras del pelo: luminancia de su textura (la de cada material) en cada esquina
                loop_mat = np.zeros(nl, np.int32)
                for p in me.polygons:
                    loop_mat[p.loop_start:p.loop_start + p.loop_total] = p.material_index
                ii_all = np.array(hair_l)
                lum = np.ones(len(ii_all), np.float32)
                for mi, m in enumerate(mats):
                    hp = self._img(m) if m is not None else None
                    sel = loop_mat[ii_all] == mi
                    if hp is None or not sel.any():
                        continue
                    ii = ii_all[sel]
                    h, w = hp.shape[:2]
                    uu = np.mod(uvs[ii, 0], 1.0)
                    vv = np.mod(uvs[ii, 1], 1.0)
                    pix = hp[np.clip((vv * (h - 1)).astype(int), 0, h - 1), np.clip((uu * (w - 1)).astype(int), 0, w - 1)]
                    lum[sel] = self._lin(0.3 * pix[:, 0] + 0.59 * pix[:, 1] + 0.11 * pix[:, 2])
                f = np.clip(lum / max(np.percentile(lum, 85), 1e-3), 0.35, 1.0)
                cols[ii_all, :3] = hair[None, :] * f[:, None]
            elif hair_l and ob is not self.hair_src:
                pass
            uv.foreach_set("uv", new_uv.ravel())
            for a in list(me.color_attributes):
                me.color_attributes.remove(a)
            at = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
            at.data.foreach_set("color", cols.ravel())
            me.color_attributes.active_color = at
            if "vcol_override" in ob:
                del ob["vcol_override"]

    def _colored_objects(self):
        out = []
        for objs in self.groups.values():
            out += objs
        return out

    # ------------------------------------------------------------------ montaje
    def build(self):
        L.reset_scene()
        L.clear_mat_cache()
        self.__init__(self.id)
        self.load_base()
        self.shape_body()
        self.compute_joints()
        self.k = self.H / 1.85
        self.cut_bangs()
        self.shrink_eye_white()
        for o in self.vobjs:
            self.remap_weights(o, is_hair=(o is self.hair_src))
        self.skin = self.body_src
        self.groups["body"] = [self.body_src, self.face_src] + ([self.hair_src] if self.hair_src else [])
        # cuero cabelludo del color del pelo (rapado en «buzz»; debajo del pelo en el resto, para que no asome
        # la piel entre mechones ni en la coronilla)
        self.make_buzz()
        self.groups["body"].append(self.buzz)
        if getattr(self, "buzz2", None) is not None:
            self.groups["body"].append(self.buzz2)
        if self.make_spikes() is not None:
            self.groups["body"].append(self.spikes)
        self._snap_skin()
        self.clothes()
        for objs in self.groups.values():
            for o in objs:
                if not o.users_collection:
                    L.link(o)
                if len(o.vertex_groups) == 0:
                    self._transfer(o)
        self.trim_skin()
        self.colors()
        cm = bpy.data.materials.new("cr_character")
        cm.use_nodes = True
        nt = cm.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        at = nt.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "Col"
        nt.links.new(at.outputs["Color"], bsdf.inputs["Base Color"])
        meshes = {}
        for gname, objs in self.groups.items():
            if not objs:
                continue
            for o in bpy.context.view_layer.objects:
                o.select_set(False)
            for o in objs:
                o.select_set(True)
                o.modifiers.clear()
            bpy.context.view_layer.objects.active = objs[0]
            if len(objs) > 1:
                bpy.ops.object.join()
            ob = objs[0]
            ob.name = f"{self.id}_{gname}"
            ob.data.name = ob.name
            me = ob.data
            me.materials.clear()
            me.materials.append(cm)
            for p in me.polygons:
                p.material_index = 0
            meshes[gname] = ob
        arm = L.build_armature(f"{self.id}_rig", self.bones())
        for ob in meshes.values():
            L.attach(ob, arm)
        self.body_ob, self.arm_ob = meshes["body"], arm
        self.meshes = meshes
        style = None
        try:
            with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "data", "characters.json")) as fh:
                style = json.load(fh).get(self.id, {}).get("style")
        except (OSError, ValueError):
            pass
        events = anims.build_all(self, arm, style)
        self.bake_helpers(arm, events)
        return meshes["body"], arm, events


def export(cid):
    b = VroidBuilder(cid)
    body, arm, events = b.build()
    os.makedirs(BC.OUT_BLEND, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BC.OUT_BLEND, f"{cid}.blend"))
    for o in bpy.context.scene.objects:
        o.select_set(o == arm or o in b.meshes.values())
    bpy.context.view_layer.objects.active = arm
    arm.animation_data.action = None
    L.Poser(arm).clear()
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(BC.OUT_GLB, f"{cid}.glb"), export_format='GLB', use_selection=True,
        export_animation_mode='ACTIONS', export_anim_single_armature=True, export_force_sampling=True,
        export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_yup=True, export_texcoords=True,
        export_skins=True, export_def_bones=False, export_optimize_animation_size=False, export_image_format='NONE',
    )
    base_tris = L.tri_count(body) + sum(L.tri_count(b.meshes[f"{sl}_base"]) for sl in SLOTS if f"{sl}_base" in b.meshes)
    info = dict(tris=base_tris, verts=len(body.data.vertices), bones=len(arm.data.bones), height=b.H,
                parts={k: L.tri_count(o) for k, o in b.meshes.items()}, style="anime")
    ev_path = os.path.join(BC.OUT_GLB, "anim_events.json")
    allev = json.load(open(ev_path)) if os.path.exists(ev_path) else {}
    allev[cid] = dict(info=info, anims=events)
    json.dump(allev, open(ev_path, "w"), indent=1, sort_keys=True)
    print(f"[{cid}] tris={info['tris']} verts={info['verts']} bones={info['bones']} anims={len(events)}")
    return b


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if not a.startswith("-")] or list(CAST)
    for cid in ids:
        export(cid)
