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
        height=1.84, head=1.0, neck=0.95, limb=0.92, hand=1.12, shoe=1.0,
        hip=0.145, waist=0.122, chest=0.158, shoulder=0.198, chest_f=0.105, butt=0.10,
        skin="#c48a5f", hair_col="#1b1410", lip="#9a5f45", iris="#5b3a1e",
        hair="kai_spikes", brows=dict(tilt=6, arch=0.004, thick=0.0042),
        mouth="smirk", nose=1.0, ears=1.0,
        jersey_number="3", socks=WARM_WHITE,
        shoes=dict(upper="#f2ede4", sole="#ffffff", accent=CYAN, collar="#26292f", style="low"),
        extra=["wristband_R"],
    ),
    "rocco": dict(
        name="ROCCO", role="Pívot",
        height=2.06, head=1.0, neck=1.3, limb=1.15, hand=1.22, shoe=1.15,
        hip=0.17, waist=0.16, chest=0.2, shoulder=0.255, chest_f=0.135, butt=0.12,
        skin="#5b3926", hair_col="#120c09", lip="#3e2419", iris="#2b1a10",
        hair="rocco_buzz_beard", brows=dict(tilt=-4, arch=0.002, thick=0.0058),
        mouth="flat", nose=1.25, ears=1.05,
        jersey_number="44", socks="#26292f",
        shoes=dict(upper="#26292f", sole="#f2ede4", accent=ORANGE, collar="#26292f", style="high"),
        extra=["knee_sleeve_L"],
    ),
    "nova": dict(
        name="NOVA", role="Escolta",
        height=1.80, head=1.0, neck=0.85, limb=0.88, hand=1.06, shoe=0.95,
        hip=0.155, waist=0.112, chest=0.148, shoulder=0.178, chest_f=0.118, butt=0.11,
        skin="#8a5536", hair_col="#20140e", lip="#6e3a2a", iris="#3a2414",
        hair="nova_puff", brows=dict(tilt=10, arch=0.006, thick=0.0038),
        mouth="smile", nose=0.9, ears=0.92,
        jersey_number="11", socks=WARM_WHITE,
        shoes=dict(upper=CYAN, sole="#ffffff", accent=WARM_WHITE, collar="#14a9b8", style="mid"),
        extra=["headband", "earrings"],
    ),
}
