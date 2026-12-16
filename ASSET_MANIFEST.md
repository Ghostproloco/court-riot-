# Inventario de recursos

Todos los recursos 3D, texturas y sonidos se generan con los scripts de este repositorio: no hay modelos,
imágenes ni sonidos de terceros. Las únicas piezas externas son las fuentes y el motor.

| Recurso | Archivo | Origen | Licencia |
|---|---|---|---|
| KAI, NOVA, GHOST, BRICK, ROCCO (malla, esqueleto, 27 animaciones —giro, pantalla, espaldas y gancho propios desde v0.3—; ~26 000–27 600 triángulos) | `game/assets/characters/*.glb` | `blender/build_character.py` + `anims.py` | propia |
| Tiempos de eventos de animación | `game/assets/characters/anim_events.json` | `blender/anims.py` | propia |
| Cancha Block 7 | `game/assets/court/court_block7.glb` | `blender/build_court.py` | propia |
| Posiciones y habilidades (datos) | `game/data/positions.json`, `skills.json` | escritos a mano | propia |
| Geometría de colisión | `game/data/court.json` | `blender/build_court.py` | propia |
| Texturas (asfalto, cancha, valla, red, grafiti, ventanas, carteles, balón) | `game/assets/court/tex/*.png` | `blender/textures.py` (Pillow) | propia |
| Efectos de sonido y público | `game/assets/sfx/*.wav` | `tools/gen_sfx.py` (síntesis) | propia |
| Icono | `game/assets/icon.png` | generado por script | propia |
| Fuente Anton | `game/assets/fonts/Anton-Regular.ttf` | The Anton Project Authors, github.com/googlefonts/AntonFont | SIL OFL 1.1 (`OFL-Anton.txt`) |
| Fuentes Barlow Condensed | `game/assets/fonts/BarlowCondensed-*.ttf` | The Barlow Project Authors, github.com/jpt/barlow | SIL OFL 1.1 (`OFL-Barlow.txt`) |
| Motor | — | Godot Engine 4.8 | MIT |

Marcas, nombres y logos del juego («COURT RIOT», «BLOCK 7», «FIZZ BOMB») son inventados para este proyecto.
