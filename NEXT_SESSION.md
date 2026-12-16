# Para la próxima sesión (continuar exactamente desde aquí)

## Estado
- Rama `claude/court-riot-v0-1` del repositorio `Ghostproloco/court-riot-`. Última versión: **v0.5**
  (entrega 1 del encargo «streetball completo»: seis regates).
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
| Medida del balón | `godot --headless --path game res://tools/ball_track.tscn -- --out=x.json [--detail=kai,cross,R]` |
| Personajes | `/home/user/tools/bpyenv/bin/python blender/build_character.py <cid>` |
| Hoja de revisión de regates | `blender/render_review.py <cid> --regates` |
| Capturas | `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x592x24" godot --path game --resolution 1280x592 res://tools/shots_v05.tscn -- --out=DIR [--video]` |
| Web | `tools/export_web.sh /home/user/tools/godot` → `build/web` |

- Los personajes se generan **en serie**: varios procesos a la vez escriben el mismo `anim_events.json`.
  Después hay que ejecutar `godot --headless --path game --import`.
- Las capturas tardan: con render por software, un fotograma equivale a un paso de física.
- Si una herramienta de Godot «se cuelga» sin imprimir nada, casi siempre es un **error de análisis del
  script**: Godot abre la escena sin script y no sale.

## Siguiente trabajo (en orden)
1. **Entrega 2:** personaje de referencia en Blender.
   - KAI, con vistas de frente, perfil, espalda, primer plano, poses y cámara de partido.
   - Mejor malla, cara, manos y ropa. Entregar .blend, scripts, exportaciones y materiales.
   - Después, aplicarlo a los 5 personajes y crear el rig con perfiles por posición (base ágil … pívot pesado).
   - Volver a pasar `ball_track` y `render_review --regates` tras cambiar el esqueleto.
2. Pendientes de regates:
   - animación propia del paso atrás y de la frenada (parada y tiro);
   - regates 9-13 del catálogo;
   - revisar el caso de velocidad «por detrás → giro» de KAI.
3. Equilibrio:
   - medir la distancia de los tiros tras regate (el registro `shot` no la guarda);
   - revisar el 48 % de acierto tras regate.
4. Probar en un móvil real (no se ha hecho nunca): rueda, indicador, tamaños y rendimiento.

## Entrega
- Web v0.5 publicada como artefacto privado de la persona (versión 1797407330-4a5d; en la próxima
  publicación solo cambian `index.html` e `index.data.js` si no cambia el motor). También está en la rama
  `claude/web` del mismo repositorio (commit 576a153).
- Commit del juego: 94d60c9 y siguientes, en `claude/court-riot-v0-1`.
