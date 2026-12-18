# COURT RIOT (nombre provisional)

Baloncesto callejero 3 contra 3 en 3D, pensado para móvil en horizontal. Cancha propia («Block 7») al
atardecer, personajes propios (KAI, NOVA, GHOST, BRICK, ROCCO, VEX, MIRA, ZURI y OMEN)
y reglas arcade propias. Controlas **a un solo personaje** todo el partido, con habilidades equipables.
No usa jugadores reales, marcas deportivas ni material de otros juegos.

- Motor: **Godot 4.8 estable** (GDScript, renderizador *Compatibility*, válido para Android y web).
- Recursos 3D: **scripts de Python para Blender 5.3** → GLB. Nada está hecho a mano en un editor: todo se
  puede regenerar.
- Sonido: sintetizado con Python (`tools/gen_sfx.py`).
- Fuentes: Anton y Barlow Condensed (licencia OFL, ver `ASSET_MANIFEST.md`).

## Estado (v0.24)

Todo lo que sigue está **probado solo en Linux** (pruebas automáticas, simulaciones, capturas con render por
software y Chromium de escritorio con toques emulados). **Nada se ha probado en un iPhone ni en un Android real.**

| | Estado |
|---|---|
| Partido 1v1, 2v2 y 3v3 contra la IA (reglas propias, posesión, sacar el balón, fueras, prórroga) | implementado · pruebas y simulaciones |
| 9 personajes: KAI, NOVA, GHOST, BRICK, ROCCO, VEX, MIRA, ZURI (ICON) y OMEN (SECRET, con retos) | implementado · modelos de Blender con bases CC0 de VRoid |
| 6 canchas: BLOCK 7, PIER 9, SKYLINE, UNDERPASS, GREEN PARK y SUNSET BEACH (mismas medidas) | implementado · capturas |
| 10 regates (7 de base y 3 variantes con habilidad), mates, bandejas, ganchos, alley-oops, pases especiales | implementado · pruebas y capturas |
| IA: marcas, ayudas, cortes, bloqueo y continuación, energía, órdenes del jugador (PANTALLA, CORTE, ABRIR) | implementado · pruebas y equilibrio (`tools/balance.tscn`) |
| Modos offline: partido rápido, STORY MODE (8 × 5), KING OF THE COURT, RIOT CUP, STREET LEAGUE, LAST SHOT, eventos, RIVAL NIGHT, TRIPLE CONTEST, DUNK BATTLE, SURVIVAL, DRAFT, STREET LAB, CUSTOM MATCH, entrenamiento | implementado · pruebas y el «mono» (toques al azar) |
| Economía gratuita (monedas, gemas, fichajes, estrellas, inventario, RIOT PASS gratis, misiones y logros) | implementado · sin dinero real |
| Repeticiones de mates, celebraciones, música propia, perfil con historial | implementado · la música no la ha escuchado nadie |
| Web (con barra de carga real) | probada en Chromium de escritorio; **sin probar en Safari de iPhone** |
| APK de Android | **bloqueado** (el SDK no se puede descargar en este entorno) |
| Online, rankings, clubes | **no existe** (ver `docs/ONLINE.md`: requisitos y costes, nada activado) |

Detalle por versión en `CHANGELOG.md` y estado por punto del encargo en `DESARROLLO.md`.

## Cómo ejecutarlo

1. Instala Godot 4.8 estable (gratis, https://godotengine.org).
2. Abre `game/project.godot` en el editor y pulsa ▶ (o `godot --path game`).
3. Opciones de línea de comandos: `godot --path game -- --quickmatch` (partido directo) o `-- --training`.
4. Herramientas de revisión (no forman parte del juego): `res://tools/look.tscn` (capturas de cámara y luz y medida
   del encuadre), `res://tools/bench.tscn` (rendimiento), `res://tools/screen_lab.tscn` (efecto de la pantalla,
   con `--visual` para verlo desde arriba), `res://tools/shots_v04.tscn` (capturas de vestuario, carrera y
   ejercicios) y `node tools/web_controls_test.js` (controles en la web).

### Controles

Cuatro botones fijos cuya función cambia con la situación (el botón parpadea al cambiar):

| | Botón grande | Botón 2 | Botón 3 | Botón 4 |
|---|---|---|---|---|
| Con balón | TIRAR (toque = finta) / BANDEJA / MATE / GANCHO | PASAR | REGATE / GIRO / ESPALDAS | SPRINT |
| Sin balón en ataque | PEDIR | PANTALLA | CORTE | SPRINT |
| En defensa | TAPÓN | DEFENSA (mantener) | ROBAR | SPRINT |

- **Táctil:** joystick a la izquierda (flotante o fijo), botones a la derecha, pausa arriba a la derecha.
- **Teclado:** WASD o flechas · Espacio/J botón grande · K botón 2 · L botón 3 · Shift sprint · Esc/P pausa
  (Q cambia de jugador solo en el modo de control de equipo).
- **Mando:** stick izquierdo · A · B · X · RB sprint · Start pausa.

### Versión web

```
tools/export_web.sh /ruta/a/godot     # -> build/web (necesita las plantillas de exportación de Godot 4.8)
cd build/web && python3 -m http.server 8000   # y abre http://localhost:8000
```

El paquete del juego va en `index.data.js` (base64) en lugar de `index.pck`, porque el visor de artefactos de
Claude no sirve archivos `.pck`. El motor lo recibe con `engine.preloadFile()`.

## Pruebas

```
godot --headless --path game res://tests/tests.tscn                # ~310 comprobaciones: reglas, guardado, física, partidos, control, habilidades, vestuario, carrera, ejercicios...
godot --headless --path game res://tests/tests.tscn -- --solo-v04  # solo las de la v0.4
godot --headless --path game res://tests/tests.tscn -- --solo-v05  # solo las de la v0.5 y v0.6 (regates)
godot --headless --path game res://tests/tests.tscn -- --solo-v07  # solo las de la v0.7 (arco, alley-oop)
godot --headless --path game res://tools/ball_track.tscn           # balón dibujado en cada regate: velocidad, saltos, tronco
godot --headless --path game res://tests/tests.tscn -- --sims=30   # más partidos
godot --headless --path game res://tools/check.tscn                # comprueba que todos los scripts compilan
```

Los partidos simulados juegan IA contra IA sin gráficos y comprueban: que el partido termina, que nunca hay dos
poseedores del balón, que el balón no se queda atascado, que cada canasta se cuenta una sola vez, que los
puntos de los jugadores cuadran con el marcador y que la misma semilla da el mismo partido.

## Regenerar recursos

Necesita Blender 5.x como módulo de Python (`pip install bpy`, Python 3.13) y Pillow.

```
python blender/textures.py [block7 pier9 skyline]     # texturas de las canchas (sin nombres: todas)
python blender/build_court.py [block7 pier9 skyline]  # canchas -> game/assets/court/court_<id>.glb (+ court.json desde block7)
python blender/build_character.py       # KAI, ROCCO, NOVA, GHOST y BRICK -> game/assets/characters/*.glb (+ ghost brick para solo esos)
python blender/render_review.py kai     # imágenes de revisión en blender/review/
python blender/render_review.py kai --ropa=alt   # ropa alternativa en 18 poses (también --ropa=base)
python tools/gen_sfx.py                 # sonidos -> game/assets/sfx/
```

## Estructura

```
blender/        generadores de Blender (personajes, animaciones, cancha, texturas, revisión)
tools/          generador de sonidos
game/           proyecto de Godot
  data/         personajes, posiciones, habilidades, reglas y geometría de la cancha (JSON)
  scripts/      core (guardado, entradas, rng), data, match (reglas, cancha, partido), ball, player, ai,
                camera, ui (HUD, menú, controles táctiles), audio, app
  tests/        pruebas automáticas
  tools/        utilidades de revisión (comprobar scripts, capturas)
docs/           DRIBBLES.md: regates (control, datos, defensa, balón y su medida) · GAMEPLAY.md: control, posiciones, habilidades, modelo de tiro, robos, tapones y reglas
```

Más información: `DUNK_NATION_PARITY.md` (comparación con la referencia), `ROADMAP.md`, `ART_BIBLE.md`, `ASSET_MANIFEST.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md`.
