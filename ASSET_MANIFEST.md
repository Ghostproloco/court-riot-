# Inventario de recursos

Todos los recursos 3D, texturas y sonidos se generan con los scripts de este repositorio: no hay modelos,
imágenes ni sonidos de terceros. Las únicas piezas externas son las fuentes (con dos recortes de símbolos) y el motor.

**Desde la v0.8** los personajes parten de modelos de terceros en **dominio público (CC0)**: las muestras de
VRoid Studio publicadas por pixiv (ver la primera fila). El resto sigue siendo propio.

| Recurso | Archivo | Origen | Licencia |
|---|---|---|---|
| Bases anime de los personajes (v0.8): `Base_Male`, `Base_Female`, `HairSample_Male`, `HairSample_Female`, `AvatarSample_D`, `AvatarSample_F` (.vrm). Se usan cara, ojos, peinado y la piel del cuerpo; no se suben al repositorio | `blender/src/` (descarga con `blender/fetch_vroid.sh`, sumas en `blender/vroid.sha256`) | pixiv (VRoid Studio), opengameart.org/content/vroid-studio-cc0-models | **CC0** (dominio público) |
| KAI, NOVA, GHOST, BRICK, ROCCO desde v0.8: GLB con 40 huesos y 40 animaciones; KAI 26 148, NOVA 26 351, GHOST 26 004, BRICK 26 338, ROCCO 16 923 triángulos; reparto en `blender/vroid_cast.py` | `game/assets/characters/*.glb` | `blender/build_vroid.py <id>` (bases CC0 + ropa, esqueleto y animaciones propios) | CC0 (bases) + propia |
| Atlas de cara de cada personaje (1024 px: piel de la cara, ojos, cejas, pestañas, boca, reteñidos) | `game/assets/characters/<id>_atlas.png` | `blender/build_vroid.py` a partir de las texturas CC0 | CC0 (origen) |
| Retratos de los botones de la portada y caras de la lista de PERSONAJES (v0.9) | `game/assets/ui/mode_*.png`, `face_*.png` | `game/tools/portraits.tscn` | propia (a partir de los modelos) |
| Animaciones v0.9 (10: mate a una mano, hachazo, molino, paso europeo, bombita, fade, pase picado, pase sin mirar, 2 celebraciones); 50 en total por personaje | dentro de `game/assets/characters/*.glb` | `blender/anims.py` → `v09()` | propia |
| Animaciones v0.10 (4: alley a una mano, alley con molino, alley con hachazo, pase por la espalda); 54 en total por personaje. Triángulos tras regenerar: KAI 26 243, NOVA 26 351, GHOST 26 004, BRICK 26 114, ROCCO 16 615 | dentro de `game/assets/characters/*.glb` | `blender/anims.py` → `v10()` | propia |
| Sonidos v0.10: `slam_big`, `crowd_ooh`, `skill_on`, `pass_snap`, `spin_whoosh` | `game/assets/sfx/*.wav` | `tools/gen_sfx.py` (síntesis) | propia |
| Personajes v0.12: esqueleto de **62 huesos** (dedos completos: índice, corazón, anular, meñique y pulgar de 3 falanges), cuerpo más atlético (grosor por segmento, hombros, manos), camiseta metida, 54 animaciones. Triángulos: KAI 25 841, NOVA 26 002, GHOST 25 456, BRICK 25 706, ROCCO 16 261 | `game/assets/characters/*.glb` | `blender/build_vroid.py <id>` + `blender/anims.py` | CC0 (bases) + propia |
| Personajes v0.13: pelo de ROCCO **generado** (volumen y 33 mechones; no sale de ninguna muestra); flequillo de GHOST recortado; contorno de ojos teñido. Triángulos: KAI 25 841, NOVA 26 002, GHOST 24 637, BRICK 25 706, ROCCO 17 453 | `game/assets/characters/*.glb` | `blender/build_vroid.py` (`make_spikes`, `cut_bangs`) | CC0 (bases) + propia |
| Iconos gema, contrato y carrito (v0.13) | dibujados en código | `game/scripts/ui/glyph.gd` | propia |
| Capturas v0.13 (caras antes/después, FICHAR, TIENDA, PROGRESIÓN, partido) | `docs/media/v0.13/` | `game/tools/portraits.tscn`, `shots_v08.tscn`, `closeup.tscn` | propia |
| Capturas y vídeo v0.12 (antes/después de cerca, botón en recarga, manos, cuerpo) | `docs/media/v0.12/` | `game/tools/closeup.tscn`, `blender/render_review.py` | propia |
| Sonido v0.11: `reward` (recompensa de misión o logro) | `game/assets/sfx/reward.wav` | `tools/gen_sfx.py` (síntesis) | propia |
| Icono «medal» (v0.11) | dibujado en código | `game/scripts/ui/glyph.gd` | propia |
| Textos de misiones, logros y capítulo 2 | `game/data/missions.json`, `game/data/career.json` | escritos para COURT RIOT | propia |
| (Hasta v0.7) KAI, NOVA, GHOST, BRICK, ROCCO (malla, esqueleto de 40 huesos —30 + 10 de apoyo en hombros, codos, antebrazos, caderas y rodillas desde v0.6—, 40 animaciones —giro, pantalla, espaldas y gancho propios desde v0.3; seis regates con variante izquierda y derecha, y desequilibrio del defensor desde v0.5; amago de crossover L/R desde v0.6; alley-oop desde v0.7—; 31 300–33 100 triángulos con la ropa base desde v0.6: KAI 33 079 (v0.7), NOVA 32 010, BRICK 31 650, ROCCO 31 406, GHOST 31 306; musculatura por personaje `muscle` en `characters.py`) | `game/assets/characters/*.glb` | `blender/build_character.py` + `anims.py` | propia |
| Vestuario modular (v0.4): cuerpo + 4 ranuras × 2 variantes por personaje, mallas `<id>_<ranura>_<base\|alt>` en el mismo GLB | `game/assets/characters/*.glb`, `game/data/wardrobe.json` | `blender/build_character.py` (`characters.py` → `alt`) | propia |
| Carrera, ejercicios y talentos (datos y textos) | `game/data/career.json`, `drills.json`, `talents.json` | escritos a mano | propia |
| Imágenes de revisión de la ropa (18 poses por personaje) | `blender/review/*_ropa_alt.png` | `blender/render_review.py <id> --ropa=alt` | propia |
| Imágenes de revisión de articulaciones y plantilla (v0.6): antes/después de KAI, los 5 de frente | `blender/review/kai_detalle_antes.png`, `kai_detalle.png`, `plantilla_frente.png` | `blender/render_review.py <id> --detalle [--tag=X]`, `--views` | propia |
| Tiempos de eventos de animación | `game/assets/characters/anim_events.json` | `blender/anims.py` | propia |
| Cancha Block 7 | `game/assets/court/court_block7.glb` | `blender/build_court.py` | propia |
| (v0.15) Canchas Pier 9 y Skyline: decorado, contenedores con navieras inventadas, rótulos de neón, rascacielos, mural | `game/assets/court/court_pier9.glb`, `court_skyline.glb` | `blender/build_court.py pier9 skyline` | propia |
| (v0.15) Texturas de las canchas nuevas (pistas, hormigón, contenedores, agua, neón, grava, cristal, mural, carteles) | `game/assets/court/tex/` | `blender/textures.py pier9 skyline` (Pillow) | propia |
| (v0.15) Luz y cielo de cada cancha | `game/data/courts.json` | escrito a mano | propia |
| Posiciones y habilidades (datos) | `game/data/positions.json`, `skills.json` | escritos a mano | propia |
| Geometría de colisión | `game/data/court.json` | `blender/build_court.py` | propia |
| Texturas (asfalto, cancha, valla, red, grafiti, ventanas, carteles, balón) | `game/assets/court/tex/*.png` | `blender/textures.py` (Pillow) | propia |
| Efectos de sonido y público | `game/assets/sfx/*.wav` | `tools/gen_sfx.py` (síntesis) | propia |
| Icono | `game/assets/icon.png` | generado por script | propia |
| Fuente Anton | `game/assets/fonts/Anton-Regular.ttf` | The Anton Project Authors, github.com/googlefonts/AntonFont | SIL OFL 1.1 (`OFL-Anton.txt`) |
| Fuentes Barlow Condensed | `game/assets/fonts/BarlowCondensed-*.ttf` | The Barlow Project Authors, github.com/jpt/barlow | SIL OFL 1.1 (`OFL-Barlow.txt`) |
| Símbolos de respaldo (→ ↶ ↷ ↺ ⇄ ⇆ ▣ ○ ◎ ✓ ✗ ✸ ⋈ ↻ ⇩) | `game/assets/fonts/DejaVuSans-Bold-simbolos.ttf` | Recorte con `pyftsubset` de DejaVu Sans Bold (Bitstream Vera / DejaVu, dejavu-fonts.github.io) | Licencia libre de Bitstream Vera con cambios de DejaVu (`LICENSE-DejaVu.txt`) |
| Símbolos de respaldo (⛊ ✋ ⤓ 🔒 ⏸) | `game/assets/fonts/FreeSerif-simbolos.ttf` | Recorte con `pyftsubset` de GNU FreeFont FreeSerif (savannah.gnu.org/projects/freefont) | GPL 3 o posterior con excepción para fuentes (`LICENSE-FreeFont.txt`): incrustarla en el juego no obliga a cambiar su licencia |
| Motor | — | Godot Engine 4.8 | MIT |

Marcas, nombres y logos del juego («COURT RIOT», «BLOCK 7», «FIZZ BOMB») son inventados para este proyecto.
Los personajes de la carrera (MAMÁ RUTH, TEO «EL RELOJ», LOS GEMELOS ORTA…) también son inventados.
