"""COURT RIOT · definición de los personajes (datos de forma y aspecto).
Las medidas son metros. Los atributos de juego están en game/data/characters.json."""

# Paleta del juego (ART_BIBLE): asfalto, blanco cálido, naranja intenso, cian.
ASPHALT = "#1d1f24"
WARM_WHITE = "#f2ede4"
ORANGE = "#ff6a1a"
CYAN = "#16c6d8"

CHARACTERS = {
    "kai": dict(
        name="KAI", role="Base",
        height=1.84, head=1.0, neck=0.95, limb=0.92, muscle=1.0, hand=1.12, shoe=1.0,
        hip=0.145, waist=0.122, chest=0.158, shoulder=0.198, chest_f=0.105, butt=0.10,
        skin="#c48a5f", hair_col="#1b1410", lip="#9a5f45", iris="#5b3a1e",
        hair="kai_spikes", brows=dict(tilt=6, arch=0.004, thick=0.0042),
        mouth="smirk", nose=1.0, ears=1.0,
        jersey_number="3", socks=WARM_WHITE,
        shoes=dict(upper="#f2ede4", sole="#ffffff", accent=CYAN, collar="#26292f", style="low"),
        extra=["wristband_R"],
        alt=dict(shoes=dict(upper="#26292f", sole="#f2ede4", accent=ORANGE, collar="#3a3d44", style="mid"),
                 socks="#26292f", sock_h=0.13, extra=["headband", "wristband_L", "wristband_R"]),
    ),
    "rocco": dict(
        name="ROCCO", role="Pívot",
        height=2.06, head=1.0, neck=1.3, limb=1.15, muscle=1.1, hand=1.22, shoe=1.15,
        hip=0.17, waist=0.16, chest=0.2, shoulder=0.255, chest_f=0.135, butt=0.12,
        skin="#5b3926", hair_col="#120c09", lip="#3e2419", iris="#2b1a10",
        hair="rocco_buzz_beard", brows=dict(tilt=-4, arch=0.002, thick=0.0058),
        mouth="flat", nose=1.25, ears=1.05,
        jersey_number="44", socks="#26292f",
        shoes=dict(upper="#26292f", sole="#f2ede4", accent=ORANGE, collar="#26292f", style="high"),
        extra=["knee_sleeve_L"],
        alt=dict(shoes=dict(upper="#f2ede4", sole="#26292f", accent=CYAN, collar="#c9c3b8", style="mid"),
                 socks=WARM_WHITE, sock_h=0.12, extra=["sleeve_L", "sleeve_R"]),
    ),
    "nova": dict(
        name="NOVA", role="Escolta",
        height=1.80, head=1.0, neck=0.85, limb=0.88, muscle=0.97, hand=1.06, shoe=0.95,
        hip=0.155, waist=0.112, chest=0.148, shoulder=0.178, chest_f=0.118, butt=0.11,
        skin="#8a5536", hair_col="#20140e", lip="#6e3a2a", iris="#3a2414",
        hair="nova_puff", brows=dict(tilt=10, arch=0.006, thick=0.0038),
        mouth="smile", nose=0.9, ears=0.92,
        jersey_number="11", socks=WARM_WHITE,
        shoes=dict(upper=CYAN, sole="#ffffff", accent=WARM_WHITE, collar="#14a9b8", style="mid"),
        extra=["headband", "earrings"],
        alt=dict(shoes=dict(upper="#f2ede4", sole=CYAN, accent=ORANGE, collar="#f2ede4", style="low"),
                 socks=CYAN, sock_h=0.08, extra=["wristband_L", "wristband_R", "knee_sleeve_R"]),
    ),
    "ghost": dict(
        name="GHOST", role="Alero",
        height=1.96, head=0.98, neck=1.0, limb=0.96, muscle=1.04, hand=1.15, shoe=1.05,
        hip=0.148, waist=0.124, chest=0.162, shoulder=0.212, chest_f=0.108, butt=0.10,
        skin="#9c6644", hair_col="#16181d", lip="#6a3b29", iris="#2e1d12",
        hair="ghost_durag", brows=dict(tilt=2, arch=0.003, thick=0.0046),
        mouth="flat", nose=1.05, ears=0.98,
        jersey_number="7", socks="#26292f",
        shoes=dict(upper="#16181d", sole="#f2ede4", accent=CYAN, collar="#16181d", style="mid"),
        extra=["sleeve_R"],
        alt=dict(shoes=dict(upper="#f2ede4", sole="#16181d", accent=ORANGE, collar="#f2ede4", style="high"),
                 socks=WARM_WHITE, sock_h=0.12, extra=["knee_sleeve_L", "knee_sleeve_R", "wristband_L"]),
    ),
    "brick": dict(
        name="BRICK", role="Ala-pívot",
        height=2.01, head=1.02, neck=1.1, limb=1.12, muscle=1.14, hand=1.2, shoe=1.12,
        hip=0.168, waist=0.152, chest=0.198, shoulder=0.248, chest_f=0.132, butt=0.118,
        skin="#e0ac84", hair_col="#3a2414", lip="#a8624a", iris="#4a5a3a",
        hair="brick_flattop", brows=dict(tilt=-2, arch=0.002, thick=0.0062),
        mouth="smirk", nose=1.15, ears=1.05,
        jersey_number="21", socks=WARM_WHITE,
        shoes=dict(upper="#f2ede4", sole="#26292f", accent=ORANGE, collar="#26292f", style="high"),
        extra=["knee_sleeve_L", "wristband_R"],
        alt=dict(shoes=dict(upper="#16181d", sole="#f2ede4", accent=CYAN, collar="#16181d", style="mid"),
                 socks="#26292f", sock_h=0.11, extra=["headband", "sleeve_L"]),
    ),
}
