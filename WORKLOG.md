# Registro de trabajo

Qué se hizo, cómo se comprobó y qué no se comprobó. Lo más reciente arriba.

## 2026-12-16 · v0.6 · Entrega 2 (primera parte): cuerpos con articulaciones y amago de crossover

Petición de la persona: «haz los modelos bien, que tengan codos, mejores regates y animaciones», y «todo
igual a Dunk Nation». Se acerca la jugabilidad; el aspecto, los nombres y la interfaz siguen siendo propios
(ver `DUNK_NATION_PARITY.md`).

### Hecho
- **Blender, librería** (`blender/crlib.py`): `limb_loft` (extremidad con perfil de 4 radios por tramo),
  `chain_weights` (pesos por cadena con curva de Bézier en cada articulación), `push_out` (aparta la ropa de
  la piel), `transfer_weights` (la ropa copia los pesos de la piel), `tube_loop` (ribetes con marcos de
  transporte paralelo).
- **Personajes** (`blender/build_character.py`):
  - brazos y piernas anatómicos (`arm_geom`, `leg_geom`) con codo y rodilla marcados; musculatura por
    personaje (`muscle` en `characters.py`);
  - manos con dedos de tres falanges; cuello con trapecio;
  - camiseta con sisas recortadas (`_cut_armholes`) y ribete redondo;
  - esqueleto de 40 huesos: `UpperArmHalf`, `ElbowHalf`, `ForeArmTwist`, `UpperLegHalf`, `KneeHalf` por
    lado, animados con media rotación (`bake_helpers`).
- **Animaciones** (`blender/anims.py`): postura de bote nueva (`DRIB_BODY`: más baja, brazo libre en barra),
  mano que recoge con la palma bien orientada (`CATCH_L`), amago de crossover `inout` / `inout_L`. 39
  animaciones.
- **Juego:** el amago en `dribbles.json` (sector 250°–330°; el giro pasa a 205°–250°), en `player.gd`
  (venta hacia la mano libre), en la IA (`team_ai.gd`), en los ejercicios (`drill.gd`, `drills.json`), en
  la fuente de símbolos (⇆) y en las pruebas (`tests_v04.gd`, `tests_v05.gd`). Menú: «v0.6 · prototipo».
- **Capturas** (`game/tools/shots_v06.gd`).

### Problemas encontrados y arreglados
- Pantalón roto al apartar la ropa contra el tronco → solo se aparta la ropa de brazos y piernas, con tope.
- El hombro asomaba por la sisa → raíz del brazo más estrecha dentro del tronco.
- Sisas dentadas → recorte real de la malla; borde ordenado por ángulo; normales hacia fuera.
- Ribete aplastado como una lámina → `tube_loop`.
- Una cara enorme en la espalda: el recorte tomaba el anillo inferior por borde de sisa → se excluyen
  los anillos de los extremos.
- Brazo libre abierto como pidiendo parar → brazo en barra delante.
- La mano que recoge heredaba la rotación del brazo en barra y el balón saltaba ~0,24 m (13 de 72 casos
  fuera de criterio) → `CATCH_L`; vuelve a 1 caso.
- La fuente no tenía ⇆ → recorte regenerado.
- La primera versión del amago era demasiado fuerte (26,7 puntos, 45 % tras regate) → se moderó.
- La captura de la secuencia salía en la pantalla final (el acierto cerraba el ejercicio) → la herramienta
  sube la meta antes de grabarla.

### Cómo se comprobó
- `res://tools/check.tscn`: 0 errores de script.
- `res://tests/tests.tscn -- --sims=30` → **407 bien, 0 fallos**. `--solo-v05` 63 bien; `--solo-v04` 81 bien.
- `res://tools/ball_track.tscn` → 1 de 86 fuera de criterio (el de siempre, KAI «por detrás → giro»).
- Equilibrio, 30 partidos IA contra IA con las mismas semillas: 24,9 puntos y 38 % (sin el amago, 24,6 y 40 %).
  Con 12 partidos y sin el amago sale exactamente lo de la v0.5 (23,0 y 37 %): los modelos y la postura nueva
  no cambian el juego.
- Blender (Cycles): `blender/review/kai_detalle_antes.png` / `kai_detalle.png` (codos, rodillas, manos),
  `plantilla_frente.png`, vistas, caras, poses y regates de los 5.
- Capturas reales del juego (render por software, 1280×592) y vídeo en `docs/media/v0.6/`: menú,
  personajes, postura de bote, rueda con el amago, secuencia del amago, partido 3x3; vídeo amago → crossover.
- Web exportada y abierta en Chromium (Playwright, 844×390, toques reales por CDP): ejercicio REGATES con
  la rueda (⇆ visible); un toque a 115° sale «entre las piernas» y el ejercicio lo explica; a 107° sale el
  crossover y cuenta como acierto. Sin errores en la consola.

### No comprobado
- **Nada en un móvil real** (ni aspecto ni rendimiento). Los modelos tienen ~20 % más triángulos: sin medir en
  un teléfono.
- El amago hecho con toques en la web (solo en las pruebas automáticas y en las capturas).
- Equilibrio con personas.

## 2026-12-16 · v0.5 · Entrega 1: seis regates, su defensa y su entrenamiento

### Hecho
- **Investigación:** la referencia tiene botón de cambio de mano (confirmado), pero no he podido verificar
  cómo elige entre regates. Las páginas que pasó la persona no cargan (el DNS está bloqueado aquí) y dos
  búsquedas no lo aclaran. El control por sectores es una decisión propia.
- **Blender** (`blender/anims.py`, `dribbles()`):
  - 6 regates con variante izquierda y derecha, y el desequilibrio del defensor (37 animaciones por
    personaje).
  - Tramos del balón exportados a `anim_events.json`.
  - Hoja de revisión `blender/review/kai_regates.png` (`render_review.py --regates`, con el balón en azul).
- **Juego:**
  - estado DRIBBLE con amago, salida y ventana de enlace, y cola de entrada;
  - coste con fatiga, calidad y enlaces;
  - defensa con lectura retrasada y desequilibrio sin azar;
  - IA que regatea;
  - rueda e indicador bajo REGATE;
  - ejercicios REGATES y ENLACES;
  - habilidad Manos rápidas.
- **Balón dibujado:** herramienta `game/tools/ball_track.gd`. Con ella aparecieron cuatro problemas de
  verdad, ya corregidos (pasó de 50 casos de 60 fuera de criterio a 1 de 72):
  - un salto al final de cada regate;
  - el balón pegado a la cadera en el giro;
  - botes demasiado rápidos;
  - la animación iba un fotograma por detrás del balón.

  Al investigar, salió que la herramienta tampoco avanzaba el `AnimationPlayer`. El juego ahora lo avanza
  de forma explícita.
- **Equilibrio:** las simulaciones subieron a 28,5 puntos y 43 % con los primeros tiempos de bote. Se
  comparó con la v0.4 usando las mismas semillas. Con los botes alargados quedan en 23,0 puntos y 37 % (v0.4:
  21,2 y 38 %).

### Cómo se comprobó
- `godot --headless --path game res://tests/tests.tscn -- --sims=12` → **312 bien, 0 fallos**.
- `-- --solo-v05` → 58 bien.
- `res://tools/ball_track.tscn` → 1 de 72 fuera de criterio (documentado).
- Capturas reales (render por software, 1280×592) en `docs/media/v0.5/`:
  - rueda e indicador;
  - fallo explicado;
  - secuencia de un crossover con desequilibrio (para provocarlo, la herramienta de capturas fuerza al defensor a correr hacia el amago: no es una jugada espontánea de la IA);
  - el enlace «entre piernas → paso atrás».
- Web exportada y abierta en Chromium (Playwright, 844×390, toques emulados):
  - el ejercicio REGATES abre con la rueda, el indicador y los símbolos bien dibujados;
  - prueba de controles (`tools/web_controls_test.js`): 28 pulsaciones y 28 resultados, ninguna perdida, sin
    errores en la consola.
- Vídeo real del ejercicio con un crossover acertado: `docs/media/v0.5/v05_video_crossover.mp4` (render por
  software, un fotograma por paso de física). El encadenado con el entre piernas no llegó a salir en el vídeo:
  la repetición termina al acertar el crossover.

### No comprobado
- **Nada en un móvil real:** tamaño de la rueda, del indicador y de los textos; rendimiento.
- El equilibrio con personas jugando.
- Que el esquema de control se parezca al de la referencia (no verificable desde aquí).
