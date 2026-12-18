"""COURT RIOT · reparto anime (v0.8): de qué base CC0 de VRoid sale cada personaje y cómo se tiñe.
Las medidas de juego y la ropa siguen en characters.py; esto solo decide cara, pelo, piel y ojos.
Bases: blender/src/*.vrm (ver fetch_vroid.sh). Todo es dominio público (CC0)."""

CAST = {
    # base: male/female · hair: de qué archivo sale el pelo ("base" = el pelo de la propia base,
    # "buzz" = rapado generado sobre el cuero cabelludo) · expr: claves de forma de la cara (0..1)
    "kai": dict(base="male", hair="HairSample_Male", hair_col="#2a2230", skin="#e8b48c", iris="#7a4b26", brow="#2a2230",
                bulk=1.0, head=1.0, expr={"Fcl_MTH_Fun": 0.25, "Fcl_BRW_Fun": 0.2},
                # (Reborn) base ágil: fibroso, hombros algo más anchos, brazos y piernas con músculo marcado
                girth={"UpperArm": 1.14, "LowerArm": 1.07, "UpperLeg": 1.07, "LowerLeg": 1.06, "Neck": 1.06},
                torso_w=1.05, shoulder_dx=0.03,
                face=dict(eyes=1.0, tilt=3, jaw=0.97, chin=0.05, cheek=1.0)),
    # (v0.13) ROCCO deja el rapado pintado (parecía un casco): mechones en punta generados, lados rapados
    "rocco": dict(base="male", hair="buzz", hair_col="#241a1c",
                  spikes=dict(n=34, gap=0.034, r=0.034, len=0.062, up=0.9, back=0.45, line=0.6, cap=0.022, seed=11), eye_white=0.88, skin="#6b4430", iris="#3b2414", brow="#16100d",
                  bulk=1.14, head=0.92, expr={"Fcl_BRW_Angry": 0.45, "Fcl_MTH_Fun": 0.15},
                  # (Reborn) pívot: espalda ancha en V, cuello y brazos fuertes, manos grandes
                  girth={"UpperArm": 1.3, "LowerArm": 1.16, "UpperLeg": 1.16, "LowerLeg": 1.1, "Neck": 1.3},
                  torso_w=1.15, torso_d=1.05, shoulder_dx=0.042, hand_k=1.12,
                  prop=dict(upper=0.162, fore=0.132, thigh=0.245),
                face=dict(eyes=0.8, tilt=-4, jaw=1.24, chin=0.22, brow=-0.08, cheek=1.1)),
    "nova": dict(base="female", hair="AvatarSample_D", eye_white=0.92, hair_col="#3a2418", skin="#a8714c", iris="#5a3414", brow="#2a1810",
                 bulk=1.0, ath=0.6, head=0.97, expr={"Fcl_MTH_Joy": 0.25, "Fcl_BRW_Joy": 0.3},
                 # (Reborn) escolta: atlética y ligera, hombros y piernas de saltadora
                 girth={"UpperArm": 1.06, "LowerArm": 1.03, "UpperLeg": 1.07, "LowerLeg": 1.05}, shoulder_dx=0.02,
                face=dict(eyes=1.1, tilt=5, jaw=0.9, chin=-0.04, brow=0.05, cheek=0.97)),
    "ghost": dict(base="male", hair="AvatarSample_F", hair_drop=("HAIR_03",), hair_scale=1.08, bangs_cut=0.012, hair_col="#c4ccdc", skin="#b98459", iris="#5bb8d0", brow="#c8ced8",
                  bulk=1.05, head=0.95, expr={"Fcl_EYE_Angry": 0.15},
                  # (Reborn) alero largo: brazos y muslos algo más largos (envergadura de alero), fibroso
                  girth={"UpperArm": 1.12, "LowerArm": 1.06, "UpperLeg": 1.07, "LowerLeg": 1.05, "Neck": 1.05},
                  torso_w=1.04, shoulder_dx=0.03, prop=dict(upper=0.170, fore=0.140, thigh=0.250),
                face=dict(eyes=0.86, tilt=11, jaw=1.0, chin=0.14, brow=-0.06, cheek=0.95)),
    "brick": dict(base="male", hair="HairSample_Male", hair_col="#a24a22", skin="#f2c9a6", iris="#4f7040", brow="#7a3414",
                  bulk=1.12, ath=0.9, head=0.93, expr={"Fcl_BRW_Angry": 0.25, "Fcl_MTH_Fun": 0.2},
                  # (Reborn) ala-pívot de potencia: tronco ancho y profundo, cuello y brazos gruesos, manos grandes
                  girth={"UpperArm": 1.26, "LowerArm": 1.14, "UpperLeg": 1.14, "LowerLeg": 1.09, "Neck": 1.22},
                  torso_w=1.12, torso_d=1.06, shoulder_dx=0.04, hand_k=1.1,
                face=dict(eyes=0.82, tilt=-3, jaw=1.2, chin=0.16, brow=-0.06, cheek=1.08)),
    # (v0.17) VEX: cresta generada (mechones solo en una franja central) teñida de cian; MIRA: pelo largo de la
    # muestra femenina, teñido de frambuesa
    "vex": dict(base="male", hair="buzz", hair_col="#18c9d6",
                spikes=dict(n=40, gap=0.03, r=0.03, len=0.085, up=1.0, back=0.35, line=0.35, cap=0.02, width=0.032, seed=5),
                eye_white=0.9, skin="#d9a27a", iris="#2f8a90", brow="#1d2a2c",
                bulk=1.02, head=0.97, expr={"Fcl_MTH_Fun": 0.3, "Fcl_BRW_Fun": 0.1},
                # (Reborn) base showman: ligero y elástico
                girth={"UpperArm": 1.1, "LowerArm": 1.05, "UpperLeg": 1.06, "LowerLeg": 1.05}, torso_w=1.03, shoulder_dx=0.026,
                face=dict(eyes=1.0, tilt=8, jaw=0.94, chin=0.08, brow=0.05, cheek=1.0)),
    "mira": dict(base="female", hair="HairSample_Female", eye_white=0.92, hair_col="#c23a6a", skin="#f0c8a8", iris="#7a4aa0", brow="#5a2034",
                 bulk=0.98, ath=0.5, head=0.98, expr={"Fcl_MTH_Joy": 0.2, "Fcl_BRW_Joy": 0.2},
                 # (Reborn) alero tirador: esbelta pero con piernas de deportista
                 girth={"UpperArm": 1.06, "LowerArm": 1.03, "UpperLeg": 1.07, "LowerLeg": 1.05}, shoulder_dx=0.02,
                face=dict(eyes=1.12, tilt=-2, jaw=0.9, chin=-0.03, brow=0.04, cheek=0.97)),
    # (v0.24) ZURI (ICON): pelo largo de la muestra D teñido de platino, piel oscura, ojos dorados.
    # OMEN (SECRET): pelo de la muestra F teñido de negro azulado, piel clara, ojos rojos y gesto serio.
    "zuri": dict(base="female", hair="buzz", eye_white=0.92,
                 # (Reborn) rastas cortas generadas, peinadas hacia atrás (antes, la melena de la muestra D con la
                 # cinta parecía un casco)
                 spikes=dict(n=60, gap=0.025, r=0.022, len=0.15, up=-0.15, back=1.5, line=0.3, cap=0.02, seed=21), hair_col="#e8dcb4", skin="#6e4430", iris="#c89a2a", brow="#d8c8a0",
                 bulk=1.02, ath=0.75, head=0.97, expr={"Fcl_MTH_Fun": 0.2, "Fcl_BRW_Fun": 0.1},
                 # (Reborn) ICON acróbata: la más atlética de las chicas, brazos y muslos algo más largos
                 girth={"UpperArm": 1.1, "LowerArm": 1.05, "UpperLeg": 1.08, "LowerLeg": 1.06}, torso_w=1.03,
                 shoulder_dx=0.024, prop=dict(upper=0.168, fore=0.138, thigh=0.250),
                face=dict(eyes=0.9, tilt=9, jaw=1.04, chin=0.1, brow=-0.04, cheek=1.06)),
    "omen": dict(base="male", hair="AvatarSample_F", hair_drop=("HAIR_03",), hair_scale=1.06, bangs_cut=0.006, hair_col="#1a1c2a", skin="#ecd0bc", iris="#d02a3a", brow="#14141c",
                 bulk=1.0, head=0.96, expr={"Fcl_EYE_Angry": 0.25, "Fcl_BRW_Angry": 0.15},
                 # (Reborn) escolta SECRET: fibroso, hombros marcados
                 girth={"UpperArm": 1.12, "LowerArm": 1.06, "UpperLeg": 1.07, "LowerLeg": 1.05, "Neck": 1.05},
                 torso_w=1.05, shoulder_dx=0.03,
                face=dict(eyes=0.84, tilt=13, jaw=1.04, chin=0.16, brow=-0.08, cheek=0.95)),
}
