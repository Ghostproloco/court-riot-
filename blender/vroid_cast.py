"""COURT RIOT · reparto anime (v0.8): de qué base CC0 de VRoid sale cada personaje y cómo se tiñe.
Las medidas de juego y la ropa siguen en characters.py; esto solo decide cara, pelo, piel y ojos.
Bases: blender/src/*.vrm (ver fetch_vroid.sh). Todo es dominio público (CC0)."""

CAST = {
    # base: male/female · hair: de qué archivo sale el pelo ("base" = el pelo de la propia base,
    # "buzz" = rapado generado sobre el cuero cabelludo) · expr: claves de forma de la cara (0..1)
    "kai": dict(base="male", hair="HairSample_Male", hair_col="#2a2230", skin="#e8b48c", iris="#7a4b26", brow="#2a2230",
                bulk=1.0, head=1.0, expr={"Fcl_MTH_Fun": 0.25, "Fcl_BRW_Fun": 0.2}),
    # (v0.13) ROCCO deja el rapado pintado (parecía un casco): mechones en punta generados, lados rapados
    "rocco": dict(base="male", hair="buzz", hair_col="#241a1c",
                  spikes=dict(n=34, gap=0.034, r=0.034, len=0.062, up=0.9, back=0.45, line=0.6, cap=0.022, seed=11), eye_white=0.88, skin="#6b4430", iris="#3b2414", brow="#16100d",
                  bulk=1.14, head=0.92, expr={"Fcl_BRW_Angry": 0.45, "Fcl_MTH_Fun": 0.15}),
    "nova": dict(base="female", hair="AvatarSample_D", eye_white=0.92, hair_col="#3a2418", skin="#a8714c", iris="#5a3414", brow="#2a1810",
                 bulk=1.0, ath=0.6, head=0.97, expr={"Fcl_MTH_Joy": 0.25, "Fcl_BRW_Joy": 0.3}),
    "ghost": dict(base="male", hair="AvatarSample_F", hair_drop=("HAIR_03",), hair_scale=1.08, bangs_cut=0.012, hair_col="#c4ccdc", skin="#b98459", iris="#5bb8d0", brow="#c8ced8",
                  bulk=1.05, head=0.95, expr={"Fcl_EYE_Angry": 0.15}),
    "brick": dict(base="male", hair="HairSample_Male", hair_col="#a24a22", skin="#f2c9a6", iris="#4f7040", brow="#7a3414",
                  bulk=1.12, ath=0.9, head=0.93, expr={"Fcl_BRW_Angry": 0.25, "Fcl_MTH_Fun": 0.2}),
    # (v0.17) VEX: cresta generada (mechones solo en una franja central) teñida de cian; MIRA: pelo largo de la
    # muestra femenina, teñido de frambuesa
    "vex": dict(base="male", hair="buzz", hair_col="#18c9d6",
                spikes=dict(n=40, gap=0.03, r=0.03, len=0.085, up=1.0, back=0.35, line=0.35, cap=0.02, width=0.032, seed=5),
                eye_white=0.9, skin="#d9a27a", iris="#2f8a90", brow="#1d2a2c",
                bulk=1.02, head=0.97, expr={"Fcl_MTH_Fun": 0.3, "Fcl_BRW_Fun": 0.1}),
    "mira": dict(base="female", hair="HairSample_Female", eye_white=0.92, hair_col="#c23a6a", skin="#f0c8a8", iris="#7a4aa0", brow="#5a2034",
                 bulk=0.98, ath=0.5, head=0.98, expr={"Fcl_MTH_Joy": 0.2, "Fcl_BRW_Joy": 0.2}),
    # (v0.24) ZURI (ICON): pelo largo de la muestra D teñido de platino, piel oscura, ojos dorados.
    # OMEN (SECRET): pelo de la muestra F teñido de negro azulado, piel clara, ojos rojos y gesto serio.
    "zuri": dict(base="female", hair="AvatarSample_D", eye_white=0.92, hair_col="#e8dcb4", skin="#6e4430", iris="#c89a2a", brow="#d8c8a0",
                 bulk=1.02, ath=0.75, head=0.97, expr={"Fcl_MTH_Fun": 0.2, "Fcl_BRW_Fun": 0.1}),
    "omen": dict(base="male", hair="AvatarSample_F", hair_drop=("HAIR_03",), hair_scale=1.06, bangs_cut=0.006, hair_col="#1a1c2a", skin="#ecd0bc", iris="#d02a3a", brow="#14141c",
                 bulk=1.0, head=0.96, expr={"Fcl_EYE_Angry": 0.25, "Fcl_BRW_Angry": 0.15}),
}
