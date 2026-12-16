# Para la próxima sesión (continuar exactamente desde aquí)

## Estado
- Rama `claude/court-riot-v0-1` del repositorio `Ghostproloco/court-riot-`. Última versión: **v0.6**
  (entrega 2, primera parte: cuerpos con codos y rodillas, esqueleto de 40 huesos, postura de bote nueva y
  amago de crossover).
- Última petición de la persona: «todo igual a Dunk Nation, el menú que te pasé, los regates… modelos bien,
  con codos, mejores regates y animaciones». Se acerca la jugabilidad con aspecto propio (no se copia su
  interfaz ni su arte). **La captura del menú no está en el contexto:** pedírsela otra vez si no la ha mandado.
- Encargo vigente:
  - entregas 1 a 6 (ver `ROADMAP.md`);
  - criterio de «completo»: control + lógica + animación + balón + defensa + sonido + prueba;
  - catálogo en `DUNK_NATION_PARITY.md`.
- Documentos que hay que mantener en cada entrega: `WORKLOG.md`, este archivo, `ROADMAP.md`,
  `DUNK_NATION_PARITY.md`, `ASSET_MANIFEST.md`, `KNOWN_ISSUES.md` y `CHANGELOG.md`.

## Cómo trabajar (comandos que funcionan en este entorno)

| Tarea | Comando |
|---|---|
| Godot | `/home/user/tools/godot` (4.8); proyecto en `game/` |
| Comprobar scripts | `godot --headless --path game res://tools/check.tscn` |
| Pruebas completas | `godot --headless --path game res://tests/tests.tscn -- --sims=12` |
| Pruebas de una versión | añadir `--solo-v04` o `--solo-v05` |
| Revisión de articulaciones | `blender/render_review.py <cid> --detalle [--tag=antes]` (codos, rodillas, manos en poses) |
| Medida del balón | `godot --headless --path game res://tools/ball_track.tscn -- --out=x.json [--detail=kai,cross,R]` |
| Personajes | `/home/user/tools/bpyenv/bin/python blender/build_character.py <cid>` |
| Hoja de revisión de regates | `blender/render_review.py <cid> --regates` |
| Capturas | `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x592x24" godot --path game --resolution 1280x592 res://tools/shots_v06.tscn -- --out=DIR [--video]` |
| Web | `tools/export_web.sh /home/user/tools/godot` → `build/web` |

- Los personajes se generan **en serie**: varios procesos a la vez escriben el mismo `anim_events.json`.
  Después hay que ejecutar `godot --headless --path game --import`.
- Las capturas tardan: con render por software, un fotograma equivale a un paso de física.
- Si una herramienta de Godot «se cuelga» sin imprimir nada, casi siempre es un **error de análisis del
  script**: Godot abre la escena sin script y no sale.

## Siguiente trabajo (en orden)
1. **Menú:** cuando la persona reenvíe la captura, comparar el flujo (qué pantallas y en qué orden) y
   acercarlo con aspecto propio. No copiar su interfaz.
2. **Resto de la entrega 2:**
   - caras y pelo de más calidad (el pelo parece un gorro en algunas vistas);
   - perfiles de movimiento por posición en las animaciones (base ágil … pívot pesado);
   - animación propia del paso atrás y de la frenada (parada y tiro).
3. Regates 9, 11, 12 y 13 del catálogo (doble crossover, cambio de ritmo, media vuelta, euro-step).
4. Revisar el caso de velocidad «por detrás → giro» de KAI (0,218 m; criterio 0,21).
5. Equilibrio: medir la distancia de los tiros tras regate (el registro `shot` no la guarda).
6. Probar en un móvil real (no se ha hecho nunca): rueda, indicador, tamaños, modelos nuevos y rendimiento.
7. Entrega 3: tiros, mates, pases y habilidades.

## Entrega
- Web v0.6: ver «Publicación» abajo.
- Commit del juego: rama `claude/court-riot-v0-1`. Los `blender/out/*.blend1` (copias de seguridad de
  Blender) no se suben.

## Publicación
- Web v0.6 publicada como artefacto privado de la persona: versión **1797428452-0982**
  (https://claude.ai/artifact/6XsiUyESGnd3NmvYjky5GQ). En la próxima publicación solo cambian `index.html` e
  `index.data.js` si no cambia el motor (copiarlos a `scratchpad/pub/` y llamar antes a `list_files`).
- También en la rama `claude/web` del mismo repositorio (commit 5f99bf1).
- Juego: commit bfb89b7 y siguientes en `claude/court-riot-v0-1`.
