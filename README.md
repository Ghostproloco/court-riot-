# COURT RIOT (nombre provisional)

Baloncesto callejero 3 contra 3 en 3D, pensado para móvil en horizontal. Cancha propia («Block 7») al
atardecer, personajes propios (KAI, ROCCO, NOVA; después BRICK, GHOST y VEX) y reglas arcade propias.
No usa jugadores reales, marcas deportivas ni material de otros juegos.

- Motor: **Godot 4.8 estable** (GDScript, renderizador *Compatibility*, válido para Android y web).
- Recursos 3D: **scripts de Python para Blender 5.3** → GLB. Nada está hecho a mano en un editor: todo se
  puede regenerar.
- Sonido: sintetizado con Python (`tools/gen_sfx.py`).
- Fuentes: Anton y Barlow Condensed (licencia OFL, ver `ASSET_MANIFEST.md`).

## Estado (v0.1, Hitos 1 y 2)

| | Estado |
|---|---|
| Menú (Jugar, Entrenamiento, Personajes, Personalización, Perfil, Ajustes) | implementado; probado con capturas en Linux |
| Partido 3x3 contra la IA con reglas completas | implementado; probado con simulaciones automáticas |
| Controles táctiles | implementados; **no probados en un móvil real** |
| Teclado y mando | implementados; teclado sin probar a mano (solo hay pruebas automáticas) |
| Exportación Android (APK) | **bloqueada**: no hay SDK de Android en este entorno (ver `KNOWN_ISSUES.md`) |
| Exportación web | hecha; probada en Chromium de escritorio y con pantalla de móvil simulada (táctil). **Sin probar en Safari de iPhone** |
| Personalización, más personajes, online | pendientes (Hitos 4 y 5) |

## Cómo ejecutarlo

1. Instala Godot 4.8 estable (gratis, https://godotengine.org).
2. Abre `game/project.godot` en el editor y pulsa ▶ (o `godot --path game`).
3. Opciones de línea de comandos: `godot --path game -- --quickmatch` (partido directo) o `-- --training`.

### Controles

- **Táctil:** joystick a la izquierda (flotante o fijo); a la derecha TIRAR (mantén y suelta), PASAR, botón de
  acción contextual (REGATE / ROBAR / TAPÓN / REBOTE) y SPRINT. Pausa arriba a la derecha.
- **Teclado:** WASD o flechas · Espacio/J tirar · K pasar (en defensa: cambiar de jugador) · L acción ·
  Shift sprint · Q cambiar de jugador · Esc/P pausa.
- **Mando:** stick izquierdo · A tirar · B pasar · X acción · RB sprint · LB cambiar · Start pausa.

### Versión web

```
tools/export_web.sh /ruta/a/godot     # -> build/web (necesita las plantillas de exportación de Godot 4.8)
cd build/web && python3 -m http.server 8000   # y abre http://localhost:8000
```

El paquete del juego va en `index.data.js` (base64) en lugar de `index.pck`, porque el visor de artefactos de
Claude no sirve archivos `.pck`. El motor lo recibe con `engine.preloadFile()`.

## Pruebas

```
godot --headless --path game res://tests/tests.tscn                # reglas, guardado, física, 6 partidos simulados, determinismo
godot --headless --path game res://tests/tests.tscn -- --sims=30   # más partidos
godot --headless --path game res://tools/check.tscn                # comprueba que todos los scripts compilan
```

Los partidos simulados juegan IA contra IA sin gráficos y comprueban: que el partido termina, que nunca hay dos
poseedores del balón, que el balón no se queda atascado, que cada canasta se cuenta una sola vez, que los
puntos de los jugadores cuadran con el marcador y que la misma semilla da el mismo partido.

## Regenerar recursos

Necesita Blender 5.x como módulo de Python (`pip install bpy`, Python 3.13) y Pillow.

```
python blender/textures.py              # texturas de la cancha
python blender/build_court.py           # cancha  -> game/assets/court/court_block7.glb + game/data/court.json
python blender/build_character.py       # KAI, ROCCO y NOVA -> game/assets/characters/*.glb + anim_events.json
python blender/render_review.py kai     # imágenes de revisión en blender/review/
python tools/gen_sfx.py                 # sonidos -> game/assets/sfx/
```

## Estructura

```
blender/        generadores de Blender (personajes, animaciones, cancha, texturas, revisión)
tools/          generador de sonidos
game/           proyecto de Godot
  data/         personajes, reglas y geometría de la cancha (JSON)
  scripts/      core (guardado, entradas, rng), data, match (reglas, cancha, partido), ball, player, ai,
                camera, ui (HUD, menú, controles táctiles), audio, app
  tests/        pruebas automáticas
  tools/        utilidades de revisión (comprobar scripts, capturas)
docs/           GAMEPLAY.md: modelo de tiro, robos, tapones y reglas
```

Más información: `ROADMAP.md`, `ART_BIBLE.md`, `ASSET_MANIFEST.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md`.
