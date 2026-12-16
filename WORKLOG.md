# Registro de trabajo

Qué se hizo, cómo se comprobó y qué no se comprobó. Lo más reciente arriba.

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
