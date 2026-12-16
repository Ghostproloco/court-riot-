# Inventario de recursos

Todos los recursos 3D, texturas y sonidos se generan con los scripts de este repositorio: no hay modelos,
imágenes ni sonidos de terceros. Las únicas piezas externas son las fuentes (con dos recortes de símbolos) y el motor.

| Recurso | Archivo | Origen | Licencia |
|---|---|---|---|
| KAI, NOVA, GHOST, BRICK, ROCCO (malla, esqueleto de 40 huesos —30 + 10 de apoyo en hombros, codos, antebrazos, caderas y rodillas desde v0.6—, 40 animaciones —giro, pantalla, espaldas y gancho propios desde v0.3; seis regates con variante izquierda y derecha, y desequilibrio del defensor desde v0.5; amago de crossover L/R desde v0.6; alley-oop desde v0.7—; 31 300–33 100 triángulos con la ropa base desde v0.6: KAI 33 079 (v0.7), NOVA 32 010, BRICK 31 650, ROCCO 31 406, GHOST 31 306; musculatura por personaje `muscle` en `characters.py`) | `game/assets/characters/*.glb` | `blender/build_character.py` + `anims.py` | propia |
| Vestuario modular (v0.4): cuerpo + 4 ranuras × 2 variantes por personaje, mallas `<id>_<ranura>_<base\|alt>` en el mismo GLB | `game/assets/characters/*.glb`, `game/data/wardrobe.json` | `blender/build_character.py` (`characters.py` → `alt`) | propia |
| Carrera, ejercicios y talentos (datos y textos) | `game/data/career.json`, `drills.json`, `talents.json` | escritos a mano | propia |
| Imágenes de revisión de la ropa (18 poses por personaje) | `blender/review/*_ropa_alt.png` | `blender/render_review.py <id> --ropa=alt` | propia |
| Imágenes de revisión de articulaciones y plantilla (v0.6): antes/después de KAI, los 5 de frente | `blender/review/kai_detalle_antes.png`, `kai_detalle.png`, `plantilla_frente.png` | `blender/render_review.py <id> --detalle [--tag=X]`, `--views` | propia |
| Tiempos de eventos de animación | `game/assets/characters/anim_events.json` | `blender/anims.py` | propia |
| Cancha Block 7 | `game/assets/court/court_block7.glb` | `blender/build_court.py` | propia |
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
