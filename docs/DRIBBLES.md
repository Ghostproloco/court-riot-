# Regates (v0.5 · entrega 1; amago de crossover en v0.6)

Datos: `game/data/dribbles.json`. Lógica: `game/scripts/player/player.gd` (`pick_dribble`, `begin_dribble`,
`_dribble`, `drib_cost`), defensa en `game/scripts/match/match.gd` (`on_drib_cut`, `try_steal`) y
`game/scripts/ai/team_ai.gd` (`_defend`, `_read_delay_for`, `_pick_dribble`). Animación: `blender/anims.py`
(`dribbles()`). Balón dibujado: `game/scripts/player/player_visual.gd` (`_drib_ball`, `ball_visual`).
Pruebas: `game/tests/tests_v05.gd`. Medida del balón: `game/tools/ball_track.gd`.

Procedencia: **decisión propia**. La referencia (Dunk Nation 3X3) tiene un botón de cambio de mano
(confirmado en guías, ver `DUNK_NATION_PARITY.md`), pero **no he encontrado** cómo elige entre varios
regates. Dos búsquedas en la web no lo aclararon y las páginas que pasó la persona no cargan desde este
entorno (el DNS está bloqueado). Por eso el control que sigue es un diseño propio: no copia ningún esquema
concreto.

## Control: REGATE + dirección del joystick

- **Un solo botón** (REGATE), sin botón por movimiento. El regate sale de la dirección del joystick **en el
  momento de pulsar**.
- **Marco de referencia.** Las direcciones se miden respecto al jugador **mirando al aro**: 0° = hacia el aro
  y ángulos positivos hacia la **mano libre** (la que no bota). Como la cámara mira siempre al aro, «arriba»
  en el joystick es casi siempre «hacia el aro».
- **Sectores** (anchos, de 40° a 80°; nada de gestos finos):

| Sector | Regate | En palabras |
|---|---|---|
| −30°…30° | ⏸ Hesitación | hacia el aro |
| 30°…70° | ↻ Por detrás | en diagonal hacia el aro y la mano libre |
| 70°…115° | ⇄ Crossover | hacia la mano libre |
| 115°…155° | ⋈ Entre las piernas | en diagonal hacia atrás, del lado de la mano libre |
| 155°…205° | ⇩ Retroceso | alejándote del aro |
| 205°…250° | ↺ Giro | en diagonal hacia atrás, del lado de la mano del balón |
| 250°…330° | ⇆ Amago de crossover (v0.6) | hacia el lado de la mano del balón (o en diagonal hacia el aro de ese lado) |

- **Sin joystick** (menos de 0,35): sale el **regate firma** de la posición. Es la alternativa accesible: se
  puede jugar con un solo dedo. Base ⇄, escolta ⋈, alero ↺, ala-pívot ⏸, pívot ↺.
- **Movimiento no permitido para la posición:** sale el más parecido que sí tenga (tabla `fallback`).
- **Restricciones por posición:**
  - El base tiene los 7.
  - El escolta, todos menos el giro.
  - El alero, todos menos «por detrás».
  - El amago (v0.6) es de base, escolta y alero. Si no lo tienes, en su sector sale el giro (y si tampoco,
    el más parecido).
  - El ala-pívot y el pívot: crossover, hesitación, giro y retroceso.
- **Restricciones por habilidad:** la habilidad **Manos rápidas** (`x_manos`, pasiva; alero, ala-pívot y pívot)
  desbloquea entre las piernas y por detrás, y abarata los regates (×0,95 / 0,90 / 0,85 por nivel).
- **Espaldas:** cerca de la zona, el pívot y el ala-pívot sacan ESPALDAS con el joystick suelto; si mueven el
  joystick, sale el regate.
- **Indicador discreto:** bajo el botón REGATE se ve, en pequeño, el regate que saldría ahora (icono y
  nombre, o «SIN ENERGÍA»).
- **Rueda de regates:** iconos tenues alrededor del joystick, uno por sector; se resalta el elegido.
  - Ajuste RUEDA DE REGATES: siempre / solo en entrenamiento (por defecto) / nunca.

## Movimientos

Tiempos a 30 fotogramas por segundo, antes del tempo de la posición:
- tempo: base ×1,12 · escolta 1,06 · alero 1,0 · ala-pívot 0,94 · pívot 0,88;
- con menos de un 30 % de energía, ×0,85.

| Regate | Animación (L/R espejo) | Balón | Salida (m/s, lateral / adelante) | Coste | Enlaza con |
|---|---|---|---|---|---|
| Crossover | 16 f; amago hacia la mano del balón, cruza por delante | sale 4, bota 8 cerca de la mano que recoge, recoge 12 con la otra mano | 3,4 / 1,2 hacia la mano libre | 0,07 | penetración, tiro, pase, cualquier regate |
| Entre piernas | 16 f; zancada con el pie de la mano libre delante | sale 5, bota 9 entre los pies, recoge 12 | 1,6 / −2,4 (atrás y a la mano libre) | 0,07 | paso atrás, tiro, pase, regate |
| Por detrás | 17 f; envuelve la cadera, cuerpo entre defensor y balón | sale 5, bota 9 detrás y por fuera del pie, recoge 13 | 2,6 / 2,4 | 0,09 | penetración, tiro, pase |
| Hesitación | 16 f; se incorpora como para tirar, bote alto y lento con la misma mano | sale 3, bota 7, recoge 11 | 4,2 hacia el joystick (o el aro) | 0,06 | salida, tiro, pase, regate |
| Giro | 15 f; pivote y barrido; el modelo da una vuelta entera hacia el lado del balón | con las dos manos delante de la cadera | 2,6 hacia el lado del balón + 2,4 adelante | 0,10 | bandeja (alcance +0,5 m), tiro, pase |
| Amago de crossover (v0.6) | 15 f; hombros, cabeza y balón amagan hacia la mano libre; la mano gira sobre el balón y lo devuelve | sale 4, bota 7 delante del pie del balón, recoge 11 con la **misma** mano | 2,6 hacia el lado del balón / 1,6 adelante (+0,5 de impulso) | 0,06 | penetración, tiro, pase, cualquier regate |
| Retroceso | 15 f; dos botes bajos y dos pasos atrás, antebrazo libre en barra | dos botes: 0/3,5/7,5 y 7,5/11/15 | −3,0 (alejarse) | 0,05 | pase, tiro, cualquier regate |

**Variantes (v0.24).** Con una habilidad pasiva equipada, un regate base se convierte en su variante con la
misma dirección del joystick (`dribbles.json → variants`, `Player.drib_variant`; vale para la persona y la IA):

| Habilidad | Base → variante | Animación | Coste | Recarga | Qué cambia |
|---|---|---|---|---|---|
| x_doble | crossover → **doble cruce** | 28 f | 0,10 | 2,2 s | dos cambios de mano por delante; sale por el lado del balón; muy expuesto pegado al defensor |
| x_amago | hesitación → **amago y cruce** | 25 f | 0,09 | 2,0 s | frena e incorpora como para tirar y cruza a la mano libre |
| x_tijera | entre piernas → **tijera** | 27 f | 0,10 | 2,4 s | entre las piernas hacia atrás y crossover de vuelta; acaba en la misma mano |

Las tres suman calidad al regate (+4 % y +2 % por nivel). Las animaciones se componen en `blender/anims.py`
(`add_mirrored`) a partir de las poses de los regates base y su espejo. **Solo revisadas en captura fija.**

**Coste real** = base × posición (base 0,6 · escolta 0,8 · alero 0,9 · ala-pívot 1,0 · pívot 1,1) × habilidad
× (1 + 0,5 por cada regate de los últimos 2,5 s). Sin energía suficiente no sale y se explica por qué.

**Enfriamiento (v0.12)**: cada regate tiene su propia recarga (`cd` en `game/data/dribbles.json`):
crossover 1,5 s · entre piernas 1,8 s · espalda 2,0 s · hesitación 1,2 s · giro 2,4 s · retroceso 1,4 s ·
amago 1,5 s. Mientras recarga, el botón REGATE se oscurece, muestra «RECARGA x.x s» y un arco cian, y en la
rueda ese regate sale apagado. La IA respeta la misma regla (si todos están en recarga, protege el balón).

**Fases de cada regate:**
1. **Amago:** lo que ve primero el defensor.
2. **Salida** (evento `cut`): el impulso se conserva y frena poco a poco, sin deslizar.
3. **Ventana de enlace** (evento `chain`): desde ahí se puede tirar, pasar u otro regate. Una pulsación hecha
   antes se guarda en la cola y sale en cuanto se puede; no se bloquea la animación entera.

**Enlaces especiales:**
- **Entre piernas o retroceso → TIRAR con el joystick hacia atrás** (menos de 0,4 s, con un rival a menos de
  2,6 m) = **paso atrás**: 0,6 m de separación y presión ×0,8.
- **Cualquier regate → TIRAR** en 0,4 s = **parada y tiro**: la velocidad penaliza la mitad (0,925 en vez de
  0,85). La habilidad «Tiro tras parada» la quita del todo.
- **Giro → TIRAR:** bandeja hasta 3,9 m (normal 3,4).

## Defensa contra el regate (sin azar en el desequilibrio)

- **Lectura con retraso.** El defensor de la IA sigue lo que vio hace `read_delay` (fácil 0,24 s, normal
  0,17, difícil 0,11), no la posición actual. Si repites el mismo regate 3 veces en 6 s, lo lee casi el doble
  de rápido (×0,55).
- **No conoce tus botones.** Solo ve posiciones y velocidades pasadas; la IA no sabe qué vas a pulsar.
- **Desequilibrio.** Al salir del regate, un defensor a menos de 1,7 m que se movía hacia el lado
  equivocado a más de (2,4 − 0,9 × calidad) m/s pierde el equilibrio 0,55 s:
  - animación propia de tambaleo, sin caída, y se recupera;
  - como mucho una vez cada 5 s por defensor;
  - el retroceso nunca desequilibra.

  **No hay tirada aleatoria.** La calidad depende del manejo, de la energía y de encadenar en la ventana.
- **El azar que sí queda**, documentado: la IA que muerde la hesitación (probabilidad `fake_bite × 1,4`,
  fijada al empezar cada hesitación) y el robo (como antes, con la exposición del regate sumada).
- **Robo según exposición.** Cada regate tiene tramos de exposición del balón (0..1); un robo en un tramo
  expuesto (crossover delante del defensor a menos de 1 m) es más probable. «Por detrás» y el giro
  protegen el balón.

## IA que regatea

`team_ai._pick_dribble`: elige según dónde está su defensor y lo que hace.
- Si va hacia la mano del balón → cambio de mano (crossover o por detrás).
- Si se ha ido a la mano libre → amago de crossover (v0.6, si su posición lo tiene y está a más de 1 m), si no giro o hesitación.
- Si se echa encima y presiona → retroceso o entre piernas.
- Si recula → hesitación y salida.

Cada posición regatea con distinta frecuencia (peso `dribble` en `positions.json`: base 0,8 … pívot 0,2), y
cuánto regatea depende también de su manejo y de la dificultad.

## Balón: manos, pies y torso

- Cada tramo libre del balón (soltar → bote → recoger) sale de la animación (`anim_events.json`).
- El punto de bote queda fijo en la cancha y se proyecta con la velocidad del cuerpo hasta la mitad entre bote
  y recogida: el balón viaja con el jugador.
- **Al soltar:** sale de la palma actual (o de donde estaba, si venía de un regate encadenado aún en el aire).
- **Al cambiar de regla** (regate → bote normal, regate → regate, regate → giro): fusión de 0,1 s, apartando
  el balón del eje del tronco, como mínimo a 0,26 m.
- La animación avanza en `PlayerVisual.update()` (`AnimationPlayer` en modo manual): el balón se coloca con
  la misma pose que se dibuja. Antes la leía del fotograma anterior.

### Medida (`tools/ball_track.gd`)

```
godot --headless --path game res://tools/ball_track.tscn -- --out=ball_track.json [--detail=kai,cross,R]
```

Cubre 5 personajes × 6 regates × 2 manos, más 6 enlaces de dos regates en 2 personajes: 72 casos, cada uno
fotograma a fotograma y con 10 fotogramas más tras el regate.

Criterios (decisión propia):

| Criterio | Límite |
|---|---|
| Velocidad del balón | ≤ 0,21 m por fotograma (≈ 12,6 m/s) |
| Saltos («pop») | ninguno: ningún salto de más de 0,08 m que triplique a los fotogramas vecinos |
| Distancia al eje del tronco | ≥ 0,22 m |

Resultado de la v0.5:

| Medida | Antes de corregir | Después |
|---|---|---|
| Casos fuera de criterio | 50 de 60 | **1 de 72** |
| Velocidad máxima | — | 0,21 m por fotograma |
| Distancia mínima al tronco | 0,18 m | 0,248 m |
| «Pops» | — | 0 |

El caso pendiente es KAI «por detrás → giro»: 0,221 m en un fotograma, sin salto (ver `KNOWN_ISSUES.md`).

Correcciones que salieron de la medida:
- salto de 0,137-0,30 m al acabar cada regate;
- balón pegado a la cadera en el giro (0,18 m del eje);
- botes demasiado rápidos en el crossover y en «por detrás» (3 fotogramas de bajada o subida para 1,1 m);
- hand-off adelantado en «por detrás».

La medida anterior en Blender (`render_review.py --regates` y la hoja `blender/review/kai_regates.png`)
sigue sirviendo para ver las poses.

## Entrenamiento

| Ejercicio | Qué pide | Qué explica si fallas |
|---|---|---|
| **REGATES** | Cada regate de tu posición por turno (6 para el base, 4 para el pívot). | El ángulo usado, el regate que salió y el sector correcto con la mano libre de ese momento; o, si es por energía, el coste y lo que quedaba. |
| **ENLACES** | Hesitación → salida, crossover → penetración, entre piernas → paso atrás, giro → bandeja, retroceso → pase y regate → parada y tiro. | Qué faltó: distancia ganada, momento o tipo de tiro. |
| **POSICIÓN · base** | Regate a menos de 1,6 m del defensor y superarlo: 2 m en 1,5 s, o 1 m y por delante. | — |
| **POSICIÓN · alero** | Giro a menos de 1,9 m del defensor con el joystick hacia el lado del balón. | — |

## Amago de crossover (v0.6)

- **Qué hace:** vende el crossover (hombros, cabeza y balón hacia la mano libre, fotogramas 1–4), la mano
  gira sobre el balón (fotograma 4), un solo bote delante del pie del lado del balón (7) y lo recoge la misma
  mano (11). El balón **no cambia de mano**.
- **Por qué sirve:** castiga al defensor que se tira hacia tu mano libre esperando el crossover. Si el
  defensor espera del lado del balón, no lo desequilibra (prueba en `tests_v05.gd`).
- **Exposición del balón:** 0,35 al vender, 0,7 mientras la mano lo da la vuelta (fotogramas 4–9), 0,35 al
  salir. Más arriesgado que la hesitación y menos que el crossover delante del defensor.
- **Durante la venta** el cuerpo se desplaza un poco hacia la mano libre (1,5 m/s como máximo, hasta 0,16 s).

### Cómo se comprobó (v0.6)
- **Balón:** `tools/ball_track.tscn` mide el amago en los 5 personajes, a los dos lados, y sus enlaces con el
  crossover (amago → crossover y crossover → amago): todos dentro del criterio. En total, 1 caso de 86 fuera
  (el de siempre: KAI «por detrás → giro», 0,218 m en un fotograma; criterio 0,21).
- **Equilibrio** (30 partidos IA contra IA, mismas semillas): sin el amago, 24,6 puntos y 40 % de acierto; con
  la primera versión, 26,7 puntos y 41 % (tiro tras regate del 38 % al 45 %); tras bajar la salida y la venta,
  **24,9 puntos y 38 %**.
- **Ejercicio REGATES** con 7 pasos y **ENLACES** con «amago → penetración». Capturas y vídeo en
  `docs/media/v0.6/`.
