"""COURT RIOT · animaciones procedurales del esqueleto compartido.

Cada animación se describe con parámetros de alto nivel (altura de cadera, inclinación, posición de
cada pie, ángulos de los brazos...). Las piernas usan IK analítica de dos huesos para que los pies
apoyen en el suelo con cualquier proporción de personaje. Los saltos NO suben la cadera: el juego
mueve la raíz del personaje entre los eventos 'takeoff' y 'land' (así la altura depende del jugador).

Los tiempos de los eventos (soltar el balón, despegue, aterrizaje, ventana de robo...) se exportan a
anim_events.json y el juego los usa para sincronizar la lógica con la animación.
"""
import math
import copy
from mathutils import Vector, Quaternion, Euler, Matrix

import crlib as L

FPS = 30

DEF = dict(
    drop=0.0, hfwd=0.0, hpitch=0.0, hroll=0.0, hyaw=0.0,
    lean=0.0, twist=0.0, bend=0.0, head_x=0.0, head_z=0.0,
)
for _s in "LR":
    DEF.update({
        f"fy{_s}": 0.0, f"fz{_s}": 0.0, f"fx{_s}": 0.0, f"toe{_s}": 0.0,
        f"af{_s}": 0.0, f"ao{_s}": 0.0, f"at{_s}": 0.0, f"el{_s}": 0.0, f"ft{_s}": 0.0,
        f"wf{_s}": 0.0, f"wd{_s}": 0.0, f"fing{_s}": 0.0, f"shrug{_s}": 0.0,
        f"spr{_s}": 4.0,      # (v0.12) separación de los dedos (grados): abrir la mano al botar o recibir
    })

MIRROR_NEG = {"hroll", "hyaw", "twist", "bend", "head_z"}


def P(**kw):
    """Pose = valores por defecto + cambios. Las claves 'X_' se aplican a ambos lados (fy_ -> fyL, fyR)."""
    p = dict(DEF)
    for k, v in kw.items():
        if k.endswith("_"):
            p[k[:-1] + "L"] = v
            p[k[:-1] + "R"] = v
        else:
            p[k] = v
    return p


def mirror(p):
    q = dict(p)
    for k, v in p.items():
        if k in MIRROR_NEG:
            q[k] = -v
        elif k[-1] in "LR" and k[:-1] + ("R" if k[-1] == "L" else "L") in p:
            q[k[:-1] + ("R" if k[-1] == "L" else "L")] = v
    return q


def mix(a, b, u):
    return {k: a[k] + (b[k] - a[k]) * u for k in a}


def over(p, **kw):
    q = dict(p)
    for k, v in kw.items():
        if k.endswith("_"):
            q[k[:-1] + "L"] = v
            q[k[:-1] + "R"] = v
        else:
            q[k] = v
    return q


# ----------------------------------------------------------------- poses base
# Brazos: ao = ángulo en el plano frontal respecto a la pose A (-34 = pegado al cuerpo, +52 = en cruz),
# af = elevación hacia delante (90 = horizontal), el = codo, at = rotación del húmero (+ = interna).
STANCE = P(drop=0.045, hfwd=0.01, lean=9, head_x=-5,
           fxL=0.035, fxR=0.035, fyL=0.03, fyR=-0.03,
           af_=12, ao_=-30, el_=32, at_=12, fing_=12, wf_=5)
IDLE = P(drop=0.02, lean=3, head_x=-2, fxL=0.03, fxR=0.03, fyL=0.02, fyR=-0.04,
         af_=3, ao_=-34, el_=14, at_=6, fing_=18)
# (Reborn) defensa de verdad: base ancha, cadera baja, espalda recta inclinada y cabeza arriba; una mano alta
# delante (molesta el tiro o el pase) y la otra baja y abierta hacia la línea de pase, codos doblados.
# Antes: base estrecha, rodillas casi rectas y los dos brazos en cruz (pose en T).
DEFENSE = P(drop=0.23, hfwd=0.03, lean=24, head_x=-22, fxL=0.23, fxR=0.23, fyL=0.04, fyR=-0.02, toe_=4,
            afR=92, aoR=-12, elR=58, atR=-6, wfR=-20, fingR=6, sprR=14,
            afL=32, aoL=8, elL=40, atL=-24, wfL=-12, fingL=6, sprL=16, shrug_=2)
HOLDB = over(STANCE, drop=0.06, lean=12, head_x=-10, at_=28, fing_=22, wf_=-8)
# (entrega 2) postura de bote de calle: más baja y ancha, tronco inclinado, cabeza arriba y el brazo libre
# en guardia delante del cuerpo (antes iba casi de pie y con el brazo libre colgando)
# (Reborn) más bajo y con la base algo más ancha: antes, de pie casi recto con el balón
DRIB_BODY = over(STANCE, drop=0.2, lean=26, head_x=-22, fxL=0.13, fxR=0.13, fyL=0.12, fyR=-0.1,
                 afL=34, aoL=-10, elL=90, atL=68, wfL=-6, fingL=20, shrugL=3)


# la mano libre deja la barra cuando va a recoger el balón: palma hacia el balón (como en la v0.5)
CATCH_L = dict(atL=30, wfL=0, fingL=8)


def two(ball, br=0.13):
    """Objetivos de las dos palmas a los lados de un balón."""
    x, y, z = ball
    return dict(hL=(x + br, y, z), hR=(x - br, y, z))


def dribble_arm(p, phase, side, top, bot):
    """Brazo que bota: arriba en phase=0 (recibe), empuja hacia abajo y vuelve a subir para recibir.
    top/bot son poses resueltas con IK (mano arriba / mano abajo)."""
    up = 0.5 + 0.5 * math.cos(2 * math.pi * phase)
    q = dict(p)
    for k in ("af", "ao", "el", "at"):
        q[k + side] = bot[k + side] + (top[k + side] - bot[k + side]) * up
    q[f"wf{side}"] = -20 * up + 35 * (1 - up)
    q[f"fing{side}"] = 6
    return q


# (v0.12) Bote de verdad. Ciclo (fase 0..1): 0 = la mano recibe el balón arriba con la palma hacia el suelo;
# hasta DRIB_RELEASE lo acompaña hacia abajo empujando (muñeca que se dobla); lo suelta, la mano vuelve arriba
# y espera abierta; el balón toca el suelo en 0,5 y vuelve a la mano en 1,0. El juego pega el balón a la palma
# durante el empuje y lo mueve en el aire el resto (PlayerVisual._dribble_ball).
DRIB_RELEASE = 0.2


def dribble_keys(S, body, side, top, low, wait):
    """Poses resueltas (mano y orientación de la palma) del brazo que bota: recibir arriba, soltar abajo y
    esperar. top/low/wait = posiciones de la palma (x, y, z) para 1,85 m."""
    h, n = f"h{side}", f"n{side}"
    sx = 1 if side == "L" else -1
    k_top = S(over(body, **{f"fing{side}": 16, f"spr{side}": 16}), **{h: top, n: (0.15 * sx, -0.3, -1.0)})
    # al soltar, el cuerpo acompaña el empuje (más bajo e inclinado: ver drib_body_push)
    k_low = S(over(drib_body_push(k_top, 1.0), **{f"fing{side}": 12, f"spr{side}": 14}), **{h: low, n: (0.15 * sx, 0.25, -1.0)})
    k_wait = S(over(k_top, **{f"fing{side}": 18, f"spr{side}": 18}), **{h: wait, n: (0.15 * sx, -0.2, -1.0)})
    return k_top, k_low, k_wait


def drib_push_amount(phase):
    """0..1: cuánto acompaña el cuerpo el empuje (máximo al soltar el balón)."""
    if phase < DRIB_RELEASE:
        return L.smooth(phase / DRIB_RELEASE)
    if phase < 0.5:
        return 1.0 - L.smooth((phase - DRIB_RELEASE) / (0.5 - DRIB_RELEASE))
    return 0.0


def drib_body_push(p, k):
    return over(p, drop=p["drop"] + 0.045 * k, lean=p["lean"] + 7 * k, head_x=p["head_x"] - 4 * k)


def dribble_arm2(p, phase, side, keys):
    """Brazo que bota con el ciclo de arriba (keys = dribble_keys(...))."""
    k_top, k_low, k_wait = keys
    names = [f"{a}{side}" for a in ("af", "ao", "el", "at", "ft", "wf", "fing", "spr")]
    if phase < DRIB_RELEASE:                       # empuje: arriba -> abajo
        a, b, u = k_top, k_low, phase / DRIB_RELEASE
    elif phase < 0.45:                             # la mano vuelve arriba rápido
        a, b, u = k_low, k_wait, (phase - DRIB_RELEASE) / (0.45 - DRIB_RELEASE)
    elif phase < 0.85:                             # espera abierta
        a, b, u = k_wait, k_wait, 0.0
    else:                                          # recibe: amortigua hasta la posición de arriba
        a, b, u = k_wait, k_top, (phase - 0.85) / 0.15
    u = L.smooth(u)
    q = dict(p)
    for k in names:
        q[k] = a[k] + (b[k] - a[k]) * u
    return q


# ----------------------------------------------------------------- generadores
# (Reborn) canales que llegan un poco después que el resto (tronco y cabeza): solape y seguimiento
LAG = {"lean": 1.2, "twist": 1.6, "bend": 1.6, "head_x": 2.2, "head_z": 2.2}


def _mono_slopes(xs, ys):
    """Pendientes de una cúbica monótona (Fritsch-Carlson): la velocidad es continua entre claves y la curva
    nunca se pasa de los valores de las claves (un pie no atraviesa el suelo, una mano no atraviesa el balón)."""
    n = len(xs)
    d = [(ys[i + 1] - ys[i]) / max(xs[i + 1] - xs[i], 1e-6) for i in range(n - 1)]
    m = [0.0] * n
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0:
            w1 = 2 * (xs[i + 1] - xs[i]) + (xs[i] - xs[i - 1])
            w2 = (xs[i + 1] - xs[i]) + 2 * (xs[i] - xs[i - 1])
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    return m


def keys_anim(keys, length, loop=False, lag=True):
    """keys: [(frame, pose)]. (Reborn) Antes cada tramo era un smoothstep independiente: todas las partes
    paraban a la vez en cada clave (movimiento de muñeco). Ahora cada canal usa una cúbica monótona con
    velocidad continua (sigue moviéndose a través de la clave si va en la misma dirección) y el tronco y la
    cabeza llegan un poco después (LAG, en fotogramas). Las claves siguen siendo exactas en su fotograma."""
    xs = [float(k[0]) for k in keys]
    names = list(keys[0][1].keys())
    slopes = {}
    for nm in names:
        ys = [k[1][nm] for k in keys]
        if all(abs(y - ys[0]) < 1e-9 for y in ys):
            continue
        slopes[nm] = (ys, _mono_slopes(xs, ys))

    def ev(nm, fr):
        ys, m = slopes[nm]
        if fr <= xs[0]:
            return ys[0]
        if fr >= xs[-1]:
            return ys[-1]
        i = 0
        while fr > xs[i + 1]:
            i += 1
        h = xs[i + 1] - xs[i]
        t = (fr - xs[i]) / max(h, 1e-6)
        t2, t3 = t * t, t * t * t
        return ((2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * h * m[i]
                + (-2 * t3 + 3 * t2) * ys[i + 1] + (t3 - t2) * h * m[i + 1])

    def f(fr):
        q = dict(keys[0][1])
        for nm in slopes:
            q[nm] = ev(nm, fr - (LAG.get(nm, 0.0) if lag else 0.0))
        return q
    return f


def gait(base, phase, stride, lift, stance_frac, bob, arm_swing, arm_el, lean_add=0.0, dribble=None):
    p = dict(base)
    for s, off in (("L", 0.0), ("R", 0.5)):
        ph = (phase + off) % 1.0
        if ph < stance_frac:
            u = ph / stance_frac
            p[f"fy{s}"] = stride * (0.5 - u)
            p[f"fz{s}"] = 0.0
            p[f"toe{s}"] = 18 * max(0.0, (u - 0.7) / 0.3)
        else:
            u = (ph - stance_frac) / (1 - stance_frac)
            p[f"fy{s}"] = stride * (-0.5 + L.smooth(u))
            p[f"fz{s}"] = lift * math.sin(math.pi * u) ** 0.8
            p[f"toe{s}"] = 25 * (1 - u)
        # brazo contrario a la pierna
        sw = math.sin(2 * math.pi * (ph - stance_frac * 0.5))
        o = "R" if s == "L" else "L"
        p[f"af{o}"] = base[f"af{o}"] + arm_swing * sw
        p[f"el{o}"] = arm_el + 15 * max(0, sw)
    p["drop"] = base["drop"] + bob * (0.5 + 0.5 * math.cos(4 * math.pi * (phase - stance_frac * 0.5)))
    p["lean"] = base["lean"] + lean_add
    p["hyaw"] = 6 * math.sin(2 * math.pi * phase)
    p["twist"] = -9 * math.sin(2 * math.pi * phase)
    if dribble:
        if len(dribble) == 2:
            p = dribble_arm2(p, phase, *dribble)
        else:
            p = dribble_arm(p, phase, *dribble)
    return p


# ----------------------------------------------------------------- estilos (Reborn, fase C)
# Cada personaje tiene un estilo de movimiento (game/data/characters.json → "style"). El estilo cambia las poses
# base (altura, inclinación, base, brazo libre, cabeza), el rebote y el braceo al correr, la defensa y el gesto
# del tiro. NO cambia los tiempos de los eventos (soltar, despegue, aterrizaje…): la lógica del juego es la misma
# para todos. Valores: drop/wide en m (para 1,85 m), lean/head en grados, el resto multiplicadores o grados.
STYLE_DEF = dict(drop=0.0, lean=0.0, wide=0.0, head=0.0, guard_af=0.0, guard_ao=0.0, guard_el=0.0,
                 bob=1.0, swing=1.0, lift=1.0, sway=0.0, twist=1.0,
                 def_drop=0.0, def_arms=0.0, def_wide=0.0, flick=0.0, follow=0.0, offhand=0.0)
STYLES = {
    # base que lo controla todo: bote bajo y protegido, brazo libre en guardia alta
    "TECHNICIAN": dict(drop=0.02, lean=3, wide=0.01, guard_af=10, guard_el=8, head=-2),
    # espectáculo: bote suelto y algo más alto, cadera que se balancea, brazo libre suelto, braceo amplio
    "SHOWMAN": dict(drop=-0.005, lean=-1, guard_af=-16, guard_el=-28, guard_ao=6, sway=1.0, swing=1.12, bob=1.1,
                    offhand=18),
    # tirador: erguido, cabeza arriba mirando el aro, muñeca que remata y brazo que se queda arriba
    "SNIPER": dict(drop=-0.015, lean=-3, head=-4, flick=14, follow=4, swing=0.92),
    # acróbata: ligero, rebota mucho al correr, levanta más los pies
    "ACROBAT": dict(drop=-0.01, wide=-0.01, bob=1.45, lift=1.18, swing=1.05, lean=2, twist=1.15),
    # potencia: bajo, ancho, hombros adelante, codo libre hacia fuera, zancada pesada
    "POWER": dict(drop=0.02, lean=5, wide=0.03, guard_ao=14, guard_el=12, bob=0.8, lift=0.85, swing=1.15,
                  def_drop=0.01, def_wide=0.02),
    # guardián: defensa muy baja y ancha con los brazos arriba (muro), ataque sobrio
    "GUARDIAN": dict(drop=0.015, lean=2, wide=0.025, bob=0.85, lift=0.9, def_drop=0.035, def_arms=16,
                     def_wide=0.035),
    # fluido: relajado, más giro de tronco al correr, brazo libre bajo
    "FLOW": dict(lean=-1, guard_af=-8, guard_el=-14, twist=1.3, swing=0.88, sway=0.45),
}


def style_params(style):
    st = dict(STYLE_DEF)
    st.update(STYLES.get(style or "", {}))
    return st


def styled(p, st, guard=None):
    """Aplica el estilo a una pose base: altura, inclinación, base y cabeza; guard = lado del brazo libre."""
    q = over(p, drop=p["drop"] + st["drop"], lean=p["lean"] + st["lean"], head_x=p["head_x"] + st["head"],
             fxL=p["fxL"] + st["wide"], fxR=p["fxR"] + st["wide"])
    if guard:
        q[f"af{guard}"] += st["guard_af"]
        q[f"ao{guard}"] += st["guard_ao"]
        q[f"el{guard}"] = max(0.0, q[f"el{guard}"] + st["guard_el"])
    return q


# ----------------------------------------------------------------- definición de animaciones
def definitions(rig, style=None):
    A = {}
    S = lambda p, **t: solve(rig, p, **t)
    ST = style_params(style)
    # poses base con el estilo del personaje (nombres locales: todo lo de abajo las usa)
    STANCE = styled(globals()["STANCE"], ST)
    HOLDB = styled(globals()["HOLDB"], ST)
    DRIB_BODY = styled(globals()["DRIB_BODY"], ST, guard="L")
    IDLE = globals()["IDLE"]
    D0 = globals()["DEFENSE"]
    DEFENSE = over(D0, drop=D0["drop"] + ST["def_drop"], fxL=D0["fxL"] + ST["def_wide"], fxR=D0["fxR"] + ST["def_wide"],
                   afL=D0["afL"] + ST["def_arms"], afR=D0["afR"] + ST["def_arms"] * 0.6)

    # REPOSO sin balón: respiración y balanceo leve
    def idle(fr):
        t = fr / 60 * 2 * math.pi
        return over(IDLE, drop=0.02 + 0.006 * math.sin(t), lean=3 + 1.2 * math.sin(t + 0.6),
                    head_x=-2 + 1.5 * math.sin(t + 1.2), head_z=4 * math.sin(t * 0.5),
                    afL=3 + 2 * math.sin(t + 0.4), afR=3 + 2 * math.sin(t + 0.9), hroll=1.5 * math.sin(t * 0.5))
    A["idle"] = dict(len=60, loop=True, f=idle, ev={})

    # REPOSO con balón: un bote por ciclo. (v0.12) La mano empuja de verdad: recibe arriba con la palma hacia
    # el suelo, baja con el balón, lo suelta y vuelve arriba a esperarlo (antes la mano casi no se movía).
    d_keys = dribble_keys(S, DRIB_BODY, "R", top=(-0.30, -0.38, 0.90), low=(-0.31, -0.44, 0.70), wait=(-0.30, -0.37, 0.94))

    def idle_ball(fr):
        ph = fr / 20
        p = drib_body_push(DRIB_BODY, drib_push_amount(ph))
        if ST["sway"]:
            # cadera y hombros que se mecen con el bote (no mueve la mano que bota: va con IK por claves)
            p["hroll"] += 3.0 * ST["sway"] * math.sin(2 * math.pi * ph)
            p["twist"] += 4.0 * ST["sway"] * math.sin(2 * math.pi * (ph - 0.15))
            p["head_z"] += 3.0 * ST["sway"] * math.sin(2 * math.pi * (ph - 0.3))
        return dribble_arm2(p, ph, "R", d_keys)
    DEV = {"bounce": 10 / FPS, "hand": 0.0, "release": 20 * DRIB_RELEASE / FPS}
    A["idle_ball"] = dict(len=20, loop=True, f=idle_ball, ev=dict(DEV), hand="R")
    A["idle_ball_L"] = dict(len=20, loop=True, f=lambda fr: mirror(idle_ball(fr)), ev=dict(DEV), hand="L")

    # ANDAR
    def walk(fr):
        return gait(over(IDLE, drop=0.03, lean=5), fr / 30, 0.42, 0.08, 0.6, 0.012, 22, 18)
    A["walk"] = dict(len=30, loop=True, f=walk, ev={"step": [0.0, 15 / FPS]}, speed=1.6)

    # CORRER (sin balón)
    RUNB = over(STANCE, drop=0.075, lean=16, head_x=-12, af_=8, ao_=-31, at_=8, fing_=38, spr_=2)

    def run(fr):
        p = gait(RUNB, fr / 18, 0.95, 0.22 * ST["lift"], 0.36, 0.03 * ST["bob"], 50 * ST["swing"], 88)
        p["twist"] *= ST["twist"]
        return p
    A["run"] = dict(len=18, loop=True, f=run, ev={"step": [0.0, 9 / FPS]}, speed=5.4)

    RUNBALL = over(STANCE, drop=0.08, lean=20, head_x=-16, afL=40, aoL=-20, elL=80, atL=30)
    # el balón bota delante y por fuera del pie derecho (antes rozaba la zapatilla al correr)
    # (v0.12) en carrera el balón se empuja hacia delante: la mano lo recibe a la altura de la cintura y lo
    # suelta por delante; bota por delante y por fuera del pie derecho
    r_keys = dribble_keys(S, RUNBALL, "R", top=(-0.33, -0.44, 0.96), low=(-0.35, -0.56, 0.80), wait=(-0.33, -0.42, 0.99))

    def run_ball(fr):
        p = gait(RUNBALL, fr / 18, 0.88, 0.18 * ST["lift"], 0.38, 0.028 * ST["bob"], 0, 80, dribble=("R", r_keys))
        p["twist"] *= ST["twist"]
        p["afL"], p["elL"] = RUNBALL["afL"], RUNBALL["elL"]
        p["fingL"] = 30
        return p
    REV = {"step": [0.0, 9 / FPS], "bounce": 9 / FPS, "release": 18 * DRIB_RELEASE / FPS}
    A["run_ball"] = dict(len=18, loop=True, f=run_ball, ev=dict(REV), speed=5.0, hand="R")
    A["run_ball_L"] = dict(len=18, loop=True, f=lambda fr: mirror(run_ball(fr)), ev=dict(REV), speed=5.0, hand="L")

    # DEFENSA: desplazamiento lateral (pasos cortos sin cruzar)
    def defense(fr):
        # paso deslizado: un pie se separa y el otro lo sigue sin cruzarse; el peso pasa de un pie al otro
        # (la cadera se va hacia el pie que apoya) y el tronco rebota un poco en cada apoyo
        ph = fr / 20
        w = math.sin(2 * math.pi * ph)
        p = dict(DEFENSE)
        p["fzL"] = 0.045 * max(0.0, w) ** 1.5
        p["fzR"] = 0.045 * max(0.0, -w) ** 1.5
        p["fxL"] = 0.23 + 0.05 * w
        p["fxR"] = 0.23 - 0.05 * w
        p["hroll"] = -3.5 * w                   # peso sobre el pie de apoyo
        p["hyaw"] = 2.0 * math.sin(2 * math.pi * (ph - 0.1))
        p["drop"] = 0.23 + 0.014 * math.cos(4 * math.pi * ph)
        p["lean"] = 24 + 1.5 * math.cos(4 * math.pi * (ph - 0.06))
        p["head_x"] = -22 - 1.5 * math.cos(4 * math.pi * (ph - 0.12))   # la cabeza llega un poco después
        p["afL"] = 32 + 5 * math.sin(2 * math.pi * (ph - 0.08))
        p["afR"] = 92 - 4 * math.sin(2 * math.pi * (ph - 0.08))
        return p
    A["defense"] = dict(len=20, loop=True, f=defense, ev={}, speed=3.6)

    # FRENADA / cambio de dirección
    brake0 = over(STANCE, drop=0.07, lean=18)
    brake1 = over(STANCE, drop=0.17, lean=-6, head_x=-4, fyL=0.42, fyR=-0.2, toeR=25, af_=35, ao_=5, el_=30)
    A["brake"] = dict(len=12, loop=False, f=keys_anim([(0, brake0), (4, brake1), (12, STANCE)], 12), ev={})

    # balón sujeto con dos manos a la altura del pecho
    HOLD = S(HOLDB, **two((0, -0.30, 1.17)))

    # TIRO EN SUSPENSIÓN
    s_g = S(over(HOLDB, drop=0.17, lean=14, head_x=-16), **two((0, -0.27, 0.98)))
    TOB = over(HOLDB, drop=-0.02, lean=4, head_x=-12, toe_=38, fyL=0.04, fyR=-0.01)
    s_to = S(TOB, **two((0, -0.22, 1.55)))
    s_set = S(over(TOB, fz_=0.05, toe_=30, head_x=-16, lean=2), **two((0, -0.14, 1.98)))
    s_rel = over(s_set, afR=168 + ST["follow"], aoR=-26, elR=6, wfR=55 + ST["flick"], fingR=0, atR=10,
                 afL=135 - ST["offhand"] * 0.5, aoL=s_set["aoL"] + ST["offhand"], elL=40, lean=2)
    s_air = over(s_rel, fzL=0.07, fzR=0.04, fyL=0.06, fyR=-0.02)
    s_land = over(STANCE, drop=0.11, lean=8, afR=100, aoR=-28, elR=25, wfR=40, afL=55, elL=35, aoL=-20)
    A["shoot"] = dict(len=36, loop=False, f=keys_anim(
        [(0, HOLD), (7, s_g), (10, s_to), (15, s_set), (17, s_rel), (24, s_air), (27, s_land), (36, STANCE)], 36),
        ev={"takeoff": 10 / FPS, "release": 16 / FPS, "land": 27 / FPS}, two_hand_until="release")

    # (Reborn) FORMAS DE TIRO por nivel (data/moves.json). Mismos fotogramas y eventos que «shoot»: el juego
    # usa los tiempos de «shoot» y solo cambia la animación, el ritmo y la presión del defensor.
    # RÁPIDO: casi sin flexión, el balón sale desde la frente, sin estirar del todo el brazo.
    q_g = S(over(HOLDB, drop=0.04, lean=5, head_x=-12), **two((0, -0.26, 1.24)))
    q_to = S(over(TOB, toe_=24), **two((0, -0.22, 1.5)))
    q_set = S(over(TOB, fz_=0.02, toe_=22, head_x=-15, lean=4), **two((0, -0.2, 1.74)))
    q_rel = over(q_set, afR=150 + ST["follow"], aoR=-24, elR=22, wfR=60 + ST["flick"], fingR=0, atR=10,
                 afL=118, elL=48, lean=4)
    q_air = over(q_rel, fzL=0.04, fzR=0.02, fyL=0.04)
    A["shoot_quick"] = dict(len=36, loop=False, f=keys_anim(
        [(0, HOLD), (7, q_g), (10, q_to), (15, q_set), (17, q_rel), (24, q_air), (27, s_land), (36, STANCE)], 36),
        ev={"takeoff": 10 / FPS, "release": 16 / FPS, "land": 27 / FPS}, two_hand_until="release")
    # ALTO: flexión profunda, el balón sube por encima de la cabeza y sale con el brazo vertical; la otra mano
    # acompaña arriba (más difícil de tapar, más lento)
    h_g = S(over(HOLDB, drop=0.31, lean=19, head_x=-20), **two((0, -0.25, 0.88)))
    h_to = S(over(TOB, toe_=42, drop=-0.03), **two((0, -0.18, 1.66)))
    h_set = S(over(TOB, fz_=0.07, toe_=34, head_x=-20, lean=0, drop=-0.03), **two((0, -0.08, 2.12)))
    h_rel = over(h_set, afR=178 + ST["follow"] * 0.3, aoR=-22, elR=2, wfR=58 + ST["flick"], fingR=0, atR=8,
                 afL=162, aoL=-14, elL=24, lean=-1)
    h_air = over(h_rel, fzL=0.09, fzR=0.06, fyL=0.05, fyR=-0.02)
    A["shoot_high"] = dict(len=36, loop=False, f=keys_anim(
        [(0, HOLD), (7, h_g), (10, h_to), (15, h_set), (17, h_rel), (24, h_air), (27, s_land), (36, STANCE)], 36),
        ev={"takeoff": 10 / FPS, "release": 16 / FPS, "land": 27 / FPS}, two_hand_until="release")

    # BANDEJA (despegue con la izquierda, sube la rodilla derecha, deja el balón con la derecha)
    l0 = S(over(HOLDB, drop=0.1, lean=16), **two((0, -0.30, 1.08)))
    LTO = over(HOLDB, drop=0.02, lean=8, fyL=-0.05, toeL=35, fyR=0.3, fzR=0.38, toeR=10)
    l_to = S(LTO, **two((-0.05, -0.25, 1.62)))
    l_rel = over(l_to, afR=174, aoR=-24, elR=6, wfR=35, atR=10, afL=105, elL=50, aoL=-14, head_x=-25, lean=0)
    l_air = over(l_rel, fyR=0.2, fzR=0.25, fzL=0.08)
    l_land = over(STANCE, drop=0.12, lean=10, afR=70, elR=20, afL=40)
    A["layup"] = dict(len=30, loop=False, f=keys_anim(
        [(0, l0), (8, l_to), (14, l_rel), (20, l_air), (24, l_land), (30, STANCE)], 30),
        ev={"takeoff": 8 / FPS, "release": 14 / FPS, "land": 24 / FPS}, two_hand_until="takeoff", hand="R")

    # MATE a dos manos con cuelgue del aro
    d_g = S(over(HOLDB, drop=0.2, lean=22, head_x=-20, fyL=0.12, fyR=-0.12), **two((0, -0.28, 0.92)))
    DTO = over(HOLDB, drop=-0.02, lean=2, toe_=40, head_x=-22)
    d_to = S(DTO, **two((0, -0.2, 1.8)))
    d_cock = S(over(DTO, lean=-14, fz_=0.26, fyL=-0.12, fyR=-0.08, head_x=-10), **two((0, 0.06, 2.2)))
    d_slam = S(over(DTO, lean=22, fz_=0.12, fyL=0.14, fyR=0.06, head_x=-5, wf_=30), **two((0, -0.44, 2.02)))
    d_hang = over(d_slam, lean=-4, afR=174, aoR=-26, elR=6, wfR=-10, fingR=60, afL=150, aoL=-6, elL=20,
                  fzL=0.04, fzR=0.0, fyL=0.08, fyR=-0.05, head_x=-8, toe_=20)
    d_hang2 = over(d_hang, fyL=-0.06, fyR=0.08, lean=0)
    d_land = over(STANCE, drop=0.16, lean=14, af_=50, ao_=-10, el_=40)
    A["dunk"] = dict(len=40, loop=False, f=keys_anim(
        [(0, HOLD), (8, d_g), (10, d_to), (17, d_cock), (22, d_slam), (25, d_hang), (31, d_hang2), (36, d_land), (40, STANCE)], 40),
        ev={"takeoff": 10 / FPS, "slam": 22 / FPS, "release_rim": 31 / FPS, "land": 36 / FPS}, two_hand_until="slam")

    # ALLEY-OOP (v0.7): llega corriendo sin balón, salta con los brazos estirados hacia el pase, lo atrapa
    # arriba con las dos manos (fotograma 15), lo arma detrás de la cabeza y machaca como el mate.
    al_run = over(STANCE, drop=0.08, lean=14, head_x=-18, af_=20, ao_=-10, el_=60, fyL=0.14, fyR=-0.1)
    al_g = over(STANCE, drop=0.2, lean=20, head_x=-26, af_=-30, ao_=-14, el_=30, fyL=0.12, fyR=-0.12)
    ALTO = over(DTO, head_x=-34, lean=-2)
    al_to = S(ALTO, **two((0, -0.34, 2.02), 0.24))
    al_reach = S(over(ALTO, lean=-6, fz_=0.2, fyL=-0.08, fyR=-0.02, head_x=-38, fing_=10, wf_=-12), **two((0, -0.34, 2.42), 0.24))
    al_catch = S(over(ALTO, lean=-10, fz_=0.24, fyL=-0.1, fyR=-0.05, head_x=-30), **two((0, -0.28, 2.38)))
    al_cock = S(over(DTO, lean=-14, fz_=0.26, fyL=-0.12, fyR=-0.08, head_x=-12), **two((0, 0.06, 2.22)))
    A["alley"] = dict(len=40, loop=False, f=keys_anim(
        [(0, al_run), (6, al_g), (9, al_to), (13, al_reach), (15, al_catch), (18, al_cock), (22, d_slam), (25, d_hang),
         (31, d_hang2), (36, d_land), (40, STANCE)], 40),
        ev={"takeoff": 9 / FPS, "catch": 15 / FPS, "slam": 22 / FPS, "release_rim": 31 / FPS, "land": 36 / FPS},
        two_hand_until="slam")

    # PASE DE PECHO
    p_push = S(over(HOLDB, drop=0.07, lean=16, fyL=0.12, wf_=30), **two((0, -0.62, 1.2)))
    A["pass"] = dict(len=14, loop=False, f=keys_anim([(0, HOLD), (5, p_push), (8, p_push), (14, STANCE)], 14),
                     ev={"release": 6 / FPS}, two_hand_until="release")

    # RECEPCIÓN
    c_out = S(over(STANCE, drop=0.06, lean=10, at_=20, fing_=6), **two((0, -0.52, 1.25), 0.15))
    A["catch"] = dict(len=10, loop=False, f=keys_anim([(0, c_out), (4, c_out), (10, HOLD)], 10), ev={"secure": 4 / FPS})

    # TAPÓN
    b_to = over(STANCE, drop=0.16, lean=12, af_=50, ao_=-22, el_=40)
    b_up = over(STANCE, drop=-0.02, lean=-2, toe_=35, af_=172, ao_=-28, el_=4, wf_=-10, fz_=0.06, head_x=-28)
    A["block"] = dict(len=28, loop=False, f=keys_anim([(0, STANCE), (4, b_to), (6, over(b_up, af_=120)), (11, b_up), (17, b_up),
                                                       (22, over(STANCE, drop=0.12)), (28, STANCE)], 28),
                      ev={"takeoff": 6 / FPS, "window": [8 / FPS, 16 / FPS], "land": 22 / FPS})

    # REBOTE: salto con dos manos y bajar el balón al pecho
    r_up = over(b_up, af_=165, ao_=-26, el_=12)
    r_grab = S(over(b_up, fing_=30), **two((0, -0.18, 2.3)))
    A["rebound"] = dict(len=28, loop=False, f=keys_anim([(0, STANCE), (4, b_to), (6, over(r_up, af_=120)), (12, r_up), (14, r_grab),
                                                         (22, S(over(HOLDB, drop=0.13), **two((0, -0.3, 1.1)))), (28, HOLD)], 28),
                        ev={"takeoff": 6 / FPS, "grab": 13 / FPS, "land": 22 / FPS})

    # ROBO: zarpazo bajo con la derecha y paso adelante
    STB = over(STANCE, drop=0.14, lean=32, twist=-16, head_x=-20, fyR=0.3, fyL=-0.12, afL=10, aoL=-14, elL=40, atR=0, wfR=10)
    st_r = S(STB, hR=(-0.14, -0.78, 0.82))
    st_r2 = S(over(STB, twist=8), hR=(0.06, -0.72, 0.78))
    A["steal"] = dict(len=16, loop=False, f=keys_anim([(0, STANCE), (5, st_r), (9, st_r2), (16, STANCE)], 16),
                      ev={"window": [4 / FPS, 9 / FPS]})

    # CELEBRACIÓN: doble bíceps y pecho fuera
    ce1 = over(IDLE, drop=0.06, lean=-10, head_x=12, af_=0, ao_=55, el_=115, at_=-90, fing_=90, shrug_=10)
    ce2 = over(ce1, ao_=62, el_=128, drop=0.03, lean=-14)
    A["celebrate"] = dict(len=40, loop=False, f=keys_anim([(0, STANCE), (8, ce1), (14, ce2), (20, ce1), (26, ce2), (40, IDLE)], 40), ev={})

    # CROSSOVER y demás regates: ver dribbles() (v0.5). cr0 = postura de partida con la derecha.
    cr0 = dribble_arm2(DRIB_BODY, 0.0, "R", d_keys)
    # ---------------------------------------------------------- movimientos propios de v0.3
    # GIRO (spin): pivote sobre el pie izquierdo, la pierna derecha barre por detrás y el balón va
    # protegido con las dos manos delante de la cadera (v0.5: 14 cm más adelante, sin tocar el vientre). El juego gira el modelo 360° (hacia la derecha
    # en "spin", hacia la izquierda en "spin_L"); aquí solo se anima el cuerpo.
    SPB = over(STANCE, drop=0.16, lean=20, head_x=-10, fxL=0.06, fxR=0.06)
    sp0 = S(over(SPB, fyL=0.16, fyR=-0.10, twist=-10, toeR=10), **two((-0.12, -0.38, 0.96)))
    sp_plant = S(over(SPB, drop=0.19, fyL=0.22, fyR=-0.02, fzR=0.04, lean=24, twist=-24, hroll=-4, toeL=0),
                 **two((-0.16, -0.30, 0.92)))
    sp_mid = S(over(SPB, drop=0.15, fyL=0.04, fxL=0.02, fyR=0.10, fxR=0.30, fzR=0.12, toeR=20, lean=14,
                    twist=-34, hroll=-6, head_z=-30), **two((-0.14, -0.24, 0.98)))
    sp_swing = S(over(SPB, drop=0.13, fyL=-0.02, fyR=0.34, fxR=0.14, fzR=0.08, toeR=10, toeL=20, lean=18,
                      twist=-12, hroll=4, head_z=-10), **two((-0.12, -0.34, 0.94)))
    sp_out = S(over(SPB, drop=0.11, fyL=-0.12, fyR=0.18, toeL=25, lean=22, twist=-6), **two((-0.10, -0.40, 0.96)))
    A["spin"] = dict(len=15, loop=False, f=keys_anim([(0, sp0), (3, sp_plant), (7, sp_mid), (11, sp_swing), (15, sp_out)], 15),
                     ev={"plant": 3 / FPS, "secure": 15 / FPS}, two_hand_until="secure", hand="R")
    A["spin_L"] = dict(len=15, loop=False, f=lambda fr: mirror(A["spin"]["f"](fr)),
                       ev={"plant": 3 / FPS, "secure": 15 / FPS}, two_hand_until="secure", hand="L")

    # PANTALLA: base ancha, rodillas flexionadas, brazos cruzados sobre el pecho (puños cerrados)
    # y peso adelantado para encajar el choque. Bucle de 1,33 s con una leve tensión.
    SCB = over(STANCE, drop=0.13, hfwd=0.02, lean=8, head_x=-4, fxL=0.21, fxR=0.21, fyL=0.04, fyR=0.0,
               toe_=0, fing_=85, wf_=10, at_=20, shrug_=6)
    # manos cruzadas delante de la cadera (protección habitual al poner un bloqueo)
    sc_arms = S(SCB, hL=(-0.05, -0.24, 0.98), hR=(0.06, -0.21, 0.94))

    def screen(fr):
        t = fr / 40 * 2 * math.pi
        return over(sc_arms, drop=0.13 + 0.008 * math.sin(t), lean=8 + 1.5 * math.sin(t + 0.8),
                    hroll=1.2 * math.sin(t * 0.5), head_z=5 * math.sin(t * 0.5))
    A["screen"] = dict(len=40, loop=True, f=screen, ev={})
    # choque: el pantallista encaja el golpe (se usa al contactar con un defensor)
    sc_hit = over(sc_arms, drop=0.16, lean=-4, head_x=4, fyL=0.0, fyR=-0.08, toe_=0)
    A["screen_hit"] = dict(len=14, loop=False, f=keys_anim([(0, sc_arms), (3, sc_hit), (14, sc_arms)], 14), ev={})

    # JUEGO DE ESPALDAS: cadera baja y atrás, bote bajo con la mano exterior, antebrazo libre en
    # barra para sentir al defensor y cabeza girada mirando el aro por encima del hombro.
    POB = over(STANCE, drop=0.19, hfwd=-0.03, lean=24, head_x=-6, head_z=-38, fxL=0.22, fxR=0.22, fyL=0.04, fyR=-0.02,
               afL=10, aoL=20, elL=70, atL=10, wfL=-10, fingL=20, twist=-8)
    POB = S(POB, hL=(0.46, 0.10, 1.12))   # antebrazo en barra a la altura del pecho, hacia el defensor
    po_top = S(POB, hR=(-0.40, -0.16, 0.74))
    po_bot = S(POB, hR=(-0.42, -0.20, 0.56))

    def post(fr):
        ph = fr / 24
        p = over(POB, drop=0.19 + 0.012 * math.cos(2 * math.pi * ph), hroll=3 * math.sin(2 * math.pi * ph))
        # paso corto hacia atrás alternando pies (ganar terreno de espaldas)
        p["fyL"] = 0.04 - 0.05 * max(0.0, math.sin(2 * math.pi * ph))
        p["fzL"] = 0.04 * max(0.0, math.sin(2 * math.pi * ph))
        p["fyR"] = -0.02 - 0.05 * max(0.0, math.sin(2 * math.pi * (ph + 0.5)))
        p["fzR"] = 0.04 * max(0.0, math.sin(2 * math.pi * (ph + 0.5)))
        p["afL"] = POB["afL"] + 6 * math.sin(2 * math.pi * ph + 1.0)
        return dribble_arm(p, ph, "R", po_top, po_bot)
    A["post"] = dict(len=24, loop=True, f=post, ev={"bounce": 12 / FPS, "hand": 0.0}, hand="R", speed=1.0)
    A["post_L"] = dict(len=24, loop=True, f=lambda fr: mirror(post(fr)), ev={"bounce": 12 / FPS, "hand": 0.0}, hand="L", speed=1.0)

    # GANCHO: hombro izquierdo hacia el aro, despega con el pie izquierdo y sube la rodilla derecha;
    # el brazo derecho barre de lado por encima de la cabeza con el codo casi recto y el izquierdo
    # protege. El juego coloca el cuerpo de lado (90°) respecto al aro durante el movimiento.
    h0 = S(over(HOLDB, drop=0.12, lean=14), **two((0, -0.28, 1.10)))
    h_g = S(over(HOLDB, drop=0.17, lean=10, hroll=-6, fxL=0.10, fxR=0.14, head_z=25, fyL=0.02),
            **two((-0.24, -0.16, 1.22)))
    HTO = over(HOLDB, drop=0.02, lean=2, hroll=-4, head_z=40, head_x=-14, fyL=0.0, fxL=0.08, toeL=35,
               fyR=0.26, fzR=0.34, fxR=0.10, toeR=8, fingR=0, fingL=10)
    h_to = S(HTO, hR=(-0.46, -0.06, 1.55), hL=(0.30, -0.28, 1.45))
    h_rel = over(h_to, afR=8, aoR=150, elR=12, atR=0, wfR=60, fingR=0, afL=62, aoL=22, elL=95, atL=-10,
                 hroll=6, head_z=45, head_x=-24, lean=0)
    h_air = over(h_rel, wfR=78, aoR=158, elR=8, fyR=0.18, fzR=0.24, fzL=0.06)
    h_land = over(STANCE, drop=0.13, lean=8, head_z=20, fxL=0.14, fxR=0.12, afR=30, aoR=-6, elR=40,
                  afL=35, aoL=-10, elL=45)
    A["hook"] = dict(len=30, loop=False, f=keys_anim(
        [(0, h0), (5, h_g), (8, h_to), (14, h_rel), (19, h_air), (24, h_land), (30, STANCE)], 30),
        ev={"takeoff": 8 / FPS, "release": 14 / FPS, "land": 24 / FPS}, two_hand_until="takeoff", hand="R")
    v09(A, S, HOLD, d_slam, d_hang, d_hang2, d_land, l0, l_to, l_rel, l_land, s_g, s_to, s_set, s_rel, s_land, p_push)
    v10(A, S, HOLD, d_slam, d_hang, d_land, al_run, al_g, al_to, ALTO, DTO)
    dribbles(A, S, cr0, d_keys)
    return A


# ----------------------------------------------------------------- v0.9: mates, bandejas, tiros y pases
# Todas parten de las poses de la v0.4-v0.7 (mismas convenciones: x + = izquierda del jugador, y - = delante,
# z arriba, en metros para 1,85 m). Los eventos tienen los mismos nombres que la acción base para que el
# juego use la misma lógica (takeoff/slam/release_rim/land en mates; takeoff/release/land en bandejas y tiros).
def v09(A, S, HOLD, d_slam, d_hang, d_hang2, d_land, l0, l_to, l_rel, l_land, s_g, s_to, s_set, s_rel, s_land, p_push):
    # MATE A UNA MANO en carrera: despega con el pie izquierdo, sube la rodilla derecha, el balón va en la
    # derecha estirada y el brazo izquierdo equilibra por delante. Se cuelga solo con la derecha.
    o_g = S(over(HOLDB, drop=0.18, lean=20, head_x=-18, fyL=0.2, fyR=-0.1), **two((0, -0.3, 0.95)))
    OTO = over(HOLDB, drop=-0.02, lean=4, head_x=-24, toeL=40, fyL=-0.05, fyR=0.32, fzR=0.42, toeR=10)
    o_to = S(OTO, **two((-0.06, -0.22, 1.72)))
    o_rise = S(over(OTO, lean=-4, fzL=0.1, fyL=-0.08, head_x=-30, afL=110, aoL=12, elL=35, atL=-10, fingL=10),
               hR=(-0.12, -0.22, 2.32))
    o_rise = over(o_rise, afL=110, aoL=12, elL=35)
    o_slam = S(over(OTO, lean=18, fzL=0.08, fzR=0.2, fyR=0.12, head_x=-8, wfR=40, afL=70, aoL=30, elL=40),
               hR=(-0.06, -0.46, 2.02))
    o_slam = over(o_slam, afL=70, aoL=30, elL=40)
    o_hang = over(o_slam, lean=-2, afR=174, aoR=-24, elR=6, wfR=-10, fingR=60, afL=40, aoL=40, elL=30,
                  fzL=0.02, fzR=0.06, fyL=0.06, fyR=0.02, head_x=-6, toe_=20)
    o_hang2 = over(o_hang, fyL=-0.04, fyR=0.1, lean=2, aoL=48)
    A["dunk_one"] = dict(len=38, loop=False, f=keys_anim(
        [(0, HOLD), (6, o_g), (9, o_to), (15, o_rise), (20, o_slam), (23, o_hang), (28, o_hang2), (33, d_land), (38, STANCE)], 38),
        ev={"takeoff": 9 / FPS, "slam": 20 / FPS, "release_rim": 28 / FPS, "land": 33 / FPS}, two_hand_until="takeoff", hand="R")

    # TOMAHAWK: salto a dos pies, el balón en la derecha armado muy atrás por detrás de la cabeza (cuerpo en
    # arco) y golpe de arriba abajo. El brazo izquierdo apunta al aro.
    t_g = S(over(HOLDB, drop=0.24, lean=26, head_x=-22, fyL=0.12, fyR=-0.12), **two((0, -0.26, 0.88)))
    TTO = over(HOLDB, drop=-0.03, lean=0, toe_=42, head_x=-26)
    t_to = S(TTO, **two((-0.04, -0.18, 1.82)))
    t_cock = S(over(TTO, lean=-24, fz_=0.3, fyL=-0.16, fyR=-0.2, head_x=-14, wfR=-35, fingR=20), hR=(-0.12, 0.30, 2.08))
    t_cock = over(t_cock, afL=150, aoL=10, elL=12, atL=0, fingL=5)
    t_slam = S(over(TTO, lean=26, fz_=0.14, fyL=0.16, fyR=0.1, head_x=-4, wfR=50, afL=60, aoL=26, elL=40), hR=(-0.05, -0.47, 2.0))
    t_slam = over(t_slam, afL=60, aoL=26, elL=40)
    t_hang = over(d_hang, afL=50, aoL=36, elL=30, fingL=10)
    A["dunk_tomahawk"] = dict(len=40, loop=False, f=keys_anim(
        [(0, HOLD), (8, t_g), (10, t_to), (17, t_cock), (22, t_slam), (25, t_hang), (31, over(t_hang, fyL=-0.06, fyR=0.08)),
         (36, d_land), (40, STANCE)], 40),
        ev={"takeoff": 10 / FPS, "slam": 22 / FPS, "release_rim": 31 / FPS, "land": 36 / FPS}, two_hand_until="takeoff", hand="R")

    # MOLINO: en el aire el brazo derecho da una vuelta completa por el costado (delante, abajo, atrás,
    # arriba) con el balón en la palma y machaca. El brazo izquierdo se abre para equilibrar.
    w_to = S(over(TTO, head_x=-24), **two((0, -0.24, 1.6)))
    WB = over(TTO, lean=2, fz_=0.24, fyL=-0.08, fyR=0.06, head_x=-18, afL=80, aoL=40, elL=20, fingR=30)
    w1 = S(over(WB, wfR=10), hR=(-0.26, -0.5, 1.5))
    w2 = S(over(WB, wfR=0, fz_=0.3), hR=(-0.38, -0.08, 1.2))
    w3 = S(over(WB, wfR=-20, lean=-8, fz_=0.32), hR=(-0.36, 0.34, 1.5))
    w4 = S(over(WB, wfR=-30, lean=-20, fz_=0.3, head_x=-10), hR=(-0.24, 0.24, 2.24))
    w_slam = S(over(TTO, lean=24, fz_=0.14, fyL=0.14, fyR=0.08, head_x=-4, wfR=50), hR=(-0.05, -0.47, 2.0))
    wl = dict(afL=80, aoL=40, elL=20)
    A["dunk_windmill"] = dict(len=44, loop=False, f=keys_anim(
        [(0, HOLD), (8, t_g), (10, w_to), (13, over(w1, **wl)), (16, over(w2, **wl)), (19, over(w3, **wl)), (22, over(w4, **wl)),
         (25, over(w_slam, afL=60, aoL=30, elL=40)), (28, t_hang), (34, over(t_hang, fyL=-0.06, fyR=0.08)), (39, d_land), (44, STANCE)], 44),
        ev={"takeoff": 10 / FPS, "slam": 25 / FPS, "release_rim": 34 / FPS, "land": 39 / FPS}, two_hand_until="takeoff", hand="R")

    # PASO EUROPEO: primer paso hacia la izquierda con el balón protegido en esa cadera, segundo paso
    # cruzando hacia la derecha (el juego desplaza al jugador en zigzag) y bandeja con la derecha.
    e1 = S(over(HOLDB, drop=0.16, lean=18, head_x=-14, fxL=0.28, fyL=0.18, fyR=-0.08, fzR=0.06, hroll=6, twist=12),
           **two((0.12, -0.26, 1.0)))
    e2 = S(over(HOLDB, drop=0.17, lean=16, head_x=-14, fxR=0.26, fyR=0.24, fyL=-0.12, fzL=0.08, toeL=20, hroll=-6, twist=-14),
           **two((-0.16, -0.26, 1.02)))
    A["euro"] = dict(len=36, loop=False, f=keys_anim(
        [(0, l0), (6, e1), (12, e2), (18, l_to), (24, l_rel), (29, over(l_rel, fyR=0.2, fzR=0.25, fzL=0.08)), (32, l_land), (36, STANCE)], 36),
        ev={"step1": 6 / FPS, "step2": 12 / FPS, "takeoff": 18 / FPS, "release": 24 / FPS, "land": 32 / FPS},
        two_hand_until="takeoff", hand="R")

    # BOMBITA (floater): salto corto a una pierna y el balón sale pronto, alto y suave, empujado con la
    # muñeca por encima del defensor.
    f_g = S(over(HOLDB, drop=0.13, lean=14, head_x=-16, fyL=0.16), **two((0, -0.3, 1.05)))
    FTO = over(HOLDB, drop=0.0, lean=6, head_x=-26, toeL=32, fyL=-0.03, fyR=0.24, fzR=0.3, toeR=10)
    f_to = S(FTO, **two((-0.04, -0.28, 1.6)))
    f_rel = S(over(FTO, lean=2, fzL=0.05, head_x=-30, wfR=-20, fingR=0, afL=85, aoL=-6, elL=50), hR=(-0.07, -0.36, 2.08))
    f_rel = over(f_rel, afL=85, aoL=-6, elL=50)
    f_flick = over(f_rel, wfR=55, elR=max(f_rel["elR"] - 8, 0))
    A["floater"] = dict(len=30, loop=False, f=keys_anim(
        [(0, l0), (5, f_g), (8, f_to), (12, f_rel), (14, f_flick), (19, over(f_flick, fyR=0.16, fzR=0.18)), (22, l_land), (30, STANCE)], 30),
        ev={"takeoff": 8 / FPS, "release": 13 / FPS, "land": 22 / FPS}, two_hand_until="takeoff", hand="R")

    # TIRO EN FADE (fadeaway): mismo gesto de tiro con el cuerpo inclinado hacia atrás y las piernas
    # delante; el juego aleja al jugador del aro durante el salto.
    fa_set = over(s_set, lean=-16, head_x=-6, fyL=0.14, fyR=0.06, fz_=0.1)
    fa_rel = over(s_rel, lean=-18, head_x=-4, fyL=0.16, fyR=0.08, fz_=0.12, afR=s_rel["afR"] - 8)
    fa_air = over(fa_rel, fzL=0.14, fzR=0.08, fyL=0.2)
    fa_land = over(s_land, lean=-2, drop=0.13, fyL=0.08)
    A["fadeaway"] = dict(len=36, loop=False, f=keys_anim(
        [(0, HOLD), (7, s_g), (10, over(s_to, lean=-4)), (15, fa_set), (17, fa_rel), (24, fa_air), (27, fa_land), (36, STANCE)], 36),
        ev={"takeoff": 10 / FPS, "release": 16 / FPS, "land": 27 / FPS}, two_hand_until="release")

    # PASE PICADO: empuje hacia abajo y delante; el balón bota a medio camino (lo hace el juego)
    pb = S(over(HOLDB, drop=0.13, lean=24, head_x=-14, fyL=0.16, wf_=40), **two((0, -0.55, 0.86)))
    A["pass_bounce"] = dict(len=14, loop=False, f=keys_anim([(0, HOLD), (5, pb), (8, pb), (14, STANCE)], 14),
                            ev={"release": 6 / FPS}, two_hand_until="release")

    # PASE SIN MIRAR: el pase de pecho con la cabeza girada hacia otro lado
    A["pass_nolook"] = dict(len=14, loop=False, f=keys_anim(
        [(0, over(HOLD, head_z=-20)), (5, over(p_push, head_z=-48, twist=-6)), (8, over(p_push, head_z=-50)), (14, over(STANCE, head_z=-10))], 14),
        ev={"release": 6 / FPS}, two_hand_until="release")

    # CELEBRACIONES (estéticas): señalar al cielo con los dos brazos · brazos cruzados y gesto de «tranquilo»
    sky1 = over(IDLE, drop=0.02, lean=-12, head_x=20, af_=165, ao_=-20, el_=8, at_=0, fing_=70, wf_=-10)
    sky2 = over(sky1, af_=172, lean=-16, head_x=26)
    A["cel_sky"] = dict(len=40, loop=False, f=keys_anim([(0, STANCE), (8, sky1), (16, sky2), (26, sky2), (40, IDLE)], 40), ev={})
    cool = S(over(IDLE, drop=0.01, lean=-6, head_x=-6, fing_=80, at_=40, shrug_=4), hL=(-0.1, -0.2, 1.3), hR=(0.12, -0.18, 1.28))
    cool2 = over(cool, head_x=6, head_z=-8, lean=-8)
    A["cel_cool"] = dict(len=40, loop=False, f=keys_anim([(0, STANCE), (8, cool), (16, cool2), (24, cool), (30, cool2), (40, IDLE)], 40), ev={})
    # (v0.22) BÍCEPS: los dos puños arriba a los lados de la cabeza, pecho fuera, dos tensiones
    flex = S(over(IDLE, drop=0.03, lean=-8, head_x=8, fing_=95, wf_=-15, shrug_=6), hL=(0.36, 0.0, 1.6), hR=(-0.36, 0.0, 1.6))
    flex2 = S(over(flex, drop=0.06, lean=-12, head_x=14, shrug_=10), hL=(0.4, 0.03, 1.56), hR=(-0.4, 0.03, 1.56))
    A["cel_flex"] = dict(len=44, loop=False, f=keys_anim([(0, STANCE), (9, flex), (15, flex2), (21, flex), (27, flex2), (34, flex), (44, IDLE)], 44), ev={})
    # (v0.22) SILENCIO: el índice a los labios mirando a la grada, el otro brazo abajo
    shh = S(over(IDLE, drop=0.02, lean=-2, head_x=4, head_z=-14, fingR=60, wfR=10), hR=(-0.02, -0.15, 1.55))
    shh2 = over(shh, head_z=14, lean=-4)
    A["cel_shh"] = dict(len=44, loop=False, f=keys_anim([(0, STANCE), (9, shh), (20, shh2), (32, shh2), (44, IDLE)], 44), ev={})
    # (v0.22) GOLPE EN EL PECHO: el puño derecho golpea dos veces el lado izquierdo del pecho y señala adelante
    ch_on = S(over(IDLE, drop=0.04, lean=-6, head_x=10, fingR=95), hR=(0.07, -0.17, 1.33))
    ch_off = S(over(ch_on, lean=-8), hR=(0.12, -0.34, 1.42))
    ch_pt = S(over(IDLE, lean=-10, head_x=12, fingR=20, wfR=-10), hR=(-0.2, -0.55, 1.75))
    A["cel_chest"] = dict(len=46, loop=False, f=keys_anim([(0, STANCE), (8, ch_off), (12, ch_on), (17, ch_off), (21, ch_on), (30, ch_pt), (38, ch_pt), (46, IDLE)], 46), ev={})
    # (v0.28) PEDIR EL BALÓN: el brazo derecho arriba, mano abierta, dos sacudidas; el izquierdo marca dónde lo quiere
    call1 = S(over(STANCE, lean=4, head_x=6, fing_=8, wfR=-12, shrugR=8), hR=(-0.30, -0.16, 2.02), hL=(0.26, -0.34, 1.12))
    call2 = S(over(call1, lean=2, twist=5, wfR=8), hR=(-0.42, -0.24, 1.96), hL=(0.28, -0.38, 1.16))
    A["call_ball"] = dict(len=24, loop=True, f=keys_anim([(0, call1), (6, call2), (12, call1), (18, call2), (24, call1)], 24, loop=True), ev={})
    # (v0.28) RIOT POWER: se recoge con los puños al pecho y estalla, brazos abiertos abajo, pecho fuera y cabeza atrás
    pw_in = S(over(STANCE, drop=0.12, lean=16, head_x=-14, fing_=95, shrug_=8), hL=(0.14, -0.20, 1.22), hR=(-0.14, -0.20, 1.22))
    pw_out = S(over(IDLE, drop=0.05, lean=-12, head_x=22, fing_=95, shrug_=4, wf_=-12), hL=(0.52, 0.04, 0.92), hR=(-0.52, 0.04, 0.92))
    pw_out2 = S(over(pw_out, lean=-15, head_x=26), hL=(0.56, 0.06, 0.96), hR=(-0.56, 0.06, 0.96))
    A["power_up"] = dict(len=24, loop=False, f=keys_anim([(0, STANCE), (5, pw_in), (10, pw_out), (15, pw_out2), (20, pw_out), (24, STANCE)], 24), ev={})


# ----------------------------------------------------------------- v0.10: alley-oop por tipo y pase por la espalda
# Los tres alley-oop nuevos comparten despegue (9) y recepción (15) con el «alley» de la v0.7, para que el
# pase llegue a las manos igual; cambia lo que pasa después de atrapar el balón.
def v10(A, S, HOLD, d_slam, d_hang, d_land, al_run, al_g, al_to, ALTO, DTO):
    LBAL = dict(afL=55, aoL=58, elL=25, atL=0, fingL=10)         # brazo izquierdo abierto al costado para equilibrar
    # ALLEY A UNA MANO: estira solo la derecha, atrapa el balón arriba y lo baja de golpe sin recogerlo.
    a1_reach = S(over(ALTO, lean=-6, fz_=0.2, fyL=-0.08, fyR=-0.02, head_x=-38, fingR=10, wfR=-12), hR=(-0.10, -0.36, 2.46))
    a1_reach = over(a1_reach, **LBAL)
    a1_catch = S(over(ALTO, lean=-8, fz_=0.24, fyL=-0.1, fyR=-0.05, head_x=-30, fingR=30), hR=(-0.08, -0.28, 2.40))
    a1_catch = over(a1_catch, **LBAL)
    a1_cock = S(over(DTO, lean=-10, fz_=0.26, fyL=-0.12, fyR=-0.08, head_x=-14, wfR=-30, fingR=30), hR=(-0.08, 0.02, 2.34))
    a1_cock = over(a1_cock, **LBAL)
    a1_slam = S(over(DTO, lean=22, fz_=0.12, fyL=0.14, fyR=0.06, head_x=-5, wfR=50), hR=(-0.05, -0.46, 2.02))
    a1_slam = over(a1_slam, afL=60, aoL=30, elL=40)
    a1_hang = over(d_hang, afL=50, aoL=36, elL=30, fingL=10)
    A["alley_one"] = dict(len=40, loop=False, f=keys_anim(
        [(0, al_run), (6, al_g), (9, al_to), (13, a1_reach), (15, a1_catch), (18, a1_cock), (22, a1_slam), (25, a1_hang),
         (31, over(a1_hang, fyL=-0.06, fyR=0.08)), (36, d_land), (40, STANCE)], 40),
        ev={"takeoff": 9 / FPS, "catch": 15 / FPS, "slam": 22 / FPS, "release_rim": 31 / FPS, "land": 36 / FPS},
        two_hand_until="takeoff", hand="R")

    # ALLEY + MOLINO: atrapa con las dos manos y en el aire la derecha da la vuelta por el costado.
    al_reach = S(over(ALTO, lean=-6, fz_=0.2, fyL=-0.08, fyR=-0.02, head_x=-38, fing_=10, wf_=-12), **two((0, -0.34, 2.42), 0.24))
    al_catch = S(over(ALTO, lean=-10, fz_=0.24, fyL=-0.1, fyR=-0.05, head_x=-30), **two((0, -0.28, 2.38)))
    WB = over(ALTO, lean=2, fz_=0.26, fyL=-0.08, fyR=0.06, head_x=-18, fingR=30)
    wl = dict(afL=80, aoL=40, elL=20, atL=0)
    aw1 = over(S(over(WB, wfR=10), hR=(-0.28, -0.46, 1.78)), **wl)
    aw2 = over(S(over(WB, fz_=0.32), hR=(-0.40, -0.06, 1.52)), **wl)
    aw3 = over(S(over(WB, wfR=-20, lean=-8, fz_=0.32), hR=(-0.36, 0.32, 1.80)), **wl)
    aw4 = over(S(over(WB, wfR=-30, lean=-20, fz_=0.3, head_x=-10), hR=(-0.22, 0.22, 2.36)), **wl)
    aw_slam = over(S(over(DTO, lean=24, fz_=0.14, fyL=0.14, fyR=0.08, head_x=-4, wfR=50), hR=(-0.05, -0.47, 2.02)), afL=60, aoL=30, elL=40)
    t_hang = over(d_hang, afL=50, aoL=36, elL=30, fingL=10)
    A["alley_windmill"] = dict(len=46, loop=False, f=keys_anim(
        [(0, al_run), (6, al_g), (9, al_to), (13, al_reach), (15, al_catch), (18, aw1), (21, aw2), (24, aw3), (27, aw4),
         (30, aw_slam), (33, t_hang), (38, over(t_hang, fyL=-0.06, fyR=0.08)), (42, d_land), (46, STANCE)], 46),
        ev={"takeoff": 9 / FPS, "catch": 15 / FPS, "slam": 30 / FPS, "release_rim": 38 / FPS, "land": 42 / FPS},
        two_hand_until="catch", hand="R")

    # ALLEY + HACHAZO: atrapa con las dos manos, arma el balón con la derecha muy atrás y golpea de arriba abajo.
    at_cock = S(over(DTO, lean=-24, fz_=0.3, fyL=-0.16, fyR=-0.2, head_x=-14, wfR=-35, fingR=20), hR=(-0.12, 0.30, 2.12))
    at_cock = over(at_cock, afL=150, aoL=10, elL=12, atL=0, fingL=5)
    at_slam = over(S(over(DTO, lean=26, fz_=0.14, fyL=0.16, fyR=0.1, head_x=-4, wfR=50), hR=(-0.05, -0.47, 2.0)), afL=60, aoL=26, elL=40)
    A["alley_tomahawk"] = dict(len=44, loop=False, f=keys_anim(
        [(0, al_run), (6, al_g), (9, al_to), (13, al_reach), (15, al_catch), (20, at_cock), (25, at_slam), (28, t_hang),
         (34, over(t_hang, fyL=-0.06, fyR=0.08)), (39, d_land), (44, STANCE)], 44),
        ev={"takeoff": 9 / FPS, "catch": 15 / FPS, "slam": 25 / FPS, "release_rim": 34 / FPS, "land": 39 / FPS},
        two_hand_until="catch", hand="R")

    # PASE POR LA ESPALDA: sin frenar, la derecha lleva el balón a la cadera, lo envuelve por detrás de la
    # espalda y lo suelta hacia la izquierda con un golpe de muñeca. La cabeza sigue mirando al frente.
    pbb = over(HOLDB, drop=0.1, lean=16, head_x=-12, fyL=0.14, fyR=-0.06, twist=-12)
    pb1 = S(over(pbb, wfR=10), hR=(-0.34, -0.06, 0.98), hL=(0.30, -0.30, 1.05))
    pb2 = S(over(pbb, twist=-20, wfR=30, hroll=-4), hR=(-0.22, 0.26, 0.96))
    pb2 = over(pb2, afL=30, aoL=-10, elL=60)
    pb3 = S(over(pbb, twist=-6, wfR=60, fingR=0), hR=(0.04, 0.30, 0.94))
    pb3 = over(pb3, afL=30, aoL=-10, elL=60)
    A["pass_behind"] = dict(len=14, loop=False, f=keys_anim(
        [(0, HOLD), (3, pb1), (5, pb2), (7, pb3), (14, STANCE)], 14),
        ev={"release": 6 / FPS}, hand="R")


# ----------------------------------------------------------------- regates (v0.5)
# Cada regate se define desde la mano DERECHA y su variante izquierda es el espejo exacto (cuerpo, pies,
# manos y balón). "ball" describe la trayectoria del balón como una lista de botes:
#   from/to = mano que suelta y mano que recoge · rel/floor/catch = fotogramas en que sale de la mano,
#   toca el suelo y llega a la otra mano · pt = punto del suelo (x, y) en el sistema del personaje
#   (x + = su izquierda, y - = delante), en metros para 1,85 m (se escala con la estatura).
# Fuera de esos tramos el balón está en la palma de la mano que lo controla. El juego
# (player_visual.gd) y la revisión (render_review.py) aplican la misma regla.
# Los tramos del balón están elegidos para que nunca atraviese el cuerpo: por delante (crossover),
# entre los pies (entre piernas), por detrás de la cadera (por la espalda) o por fuera del pie.

def mirror_ball(lst):
    out = []
    for b in lst:
        q = dict(b)
        q["from"] = "L" if b["from"] == "R" else "R"
        q["to"] = "L" if b["to"] == "R" else "R"
        q["pt"] = (-b["pt"][0], b["pt"][1])
        out.append(q)
    return out


def add_mirrored(A, name, d):
    """Registra <name> (balón en la derecha al empezar) y <name>_L (espejo)."""
    A[name] = d
    f = d["f"]
    m = dict(d)
    m["f"] = lambda fr, f=f: mirror(f(fr))
    m["ball"] = mirror_ball(d["ball"])
    m["hand_from"] = "L"
    A[name + "_L"] = m


def dribbles(A, S, cr0, d_keys):
    L_TOP = mirror(cr0)          # postura de bote con la izquierda (espejo de la derecha)

    # 1) CROSSOVER: amago de salida hacia la derecha (peso y pie derecho afuera), el balón cruza por
    # delante a ras de suelo y el cuerpo sale empujando con el pie derecho hacia la izquierda.
    c_sell = S(over(cr0, drop=0.15, lean=18, bend=-5, hroll=-5, twist=-8, fxR=0.17, fyR=0.10, toeR=6,
                    head_z=-8, wfR=10), hR=(-0.38, -0.30, 0.74))
    # (v0.12) la palma empuja el balón hacia la otra mano y hacia el suelo; la otra lo espera abierta y de
    # cara al balón (palma hacia fuera y abajo), cerca de la rodilla, no con el brazo estirado
    c_rel = S(over(c_sell, twist=-2, fingR=12, sprR=14), hR=(-0.24, -0.40, 0.60), nR=(0.75, 0.0, -0.65))
    c_mid = S(over(DRIB_BODY, **dict(CATCH_L, fingL=16), drop=0.16, lean=22, bend=6, hroll=5, twist=10, fxL=0.26, fyL=0.04, fzL=0.05,
                   fxR=0.10, fyR=-0.04, toeR=30, head_z=6, sprL=16),
              hR=(-0.12, -0.36, 0.66), nR=(0.9, 0.2, -0.2), hL=(0.28, -0.34, 0.66), nL=(-0.7, 0.0, -0.7))
    c_catch = S(over(L_TOP, drop=0.15, lean=21, bend=4, twist=6, fxL=0.22, fyL=0.04, fyR=-0.06, toeR=18,
                     afR=24, aoR=-22, elR=96, atR=40, fingL=16, sprL=16), hL=(0.34, -0.38, 0.74), nL=(-0.45, -0.2, -0.85))
    c_end = over(L_TOP, drop=0.13, lean=19)
    # (v0.5, medida con game/tools/ball_track.gd) bajada y subida de 4 fotogramas: con 3 el balón pasaba de
    # 12 m/s; el bote, algo hacia la mano que recoge (el cuerpo sale hacia ese lado).
    add_mirrored(A, "crossover", dict(len=16, loop=False,
        f=keys_anim([(0, cr0), (3, c_sell), (4, c_rel), (8, c_mid), (12, c_catch), (16, c_end)], 16),
        ev={"cut": 5 / FPS, "switch": 12 / FPS, "chain": 11 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "L", "rel": 4, "floor": 8, "catch": 12, "pt": (0.06, -0.40)})]))

    # 2) ENTRE LAS PIERNAS: zancada con el pie IZQUIERDO adelante (abre el hueco), la derecha empuja el
    # balón desde delante de la pierna de atrás, bota entre los pies y lo recoge la izquierda por detrás
    # de la pierna adelantada. El cuerpo retrocede un poco: separación para pasar o tirar.
    l_set = S(over(DRIB_BODY, **CATCH_L, drop=0.17, lean=18, fxL=0.20, fxR=0.20, fyL=0.30, fyR=-0.18, toeR=14,
                   head_x=-12, twist=-6), hR=(-0.32, -0.44, 0.62))
    l_rel = S(over(l_set, twist=-2, fingR=12, sprR=14), hR=(-0.24, -0.40, 0.50), nR=(0.6, 0.35, -0.7))
    l_mid = S(over(l_set, drop=0.19, twist=4, hroll=2, fingL=16, sprL=16), hR=(-0.28, -0.40, 0.58),
              hL=(0.38, 0.04, 0.58), nL=(-0.6, -0.25, -0.75))
    l_catch = S(over(l_set, drop=0.17, twist=8, afR=22, elR=92, aoR=-24, atR=40, fingL=16, sprL=16),
                hL=(0.38, 0.08, 0.62), nL=(-0.5, -0.3, -0.8))
    l_end = S(over(L_TOP, drop=0.14, lean=17, fyL=0.14, fyR=-0.08, fxL=0.12, fxR=0.10), hL=(0.42, -0.08, 0.70))
    add_mirrored(A, "legs", dict(len=16, loop=False,
        f=keys_anim([(0, cr0), (4, l_set), (5, l_rel), (9, l_mid), (12, l_catch), (16, l_end)], 16),
        ev={"cut": 5 / FPS, "switch": 12 / FPS, "chain": 11 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "L", "rel": 5, "floor": 9, "catch": 12, "pt": (0.04, -0.16)})]))

    # 3) POR DETRÁS DE LA ESPALDA: en carrera, la derecha envuelve el balón por detrás de la cadera y lo
    # lanza al lado izquierdo; bota detrás y por fuera del pie izquierdo y la izquierda lo recoge delante.
    # El cuerpo queda siempre entre el defensor y el balón.
    b_wrap = S(over(DRIB_BODY, drop=0.13, lean=16, twist=-14, hroll=-3, fyL=0.24, fyR=-0.12, toeR=20,
                    head_z=6, afL=30, elL=60), hR=(-0.42, 0.20, 0.86))
    b_rel = S(over(b_wrap, twist=-6, fingR=12, sprR=14), hR=(-0.20, 0.36, 0.76), nR=(0.8, 0.25, -0.5))
    b_mid = S(over(DRIB_BODY, **dict(CATCH_L, fingL=16), drop=0.12, lean=17, twist=6, fyL=0.02, fyR=0.20, fzR=0.08, toeL=22,
                   afR=20, aoR=-25, elR=40, sprL=16), hL=(0.40, -0.04, 0.62), nL=(-0.4, 0.45, -0.8))
    b_catch = S(over(L_TOP, drop=0.12, lean=18, twist=4, fyR=0.24, fyL=-0.14, toeL=24, afR=20, aoR=-24, elR=90, atR=40,
                     fingL=16, sprL=16), hL=(0.40, -0.20, 0.70), nL=(-0.3, 0.2, -0.95))
    b_end = over(L_TOP, drop=0.12, lean=19, fyR=0.10, fyL=-0.04)
    add_mirrored(A, "behind", dict(len=17, loop=False,
        f=keys_anim([(0, cr0), (4, b_wrap), (5, b_rel), (9, b_mid), (13, b_catch), (17, b_end)], 17),
        ev={"cut": 6 / FPS, "switch": 13 / FPS, "chain": 12 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "L", "rel": 4.5, "floor": 9.5, "catch": 13.5, "pt": (0.28, 0.08)})]))

    # 4) HESITACIÓN: frena y se incorpora mirando al aro (hombros cuadrados, mano libre arriba: parece
    # que va a tirar), un bote alto y lento con la misma mano, y arranca explosivo con el primer paso.
    h_up = S(over(DRIB_BODY, drop=0.03, lean=5, head_x=2, fyL=0.04, fyR=-0.02, fxL=0.10, fxR=0.10,
                  afL=34, aoL=-22, elL=48, atL=20, twist=0), hR=(-0.30, -0.24, 0.98))
    h_rel = S(over(h_up, fingR=12, sprR=14), hR=(-0.31, -0.30, 0.90), nR=(-0.15, 0.25, -1.0))
    h_hold = S(over(h_up, drop=0.05, lean=8, fingR=18, sprR=18), hR=(-0.31, -0.30, 0.94), nR=(-0.15, -0.2, -1.0))
    h_go = S(over(DRIB_BODY, drop=0.15, lean=30, head_x=-18, fyR=0.34, fzR=0.06, fyL=-0.12, toeL=34,
                  afL=36, elL=84, twist=-6), hR=(-0.30, -0.36, 0.78), nR=(-0.15, -0.3, -1.0))
    h_end = over(cr0, drop=0.13, lean=22)
    add_mirrored(A, "hesi", dict(len=16, loop=False,
        f=keys_anim([(0, cr0), (3, h_rel), (6, h_up), (9, h_hold), (12, h_go), (16, h_end)], 16),
        ev={"cut": 10 / FPS, "chain": 11 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "R", "rel": 3, "floor": 7, "catch": 11, "pt": (-0.32, -0.30)})]))

    # 5) GIRO con balón: el cuerpo pivota (animación de v0.3: pie de apoyo y barrido de la otra pierna);
    # el balón va protegido con las dos manos pegado a la cadera y sale en la mano del lado de salida.
    # El juego gira el modelo 360°. Sin bote: no hay tramo libre del balón.

    # 6) RETROCESO: dos botes bajos y rápidos con la misma mano mientras da dos pasos cortos hacia atrás,
    # de cara al defensor, con el antebrazo libre en barra para protegerse.
    RB = over(DRIB_BODY, drop=0.17, lean=15, head_x=-10, fxL=0.14, fxR=0.14, afL=62, aoL=-6, elL=58, atL=-20,
              fingL=10)
    RB = S(RB, hL=(0.18, -0.44, 1.08))
    # (v0.12) mismo ciclo de bote que parado (la palma empuja hacia abajo y recibe arriba), bajo y rápido
    r_keys = dribble_keys(S, RB, "R", top=(-0.42, -0.24, 0.80), low=(-0.43, -0.28, 0.66), wait=(-0.42, -0.24, 0.82))

    def retreat(fr):
        ph = fr / 15
        p = dict(RB)
        # pasos atrás alternos: derecha (0–0,5) y luego izquierda (0,5–1)
        u1 = min(1.0, ph / 0.5)
        u2 = max(0.0, (ph - 0.5) / 0.5)
        p["fyR"] = 0.06 - 0.22 * L.smooth(u1) + 0.16 * L.smooth(u2)
        p["fzR"] = 0.06 * math.sin(math.pi * u1) if ph < 0.5 else 0.0
        p["fyL"] = 0.10 - 0.06 * L.smooth(u1) - 0.18 * L.smooth(u2)
        p["fzL"] = 0.06 * math.sin(math.pi * u2) if ph >= 0.5 else 0.0
        p["drop"] = 0.17 + 0.015 * math.cos(4 * math.pi * ph)
        p["lean"] = 15 - 3 * math.sin(2 * math.pi * ph)
        return dribble_arm2(p, (ph * 2.0) % 1.0, "R", r_keys)
    add_mirrored(A, "retreat", dict(len=15, loop=False, f=retreat,
        ev={"cut": 1 / FPS, "chain": 7 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "R", "rel": 0.6, "floor": 4.4, "catch": 7.5, "pt": (-0.42, -0.24)}),
              dict(**{"from": "R", "to": "R", "rel": 8.1, "floor": 11.9, "catch": 15, "pt": (-0.42, -0.24)})]))

    # 7) AMAGO DE CROSSOVER (v0.6, «in-and-out»): el cuerpo vende el crossover hacia la mano libre (hombros,
    # cabeza, cadera y el pie izquierdo afuera) y la derecha lleva el balón hacia dentro; la mano gira sobre
    # el balón, que bota delante y por dentro del pie derecho y vuelve a la MISMA mano por fuera. Salida
    # explosiva por el lado del balón empujando con el pie izquierdo.
    i_sell = S(over(DRIB_BODY, drop=0.16, lean=21, bend=6, hroll=5, twist=12, fxL=0.24, fyL=0.04, fxR=0.10,
                    head_z=9, wfR=26), hR=(-0.16, -0.40, 0.72))
    i_rel = S(over(i_sell, twist=13, fingR=12, sprR=14), hR=(-0.14, -0.40, 0.62), nR=(-0.45, 0.1, -0.9))
    i_roll = S(over(DRIB_BODY, drop=0.17, lean=24, bend=-2, hroll=-2, twist=-4, fxL=0.16, fxR=0.20, fyR=-0.02,
                    head_z=0, fingR=16, sprR=16), hR=(-0.33, -0.40, 0.66), nR=(0.45, 0.0, -0.9))
    i_catch = S(over(i_roll, drop=0.18, lean=26, bend=-5, hroll=-5, twist=-10, fxR=0.27, fyL=0.16, toeL=26,
                     head_z=-6), hR=(-0.36, -0.38, 0.74), nR=(0.3, -0.2, -0.95))
    i_end = over(cr0, drop=0.15, lean=23, fyL=0.12, fyR=-0.04)
    add_mirrored(A, "inout", dict(len=15, loop=False,
        f=keys_anim([(0, cr0), (3, i_sell), (4, i_rel), (8, i_roll), (11, i_catch), (15, i_end)], 15),
        ev={"cut": 9 / FPS, "chain": 11 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "R", "rel": 4, "floor": 7, "catch": 11, "pt": (-0.10, -0.42)})]))

    # (v0.24) VARIANTES que se equipan con una habilidad (dribbles.json → "variants"). Se componen con las
    # mismas poses de arriba para que el balón siga los mismos caminos (nunca atraviesa el cuerpo).
    # 8) DOBLE CRUCE: crossover a la izquierda y, sin parar, otro de vuelta a la derecha.
    add_mirrored(A, "dcross", dict(len=28, loop=False,
        f=keys_anim([(0, cr0), (3, c_sell), (4, c_rel), (8, c_mid), (11, c_catch), (13, mirror(c_rel)), (17, mirror(c_mid)),
                     (21, mirror(c_catch)), (24, mirror(over(c_end, lean=22))), (28, over(cr0, drop=0.14, lean=22))], 28),
        ev={"cut": 17 / FPS, "chain": 22 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "L", "rel": 4, "floor": 7.5, "catch": 11, "pt": (0.06, -0.40)}),
              dict(**{"from": "L", "to": "R", "rel": 13, "floor": 17, "catch": 21, "pt": (-0.06, -0.40)})]))
    # 9) AMAGO Y CRUCE: la hesitación (se incorpora como para tirar) y, cuando el defensor se levanta, crossover.
    add_mirrored(A, "hesicross", dict(len=25, loop=False,
        f=keys_anim([(0, cr0), (3, h_rel), (6, h_up), (9, h_hold), (12, c_sell), (13, c_rel), (17, c_mid), (21, c_catch),
                     (25, c_end)], 25),
        ev={"cut": 15 / FPS, "switch": 21 / FPS, "chain": 20 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "R", "rel": 3, "floor": 6.5, "catch": 10, "pt": (-0.32, -0.30)}),
              dict(**{"from": "R", "to": "L", "rel": 13, "floor": 17, "catch": 21, "pt": (0.06, -0.40)})]))
    # 10) TIJERA: entre las piernas hacia atrás y crossover de vuelta por delante (acaba en la misma mano).
    add_mirrored(A, "legscross", dict(len=27, loop=False,
        f=keys_anim([(0, cr0), (4, l_set), (5, l_rel), (9, l_mid), (12, l_catch), (14, mirror(c_rel)), (18, mirror(c_mid)),
                     (22, mirror(c_catch)), (27, over(cr0, drop=0.14, lean=21))], 27),
        ev={"cut": 18 / FPS, "chain": 22 / FPS}, hand_from="R",
        ball=[dict(**{"from": "R", "to": "L", "rel": 5, "floor": 9, "catch": 12, "pt": (0.04, -0.16)}),
              dict(**{"from": "L", "to": "R", "rel": 14, "floor": 18, "catch": 22, "pt": (-0.06, -0.40)})]))

    # DESEQUILIBRIO del defensor (pierde el paso tras morder un amago): el peso se le va hacia el lado
    # al que iba, cruza los pies, los brazos se abren para no caer y recupera la postura. No hay caída.
    st0 = DEFENSE
    st1 = over(DEFENSE, drop=0.20, lean=8, bend=-14, hroll=-8, twist=-14, fxR=0.34, fxL=-0.02, fyL=0.10,
               fzL=0.10, toeR=0, aoL=40, afL=22, elL=35, aoR=34, afR=10, elR=35, head_z=-20, head_x=-8)
    st2 = over(st1, drop=0.24, bend=-8, fxL=0.06, fzL=0.0, fyL=-0.08, aoL=30, afL=45, head_z=-10)
    st3 = over(DEFENSE, drop=0.18, lean=16, bend=-3)
    A["stumble"] = dict(len=20, loop=False, f=keys_anim([(0, st0), (4, st1), (9, st2), (15, st3), (20, DEFENSE)], 20),
                        ev={"recover": 15 / FPS}, ball=[])
    A["stumble_L"] = dict(A["stumble"])
    A["stumble_L"]["f"] = lambda fr: mirror(A["stumble"]["f"](fr))

    # (Reborn) TOBILLOS ROTOS (grado 3): el pie del lado al que iba resbala, cae sobre la rodilla, apoya la mano
    # en el suelo y se levanta. Misma dirección que «stumble» (hacia +x); «ankle_fall_L» es el espejo.
    af1 = over(DEFENSE, drop=0.26, lean=6, bend=-20, hroll=-12, twist=-18, fxR=0.48, fyL=0.12, fzL=0.14, toeR=0,
               aoL=48, afL=22, elL=34, aoR=40, afR=15, elR=30, head_z=-24, head_x=-6)
    af2 = over(af1, drop=0.52, lean=28, bend=-26, hroll=-16, fxR=0.42, fxL=0.0, fzL=0.0, fyL=-0.12, toeL=40,
               aoR=22, afR=40, elR=8, wfR=-40, aoL=42, afL=34, elL=48, head_z=-14, head_x=-18)
    af3 = over(af2, drop=0.50, lean=32, bend=-22, head_x=-24)
    af4 = over(DEFENSE, drop=0.30, lean=24, bend=-8, fxR=0.2, aoR=30, afR=30, elR=30)
    A["ankle_fall"] = dict(len=28, loop=False, f=keys_anim([(0, DEFENSE), (4, af1), (9, af2), (14, af3), (21, af4), (28, DEFENSE)], 28),
                           ev={"recover": 21 / FPS}, ball=[])
    A["ankle_fall_L"] = dict(A["ankle_fall"])
    A["ankle_fall_L"]["f"] = lambda fr: mirror(A["ankle_fall"]["f"](fr))


# ----------------------------------------------------------------- aplicar al esqueleto
class Rig:
    def __init__(self, builder, arm_ob):
        self.b = builder
        self.ob = arm_ob
        self.pz = L.Poser(arm_ob)
        bones = arm_ob.data.bones
        self.leg = {}
        for s in "LR":
            n = "Left" if s == "L" else "Right"
            hip = bones[f"{n}UpperLeg"].head_local
            knee = bones[f"{n}LowerLeg"].head_local
            ank = bones[f"{n}Foot"].head_local
            L1 = (knee - hip).length
            L2 = (ank - knee).length
            rest = self._ik_angles(L1, L2, -(ank.y - hip.y), ank.z - hip.z)
            self.leg[s] = dict(hip=hip.copy(), ank=ank.copy(), L1=L1, L2=L2, rest=rest, len=(ank - hip).length)
        self.hand_frame = {s: builder.hand_frame(s) for s in "LR"}
        self.fingers = "LeftIndex1" in bones and "LeftThumb3" in bones and "LeftMiddle3" in bones

    @staticmethod
    def _ik_angles(L1, L2, fwd, dz):
        D = min(math.hypot(fwd, dz), (L1 + L2) * 0.9995)
        D = max(D, abs(L1 - L2) + 1e-4)
        g = math.acos(max(-1, min(1, (L1 * L1 + L2 * L2 - D * D) / (2 * L1 * L2))))
        bend = math.pi - g
        a = math.acos(max(-1, min(1, (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D))))
        phi = math.atan2(fwd, -dz)
        return phi + a, bend

    def apply(self, p):
        pz = self.pz
        pz.clear()
        sc = self.b.H / 1.85
        pz.hips(0, -p["hfwd"] * sc, -p["drop"] * sc)
        pz.rot("Hips", p["hpitch"], p["hroll"], p["hyaw"])
        for bn, w in (("Spine", 0.35), ("Chest", 0.35), ("UpperChest", 0.3)):
            pz.rot(bn, p["lean"] * w, p["bend"] * w, p["twist"] * w)
        pz.rot("Neck", p["head_x"] * 0.4, 0, p["head_z"] * 0.4)
        pz.rot("Head", p["head_x"] * 0.6, 0, p["head_z"] * 0.6)
        for s in "LR":
            lg = self.leg[s]
            hip, ank = lg["hip"], lg["ank"]
            fwd = -(ank.y - hip.y) + (p[f"fy{s}"] - p["hfwd"]) * sc
            dz = (ank.z + p[f"fz{s}"] * sc) - (hip.z - p["drop"] * sc)
            tf, bd = self._ik_angles(lg["L1"], lg["L2"], fwd, dz)
            dtf = math.degrees(tf - lg["rest"][0])
            dbd = math.degrees(bd - lg["rest"][1])
            abd = math.degrees(math.atan2(p[f"fx{s}"] * sc, lg["len"]))
            hp = p["hpitch"]
            pz.rot_side(s, "UpperLeg", -dtf - hp, -abd, -p["hyaw"] * (1 if s == "L" else -1))
            pz.rot_side(s, "LowerLeg", dbd, 0, 0)
            pz.rot_side(s, "Foot", dtf - dbd + p[f"toe{s}"], abd * 0.8, 0)
            pz.rot_side(s, "Toes", -p[f"toe{s}"] * 0.6, 0, 0)
            # brazos
            pz.rot_side(s, "Shoulder", 0, -p[f"shrug{s}"], 0)
            pz.rot_side(s, "UpperArm", -p[f"af{s}"], -p[f"ao{s}"], 0, twist=p[f"at{s}"], order='YXZ')
            pz.rot_side(s, "LowerArm", -p[f"el{s}"], 0, 0, twist=p[f"ft{s}"])
            pz.rot_side(s, "Hand", -p[f"wf{s}"], 0, p[f"wd{s}"])
            d, n, t = self.hand_frame[s]
            k = 1 if s == "L" else -1
            curl = p[f"fing{s}"]
            nm = "Left" if s == "L" else "Right"
            if self.fingers:
                # (v0.12) cinco dedos: cada falange se dobla (la del meñique algo más, la del índice algo menos,
                # como una mano de verdad) y los dedos se abren en abanico con spr
                spr = p.get(f"spr{s}", 4.0)
                for f, (b1, b2, b3), kc, ks in (("I", (f"{nm}Index1", f"{nm}Index2", f"{nm}Index3"), 0.9, 1.0),
                                               ("M", (f"{nm}Fingers1", f"{nm}Fingers2", f"{nm}Middle3"), 1.0, 0.0),
                                               ("R", (f"{nm}Ring1", f"{nm}Ring2", f"{nm}Ring3"), 1.05, -0.7),
                                               ("P", (f"{nm}Little1", f"{nm}Little2", f"{nm}Little3"), 1.12, -1.4)):
                    self._rot2(b1, t * k, curl * 0.75 * kc, n, spr * ks * k)
                    pz.rot_axis(b2, t * k, curl * 0.95 * kc)
                    pz.rot_axis(b3, t * k, curl * 0.7 * kc)
                pz.rot_axis(f"{nm}Thumb1", d, curl * 0.3 * k)
                pz.rot_axis(f"{nm}Thumb2", t * k, curl * 0.35)
                pz.rot_axis(f"{nm}Thumb3", t * k, curl * 0.45)
            else:
                pz.rot_axis(f"{nm}Fingers1", t * k, curl * 0.7)
                pz.rot_axis(f"{nm}Fingers2", t * k, curl * 0.8)
                pz.rot_axis(f"{nm}Thumb1", d, curl * 0.3 * k)

    def _rot2(self, bone, ax1, deg1, ax2, deg2):
        """Dos giros (en ejes del armature en reposo) compuestos en el mismo hueso: doblar y abrir."""
        M = self.pz.rest[bone]
        q1 = Quaternion(M.inverted() @ Vector(ax1).normalized(), math.radians(deg1))
        q2 = Quaternion(M.inverted() @ Vector(ax2).normalized(), math.radians(deg2))
        self.ob.pose.bones[bone].rotation_quaternion = q2 @ q1


def _palm(ob, side):
    n = "Left" if side == "L" else "Right"
    pb = ob.pose.bones
    return pb[f"{n}Hand"].head.lerp(pb[f"{n}Fingers1"].head, 0.6)


def palm_normal(ob, side):
    """(v0.12) Normal de la palma (hacia fuera de la palma) con los dedos separados: dedos × través de la mano.
    Misma regla que PlayerVisual.palm() en el juego."""
    n = "Left" if side == "L" else "Right"
    pb = ob.pose.bones
    if f"{n}Index1" not in pb:
        return None
    d = (pb[f"{n}Fingers1"].head - pb[f"{n}Hand"].head).normalized()
    across = (pb[f"{n}Index1"].head - pb[f"{n}Little1"].head).normalized()
    nv = d.cross(across) if side == "L" else across.cross(d)
    return nv.normalized()


def solve(rig, p, **targets):
    """IK de brazo: ajusta af/ao/el (con at fijo) para que la palma llegue al objetivo.
    targets: hL=(x,y,z), hR=(x,y,z) en metros para un personaje de 1,85 m (se escalan).
    (v0.12) nL/nR=(x,y,z): hacia dónde debe mirar la palma (p. ej. (0,0,-1) = hacia el suelo para botar);
    entonces también se ajustan la rotación del brazo (at), la del antebrazo (ft) y la muñeca (wf)."""
    import bpy
    q = dict(p)
    sc = rig.b.H / 1.85
    for side in "LR":
        tg = targets.get(f"h{side}")
        if tg is None:
            continue
        tgt = Vector((tg[0] * (0.85 + 0.15 * sc), tg[1] * sc, tg[2] * sc))
        nt = targets.get(f"n{side}")
        nt = Vector(nt).normalized() if nt is not None else None
        keys = [f"af{side}", f"ao{side}", f"el{side}"]
        if nt is not None:
            keys += [f"at{side}", f"ft{side}", f"wf{side}"]
        init = [q[k] for k in keys]
        lim = {f"ft{side}": (-90, 90), f"wf{side}": (-70, 70), f"at{side}": (-80, 110)}

        def cost(vals):
            for k, v in zip(keys, vals):
                q[k] = v
            rig.apply(q)
            bpy.context.view_layer.update()
            d = (_palm(rig.ob, side) - tgt).length
            reg = sum((v - i) ** 2 for v, i in zip(vals, init)) * 2e-7
            pen = 0.0 if 0 <= vals[2] <= 150 else 0.01 * (abs(vals[2] - max(0, min(150, vals[2]))))
            if nt is not None:
                nv = palm_normal(rig.ob, side)
                if nv is not None:
                    pen += 0.03 * (1.0 - nv.dot(nt))
                for k, v in zip(keys[3:], vals[3:]):
                    lo, hi = lim[k]
                    pen += 0.0004 * (max(0, lo - v) + max(0, v - hi))
            return d * d + reg + pen
        def search(vals):
            best = cost(vals)
            step = 16.0
            while step > 0.25:
                improved = False
                for i in range(len(keys)):
                    for sgn in (1, -1):
                        v2 = list(vals)
                        v2[i] += sgn * step
                        c = cost(v2)
                        if c < best:
                            best, vals, improved = c, v2, True
                if not improved:
                    step *= 0.5
            return best, vals
        best, vals = search(list(init))
        if nt is not None:
            # varias salidas (rotación del antebrazo y muñeca): la orientación de la palma tiene mínimos locales
            for ft0 in (-60.0, 0.0, 60.0):
                for wf0 in (-40.0, 0.0, 40.0):
                    v0 = list(vals)
                    v0[4], v0[5] = ft0, wf0
                    b2, v2 = search(v0)
                    if b2 < best:
                        best, vals = b2, v2
        for k, v in zip(keys, vals):
            q[k] = v
        rig.err = max(getattr(rig, "err", 0.0), math.sqrt(max(best, 0)))
        if nt is not None and __import__("os").environ.get("CR_IK_DEBUG"):
            cost(vals)
            nv = palm_normal(rig.ob, side)
            print("IK", side, "obj", [round(x, 2) for x in tgt], "palma", [round(x, 2) for x in _palm(rig.ob, side)],
                  "normal", [round(x, 2) for x in nv], "quiere", [round(x, 2) for x in nt],
                  {k: round(q[k]) for k in keys})
    return q


def build_all(builder, arm_ob, style=None):
    rig = Rig(builder, arm_ob)
    defs = definitions(rig, style)
    print("estilo de animación:", style or "(base)")
    events = {}
    for name, a in defs.items():
        L.new_action(arm_ob, name)
        n = a["len"]
        last = n if not a["loop"] else n  # en bucles el último fotograma = el primero
        for fr in range(0, last + 1):
            src = fr % n if a["loop"] else fr
            rig.apply(a["f"](src))
            rig.pz.key(fr)
        e = dict(length=n / FPS, loop=a["loop"], events=a["ev"])
        for k in ("speed", "hand", "two_hand_until", "hand_from"):
            if k in a:
                e[k] = a[k]
        if a.get("ball"):
            sc = builder.H / 1.85
            e["ball"] = [dict(**{"from": b["from"], "to": b["to"], "rel": b["rel"] / FPS, "floor": b["floor"] / FPS,
                                 "catch": b["catch"] / FPS,
                                 "pt": [round(b["pt"][0] * (0.85 + 0.15 * sc), 4), round(b["pt"][1] * sc, 4)]})
                         for b in a["ball"]]
        events[name] = e
    return events
