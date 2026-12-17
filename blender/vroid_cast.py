"""COURT RIOT · reparto anime (v0.8): de qué base CC0 de VRoid sale cada personaje y cómo se tiñe.
Las medidas de juego y la ropa siguen en characters.py; esto solo decide cara, pelo, piel y ojos.
Bases: blender/src/*.vrm (ver fetch_vroid.sh). Todo es dominio público (CC0)."""

CAST = {
    # base: male/female · hair: de qué archivo sale el pelo ("base" = el pelo de la propia base,
    # "buzz" = rapado generado sobre el cuero cabelludo) · expr: claves de forma de la cara (0..1)
    "kai": dict(base="male", hair="HairSample_Male", hair_col="#2a2230", skin="#e8b48c", iris="#7a4b26", brow="#2a2230",
                bulk=1.0, head=1.0, expr={"Fcl_MTH_Fun": 0.25, "Fcl_BRW_Fun": 0.2}),
    "rocco": dict(base="male", hair="buzz", hair_col="#16100d", skin="#6b4430", iris="#3b2414", brow="#16100d",
                  bulk=1.14, head=0.92, expr={"Fcl_BRW_Angry": 0.45, "Fcl_EYE_Angry": 0.2}),
    "nova": dict(base="female", hair="AvatarSample_D", hair_col="#3a2418", skin="#a8714c", iris="#5a3414", brow="#2a1810",
                 bulk=1.0, ath=0.6, head=0.97, expr={"Fcl_MTH_Joy": 0.25, "Fcl_BRW_Joy": 0.3}),
    "ghost": dict(base="male", hair="AvatarSample_F", hair_drop=("HAIR_03",), hair_scale=1.08, hair_col="#e4e8f0", skin="#b98459", iris="#5bb8d0", brow="#c8ced8",
                  bulk=1.05, head=0.95, expr={"Fcl_EYE_Angry": 0.15}),
    "brick": dict(base="male", hair="HairSample_Male", hair_col="#a24a22", skin="#f2c9a6", iris="#4f7040", brow="#7a3414",
                  bulk=1.12, ath=0.9, head=0.93, expr={"Fcl_BRW_Angry": 0.25, "Fcl_MTH_Fun": 0.2}),
}
