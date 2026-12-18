# Registro de trabajo

Qué se hizo, cómo se comprobó y qué no se comprobó. Lo más reciente arriba.

## 2026-12-18 · v0.27 · Reborn C: formas de tiro, MOVIMIENTOS y caída

### Hecho
- `blender/anims.py`: `shoot_quick`, `shoot_high` (mismos fotogramas y eventos que `shoot`) y `ankle_fall` con su
  espejo `ankle_fall_L`. Los 9 reconstruidos (67 animaciones cada uno).
- `data/moves.json` (formas de tiro y catálogo de mates), `Db.shot_forms`, `Save.shot_form*`, `Player.shot_form`,
  `cfg.shot_form`; `PlayerVisual.SHOOTS` y la caída en el grado 3.
- `menu._page_moves` (TIROS / REGATES / MATES) con botones en PERSONAJES y HABILIDADES.
- Pruebas nuevas en `tests/tests_reborn.gd`; capturas `tools/shots_v27.tscn`.

### Cómo se comprobó
- Batería completa: 1469 bien, 0 fallos; `--solo-reborn`: 88; `--solo-v20` (STREET LAB): 56.
- Soak de 30 partidos y mono: 0 problemas.
- Capturas de la pantalla MOVIMIENTOS (`tools/shots_v27.tscn`), que además pulsa PROBAR y comprueba que el
  partido es STREET LAB con la forma RÁPIDO.
- Hojas de fotogramas: `docs/media/reborn/kai_formas_tiro.png` y `kai_caida.png`.
- Web exportada: carga y partido con toques emulados en Chromium de escritorio (844x390), 0 errores. La pantalla
  MOVIMIENTOS no se recorrió con toques en la web.

### No comprobado
- Nada en un iPhone ni en Android reales.
- La caída y las formas de tiro solo se revisaron a ojo en KAI; en los otros 8, solo con las pruebas automáticas.

## 2026-12-18 · v0.21 · STORY MODE (8 × 5)

### Hecho
- `data/career.json`: capítulos 3 a 8 con 30 desafíos nuevos.
- `Career.match_cfg` admite `setup.type` = `contest` / `dunk` (con `goal`) y reglas (`Career.MODS`, `score`,
  `rival_style`); `Career.rules_text`, `Career.type_text`, `Career.story_finish`, `Career.reward_line`.
- `Scenario`: estadísticas `ankles`, `boxouts`, `screens`, `opp_threes`; campo `story`.
- `Contest` y `DunkBattle` con `story`: meta, panel, intro, resultado SUPERADO / NO SUPERADO, recompensa del
  desafío; `hud._next_cfg` y `hud.menu_page` vuelven a la historia.
- `menu._page_career`: título STORY MODE, 8 pestañas `Chapter_N`, tipo, reglas y consejo.
- `tools/soak.gd`: el mono elige mates en DUNK BATTLE; descuenta el marcador inicial.

### Cómo se comprobó
- `tools/check.tscn`: 0 errores. `--solo-v21`: 35 bien. Batería completa (`--sims=6`): 1089 bien, 0 fallos.
- Mono en los 40 desafíos de la historia, 4 laboratorios y 3 partidos a medida: 0 problemas (base 1200).
- Capturas `tools/shots_v21.tscn` revisadas (`docs/media/v0.21/`).

### No comprobado
- Ningún desafío nuevo jugado por una persona. Nada en un móvil real.

## 2026-12-18 · v0.20 · Fase 4 (3): STREET LAB, CUSTOM MATCH y misiones de modos

La persona pidió hacer todo lo que queda de una vez y, al final, un prompt para ChatGPT con todo lo que hay.

### Hecho
- **STREET LAB** (`scripts/modes/street_lab.gd`, escenario `StreetLab`; `Modes.lab_cfg`; pantalla
  `menu._page_lab`): personaje (prestado si no lo tienes), habilidades a prueba a nivel 1-3, defensor, situación,
  energía; repeticiones que se recolocan; panel con lecturas de regates, tiros, habilidades, robos y tapones.
- **CUSTOM MATCH** (`Modes.custom_cfg`; `menu._page_custommatch`): todas las reglas llegan al partido
  (`pts_two`, `pts_three`, `pts_dunk`, `shot_clock`, `no_skills`, `no_talents`, `energy_cap_all`, cancha, IA,
  estilo). Contador de partidos y victorias.
- **Misiones y logros de los modos** (`data/missions.json`, `QuestTracker`).
- Arreglo encontrado con el «mono»: en la pausa entre repeticiones del laboratorio, el defensor que había robado
  podía ir a anotar. Ahora se queda quieto hasta recolocar.
- `tools/soak.gd`: el «mono» juega también 4 laboratorios y 3 partidos a medida con reglas distintas.

### Cómo se comprobó
- `tools/check.tscn`: 0 scripts con errores.
- `--solo-v20`: 56 bien, 0 fallos.
- Batería completa (`--sims=6`): 1051 bien, 0 fallos (antes del arreglo de la pausa; `--solo-v20` después).
- Soak de 30 partidos: 0 problemas. Mono (base 800 y 900, con laboratorio y partidos a medida): 0 problemas.
- Capturas `tools/shots_v20.tscn` revisadas: 12 tarjetas en MODOS, pantallas del laboratorio y del partido a
  medida, intro y panel en juego (`docs/media/v0.20/`).

### No comprobado
- Nada en un iPhone ni en Android. Nadie ha jugado el laboratorio ni el partido a medida a mano.

## 2026-12-17 · v0.19 · Fase 4 (2): concursos, supervivencia y draft

La persona pidió «Sigue»: continué con el resto del punto 28 del encargo (modos).

### Hecho
- **TRIPLE CONTEST** (`scripts/modes/contest.gd`, escenario `Contest`): 5 posiciones × 5 balones, balones RIOT y
  ESTRELLA, posición RIOT a elegir, fuego, tiempo por dificultad, rivales simulados con semilla, récord, trofeos
  y premios. El balón de verdad vuelve al carro al soltar el tiro; lo que vuela es una copia visual.
- **DUNK BATTLE** (`scripts/modes/dunk_battle.gd`, escenario `DunkBattle`): selector de mate y alley-oop antes
  de cada intento (`hud._dunk_chooser`), 5 jueces (`DunkBattle.judge`), nulos, clasificación y final.
  `Player.force_dunk` obliga al mate elegido; `dunk_open` deja machacar a todos (atributo mínimo 0,62).
- **SURVIVAL COURT** y **DRAFT CHALLENGE** en `modes.gd` (`survival_*`, `draft_*`), con pantallas en `menu.gd`.
  El partido acepta `cfg.energy_cap` por personaje y devuelve la energía gastada (`energy_used`) de cada uno.
- MODOS en rejilla de 4 columnas (10 tarjetas). `Modes.abandon(serie)` aplica la derrota si sales a mitad de
  KOTC, SURVIVAL o DRAFT.
- Arreglos vistos en las capturas y en la web: cartel inicial con el nombre del concurso; sin aviso «¡MATE DE…!»
  en DUNK BATTLE; el aviso EN LLAMAS va a un lado para no tapar el veredicto del tiro; en el concurso los
  botones son siempre los de ataque; el reloj del concurso redondea hacia arriba (antes mostraba 0:00 con casi
  un segundo por delante).

### Cómo se comprobó
- `tools/check.tscn`: 0 scripts con errores.
- `--solo-v19`: 100 bien, 0 fallos. Incluye un concurso completo con tiros reales (25 balones en 27,5 s con tiro
  perfecto), un molino real y un alley-oop real dentro del partido, nulos, rondas, cansancio que pasa al
  partido siguiente, cartas del draft y pantallas.
- Batería completa (`--sims=6`): 998 bien, 0 fallos.
- Soak de 30 partidos: 0 problemas. Mono (entradas al azar) con las semillas 600 y 700: 0 problemas.
- Capturas en `docs/media/v0.19/` revisadas una a una (`v19_*` del juego; `web_*` de la web).
- **Web, con toques emulados** (Chromium 844x390, `scratchpad/webv19.js` y `webv19b.js`), 0 errores de consola:
  - MODOS → TRIPLE CONTEST → JUGAR → EMPEZAR → 4 tiros con el botón TIRAR → se acaba el tiempo → FIN DEL
    CONCURSO con clasificación y monedas → MENÚ;
  - DUNK BATTLE → JUGAR → EMPEZAR → elegir mate → ¡A MACHACAR! → joystick + SPRINT + TIRAR: **dos mates
    entraron** (37 y 30 puntos), con la nota de los jueces y el paso a la final;
  - SURVIVAL COURT (pantalla) y DRAFT CHALLENGE → EMPEZAR DRAFT → 3 cartas → JUGAR → partido → PAUSA → SALIR:
    aparece «Partido abandonado (quedó a medias): cuenta como derrota y el draft terminó».
  - Lo que encontró la prueba web y se arregló: (1) el reloj del concurso marcaba 0:00 con casi un segundo por
    delante (redondeo); (2) con toques, el mate salía como tiro: la ventana para machacar (3,3 m) se cruza en
    medio segundo esprintando, así que en DUNK BATTLE es de 3,9 m; (3) «CHECK BALL» y el silbato entre intentos
    del concurso; (4) el resultado de DUNK BATTLE repetía el texto del marcador.

### No comprobado
- Nada en un iPhone o Android real. Ningún concurso jugado a mano: el tiempo del concurso de triples y las
  notas de los mates no están calibrados con una persona.
- Sonido.

## 2026-12-17 · v0.18 · Fase 4: modos offline

La persona pidió «Sigue», así que continué con la fase 4 del encargo integral (punto 28: modos; punto 29:
eventos semanales).

### Hecho
- **Marco común**:
  - `scripts/modes/modes.gd` (`Modes`) y `scripts/modes/events.gd` (`Events`), con datos en `data/modes.json`;
  - estado en `Save.data["modes"]`, un campo nuevo con valor por defecto (el esquema sigue siendo el 6);
  - `App.start_match` llama a `Modes.on_start` y `Hud.show_results` llama a `Modes.on_result`, que muestra el
    avance y el botón SIGUIENTE.
- **IA**:
  - `TeamAI.set_level` interpola los parámetros de fácil, normal y difícil;
  - `set_style` cambia decisiones con multiplicadores (`_sty`), que valen 1 si no hay estilo: los partidos
    normales quedan idénticos (equilibrio igual que en la v0.17).
- **Modos**: STREET LEAGUE, RIOT CUP, KING OF THE COURT, RIVAL NIGHT, LAST SHOT (20) y EVENTO DE HOY, con tema
  semanal por modificadores. Páginas en `menu.gd` y botón MODOS en la portada.
- **Partido**:
  - canasta sobre la bocina (`MatchRules.shot_air`, `await_buzzer`, `shot_over`; `Match._gain` y `_dead`);
  - `pts_three` y `pts_dunk` en `_on_scored`; marcador inicial `score`; `no_overtime` por configuración;
  - nombre del rival en el marcador y los resultados.
- **`Scenario`**: final `clutch`, contadores `threes`, `oreb` y `dunks`, `grant_key`, `_store()` según el tipo;
  premios con gemas y objetos.

### Cómo se probó
- `tests/tests_v18.gd`: 114 pruebas.
  - Datos e IA: niveles iguales a las dificultades, topes y estilos; partidos de 45 s de liga y rey de la pista.
  - Reglas: bocina (entra, falla, empate, prórroga) y valores especiales del triple y del mate.
  - KING OF THE COURT: racha, hitos una vez y abandonar = derrota.
  - RIOT CUP: cuadro coherente, guardar y cargar a mitad, finalista, campeón, eliminado en cuartos.
  - STREET LEAGUE: PL, ascenso, suelo de 0, LEYENDA y retos.
  - RIVAL NIGHT.
  - LAST SHOT: las 20 se configuran; ls01, ls03, ls12 y ls17 se juegan hasta el final sin mandos; final
    clutch con empate y con objetivo sin cumplir.
  - Eventos: día de la semana, 12 temas aplicados, premio una vez por fecha, cambiar la fecha, sábado y domingo,
    y el desafío del lunes jugado 10 s.
  - Pantallas.
- Batería completa: 898 bien, 0 fallos. La primera pasada encontró «▶», que no está en las fuentes; se cambió
  por «→».
- Soak de 30 partidos: 0 problemas. Mono en las bases 600 y 700: 0 problemas.
- Equilibrio 3x3 con semilla 9: igual que en la v0.17 (`docs/balance/v0.18_3x3_24_s9.txt`).
- Capturas con `tools/shots_v18.tscn` (`docs/media/v0.18/`): se corrigió el aviso «offline», que pisaba el
  título, y algunos textos que se perdían sobre el fondo.
- Web (Chromium 844x390, toques emulados, `scratchpad/webv18.js`): portada → MODOS → KING OF THE COURT → JUGAR
  (partido 1v1 contra NOVA) → PAUSA → SALIR AL MENÚ (vuelve a KOTC con el aviso de abandono y el rival siguiente,
  ROCCO) → VOLVER → LAST SHOT → EVENTOS → RIOT CUP; consola sin errores. `index.wasm` e `index.js` sin cambios;
  `index.data.js` 29,2 MB.
- Rama `claude/web` b7c8d5e; artefacto actualizado a la versión 1797543972-2ec1.

### No probado
- Jugar a mano LAST SHOT, los eventos y los niveles altos de la IA (sensación y dificultad).
- iPhone y Android reales. Sonido.

## 2026-12-17 · v0.12 · Bote de verdad, enfriamiento de regates, cinco dedos, cuerpos y caza de errores

Petición de la persona: más realismo (codos, dedos, «de todo»), que el bote se note («no se ve ni bien botar»,
«cuando toca el botón de drible… parece que no bota nada»), que haya enfriamiento en el regate, arreglar errores
y acercarse a Dunk Nation. Se trabajó en eso; no se copia arte ni interfaz de ningún juego.

### Hecho
- `blender/build_vroid.py`: dedos completos (índice, anular, meñique de 3 falanges, corazón y pulgar de 3): 62 huesos.
  Cuerpo de jugador (`shape_body`: grosor por segmento, «ath» en `vroid_cast.py`; `_shoulders_hands`: hombros +2,2 cm
  y manos ×1,08, malla y articulaciones a la vez). Camiseta metida (`_hem`, cintura del pantalón por fuera) y algo
  suelta bajo el pecho (`_hang`). Muñequeras cortadas por planos perpendiculares al antebrazo (`cuts` admite planos).
  El dorsal baja si alguna letra cae en el escote.
- `blender/anims.py`: IK con orientación de la palma (`nL`/`nR`), curvatura y apertura de los dedos (`fing`, `spr`),
  ciclo de bote nuevo (`dribble_keys`, `dribble_arm2`, `drib_body_push`; evento `release`), regates con normales de
  palma, puntos de bote más cerca del cuerpo y tiempos de bote revisados (retroceso con el ciclo nuevo).
- `player_visual.gd`: palma con dedos × través de la mano; `_dribble_ball` (balón pegado a la palma hasta soltarlo,
  cae acelerando, sube frenando); en los regates el punto de bote sigue al cuerpo hasta el suelo.
- Enfriamiento: `dribbles.json` (`cd` por regate), `Player.drib_used`, `drib_cd_left`, `drib_cd_max`; `begin_dribble`
  rechaza regates desconocidos y en recarga; `HumanInput.drib_preview` y la rueda dan el enfriamiento; botón REGATE
  con anillo y cuenta atrás (`touch_controls.gd`); la IA solo elige regates listos; texto propio en los ejercicios.
- Herramientas nuevas: `tools/closeup.tscn` (primeros planos de bote y regates; escena «recarga» con la interfaz;
  `--frames` para vídeo), `tools/drib_probe.tscn` (balón y palmas por fotograma en coordenadas del personaje),
  `tools/soak.tscn` (partidos simulados con vigilancia: `--n`, `--monkey` pulsa botones al azar en partidos, los 10
  desafíos y los 11 ejercicios, `--visual` con animaciones y HUD). `render_review.py --manos`.
- Arreglos (ver CHANGELOG): pantalla de resultados, ejercicio de rebote, texto de recarga, regate desconocido, HUD.
- `tests/tests_v12.gd` (44 pruebas): enfriamiento, combos, vista previa del botón, regate desconocido, IA en recarga,
  bote parado (palma al balón y mirando al suelo), los 6 regates con bote (toca el suelo, bota a menos de 0,62 m del
  jugador, acaba en la palma), pantalla de resultados completa y rebote con PEDIR. `tests_v05.gd`: la prueba de robo
  por exposición repite el regate 160 veces y ahora limpia el enfriamiento entre intentos.

### Comprobado
- Suite completa: **505 bien, 0 fallos**; `check.tscn`: 0 errores.
- Las pruebas de resultados y de rebote **fallan con el código de la v0.11** y pasan con el nuevo (comprobado).
- `ball_track`: 85 de 86 combinaciones dentro de criterio (antes de tocar los tiempos, 15 fuera). Queda fuera
  «por la espalda → giro» de KAI: un fotograma a 0,235 m (límite 0,21) al empezar el giro.
- `soak`: 120 partidos solo IA (formatos 1/2/3, 3 dificultades, 5 personajes) sin problemas; 80 partidos + 40
  desafíos + 44 ejercicios con el «mono» sin problemas; 33 con gráficos (`--visual`) sin errores ni avisos.
- Capturas de cerca antes (v0.11, desde el commit 22b412d) y después con la misma cámara, y vídeo a media velocidad:
  `docs/media/v0.12/`. Captura del botón REGATE recargando. Portada y NOVEDADES.
- Web exportada y abierta en Chromium (portada → PARTIDO → EMPEZAR → partido en juego) sin errores en la consola.

### No comprobado
- **No probado en un iPhone real** ni con el dedo: ni el tacto del enfriamiento ni el rendimiento con 62 huesos por
  personaje (×6 en 3x3). El render es por software; no se puede extrapolar al móvil.
- El botón REGATE en recarga no se pudo ver en la web (en la captura del navegador estábamos defendiendo); sí en
  Godot (captura `v12_regate_recarga_45.jpg`).
- Sonido sin escuchar (no hay salida de audio aquí).
- Los valores de enfriamiento son una decisión propia: falta que alguien juegue y diga si son largos o cortos.

## 2026-12-17 · v0.11 · Misiones del día, logros y capítulo 2 de la carrera

Petición de la persona: «Sigue» (tras la v0.10). Se hizo la Entrega 4 del ROADMAP menos el vestuario con más ranuras.

### Hecho
- `game/data/missions.json`: 15 misiones (texto, contador, meta, recompensa), 3 por día, recompensas por nivel de
  logro (100/150, 250/300, 500/600 monedas/XP) y 15 logros de 3 niveles.
- `scripts/progress/quests.gd` (`Quests`, estático): misiones del día con la fecha como semilla, suma de contadores,
  recoger misión o nivel de logro (una vez), recompensas pendientes. `day_override` para las pruebas.
- `scripts/progress/quest_tracker.gd` (`QuestTracker`): escucha los eventos del partido (`Match._log`) y cuenta solo
  lo de tu jugador (con control de equipo, lo de tu equipo): movimientos de habilidad, perfectos, mates, alley-oops
  (pasando o rematando), robos de tobillos, activas, partidos y victorias; al acabar suma puntos, asistencias,
  rebotes, robos, tapones y triples de tus estadísticas. Se suma **una sola vez** (también si sales a medias).
- Guardado: `stats`, `missions` y `achievements` nuevos, con corrección de valores rotos; los guardados de la v0.10
  se abren con valores por defecto.
- Menú: página MISIONES (misiones de hoy con barra y RECOGER; logros en lista con desplazamiento, niveles dibujados
  y RECOGER), botón verde con aviso numérico en la portada, icono de medalla, sonido `reward`.
- Carrera: `career.json` con `chapters` y `chapter` en cada desafío; `Career.chapters/in_chapter/chapter_of/
  chapter_open`; `setup.skills` (habilidades prestadas, no tocan tu equipación) y `setup.alley_hint` (el compañero
  se ilumina cuando el pase sería alley-oop). Contadores nuevos en `Scenario`: `alleys`, `skill_makes`, `my_stops`,
  `actives`. Página CARRERA con pestañas por capítulo y la lista de habilidades prestadas.
- Capítulo 2 (5 desafíos), ver CHANGELOG.

### Cómo se comprobó
- `tests_v11.gd`: 48 pruebas (misiones del día estables por fecha, conteo con eventos, partido completo, recoger una
  sola vez, guardado roto, capítulos, desbloqueo, cada contador nuevo, habilidades prestadas sin cambiar la
  equipación, final jugada hasta el final). Suite completa `--sims=6`: **461 bien, 0 fallos**. `check.tscn`: 0 errores.
- Dificultad del capítulo 2 medida con la IA jugando con «tu» jugador (5 partidos por personaje, KAI/GHOST/BRICK):
  - 2-1 sin seguir la ayuda: 0 de 15 ganados (la IA casi no lanza alley-oops por su cuenta); pasando cuando el
    compañero se ilumina: **12 de 15**. Por eso se añadió la ayuda y el tiempo pasó a 180 s.
  - 2-2: 6 de 15 (la IA no busca los movimientos a propósito). 2-4: 6 de 15. 2-3: ganado en la prueba.
- Capturas reales (render por software): `docs/media/v0.11/`.

### No comprobado
- Nadie ha jugado el capítulo 2 con las manos; la dificultad está medida solo con la IA.
- No probado en un iPhone ni con toque real. El sonido `reward` no se ha escuchado (no hay audio aquí).
- Las misiones usan la fecha del dispositivo: cambiarla en el móvil cambia las misiones (todo es local, sin servidor).

## 2026-12-16 · v0.10 · Alley-oop por tipo, pase por la espalda, gancho en carrera, ejercicio MOVIMIENTOS y sonidos

Petición de la persona: «Sigue» (tras la v0.9). Se siguió con lo que faltaba de la Entrega 3 del ROADMAP: mates
de alley-oop por tipo, pase por la espalda, gancho en carrera, ejercicios de entrenamiento de los movimientos
nuevos y sonidos propios.

### Hecho
- `blender/anims.py` → `v10()`: `alley_one`, `alley_windmill`, `alley_tomahawk` (despegue 9 y recepción 15, igual
  que `alley`) y `pass_behind`. Los 5 personajes regenerados: 54 animaciones cada uno.
- `player.gd`: `pick_alley(press)`, `begin_alley(jump_at, an)`; pase por la espalda (`behind_pass_ok`, no frena,
  sin girarse hacia el compañero); gancho en carrera en `_start_layup` (`run_hook`).
- `match.gd`: el tipo de alley-oop se elige al lanzar el pase con la presión sobre el punto de recepción y el punto
  de recepción se calcula con la animación elegida; tapón ×hachazo, aviso y energía del molino también en el
  alley-oop; salida e intercepción del pase por la espalda; presión y acierto del gancho en carrera.
- `skills.json`: `pa_espalda` y `lay_gancho` (33 habilidades); el pívot de la IA lleva `lay_gancho`.
- `drill.gd` + `drills.json`: ejercicio `movimientos` (5 pasos según el personaje, con explicación de cada fallo).
- `tools/gen_sfx.py`: `slam_big`, `crowd_ooh`, `skill_on`, `pass_snap`, `spin_whoosh` (los sonidos anteriores
  salen idénticos, comprobado con md5). Enganchados en el mate, el pase, la activación y el molino.
- Menú: 4 novedades v0.10, la lista de novedades se acorta para que quepa; etiqueta «v0.10 · prototipo».
- `tools/shots_v10.tscn`: capturas y vídeo; `tools/shots_v08.tscn` admite `--pages=news,train`.

### Comprobado
- `tests.tscn --sims=6`: **413 bien, 0 fallos** (34 nuevas en `tests_v10.gd`):
  - los 4 tipos de alley-oop salen 8 de 8 en su situación, se cogen arriba, se machacan y anotan 8 de 8, y el balón
    llega a las manos en el fotograma de recepción (desfase máximo 0,017 s);
  - con un defensor en el punto de recepción no sale el molino;
  - pase por la espalda: no frena (3,4 m/s frente a 1,6), el compañero lo recibe, no sale con el compañero delante,
    intercepciones 12 de 120 frente a 17 (al principio la ventaja era casi nula, 12 frente a 13 de 80, y se subió el
    efecto de ×0,75 a ×0,6);
  - gancho en carrera: presión 0,19 frente a 0,39 de la bandeja;
  - el ejercicio MOVIMIENTOS se completa jugándolo con el mando virtual con KAI (europeo, bombita, fade, picado,
    espalda) y con GHOST (molino, hachazo, fade, picado, espalda); un fallo se explica con la distancia del defensor.
- `check.tscn`: 0 errores. `ball_track`: 85 de 86 (el caso ya conocido).
- Capturas y vídeo (render por software, 1280×592): `docs/media/v0.10/`. En la primera tanda la cámara miraba
  demasiado bajo y el balón quedaba fuera de la imagen en los alley-oop; se subió la cámara y se repitió. También
  se abrió el brazo libre del alley a una mano (parecía de dos manos).
- Novedades y ENTRENAMIENTO (1557×720): `v10_menu_news.jpg`, `v10_menu_train.jpg`.

### No comprobado
- Nada en un iPhone. Los sonidos no se han escuchado: se generaron y se comprobaron sus números (duración, pico,
  sin valores rotos), pero en este entorno no hay salida de audio.
- El ejercicio MOVIMIENTOS con el dedo en una pantalla real (solo con el mando virtual de las pruebas).

## 2026-12-16 · v0.9 · Mates, bandejas, pases y 31 habilidades (Entrega 3, primera parte)

Petición de la persona: «Sigue». Se siguió con la Entrega 3 del ROADMAP (tiros, mates, pases y habilidades,
≥ 30, distinguiendo activa / contextual / pasiva / estética) y con la pantalla de personajes pendiente.

### Hecho
- `blender/anims.py` → `v09()`: 10 animaciones (`dunk_one`, `dunk_tomahawk`, `dunk_windmill`, `euro`, `floater`,
  `fadeaway`, `pass_bounce`, `pass_nolook`, `cel_sky`, `cel_cool`), con los mismos nombres de eventos que la acción
  base. Los 5 personajes regenerados (50 animaciones cada uno).
- Juego:
  - `player.gd`: `pick_dunk()`, bombita y fade en `begin_shot`, paso europeo en `_start_layup` (zigzag en
    `_layup`), pases en `begin_pass`, habilidades activas (`activate_skill`, `ai_actives`, `active_left`),
    celebración estética;
  - `match.gd`: efectos (presión, tapón, intercepción, robo, rebote, arco, alley-oop, energía del molino),
    `front_defender`, `lane_rival_dist`, habilidad de firma de la IA;
  - `ball.gd`: trayectoria del pase picado (bota al 55 % del camino);
  - `player_visual.gd`: la variante de animación sale de `st["an"]`;
  - `touch_controls.gd`: botón de habilidad activa (con recarga) y tecla Q;
  - `save_game.gd`: `cosmetic` (celebración por personaje), la estética no ocupa ranura.
- `data/skills.json`: 31 habilidades, 3 ranuras, `ai_extra`.
- Menú: PERSONAJES rehecha (caras generadas con `tools/portraits.tscn` → `assets/ui/face_*.png`); HABILIDADES
  ordenada y con el tipo.
- `tools/shots_v09.tscn`: capturas y vídeo con una cámara de revisión más cercana que la del juego.

### Comprobado
- `tests.tscn --sims=6`: **379 bien, 0 fallos** (57 nuevas en `tests_v09.gd`). Durante el trabajo apareció un
  fallo grave (el código del fade dejaba el tiro sin soltar: las simulaciones daban 2–5 tiros por partido) y se
  corrigió antes de entregar.
- `check.tscn`: 0 scripts con errores. `ball_track`: 85 de 86 combinaciones dentro del criterio (el caso ya conocido).
- Capturas y vídeo de los movimientos en el partido (render por software, 1280×592): `docs/media/v0.9/`
  (molino, hachazo, una mano, paso europeo, bombita, fade, pase picado visto de lado con el bote bajo el
  defensor; `v09_video_movimientos.mp4`). Portada, PERSONAJES y HABILIDADES: `v09_menu_*.jpg`.
- Web exportada y abierta en Chromium (Playwright, 844×390, toques por CDP): portada → PARTIDO → EMPEZAR,
  el partido arranca sin errores en la consola. Artefacto y rama `claude/web` actualizados.

### No comprobado
- Nada en un iPhone. Ni el botón de habilidad con el dedo en una pantalla real (en la prueba web KAI no
  llevaba ninguna activa, así que el botón no aparecía).
- El equilibrio de las 31 habilidades con personas (solo simulaciones IA contra IA y pruebas de efecto).

## 2026-12-16 · v0.8 · Personajes anime (bases CC0 de VRoid) y portada nueva

Peticiones de la persona: la captura del menú de Dunk Nation con «Sigue», y «busca modelos gratis… que sea
como Dunk Nation, los personajes es que esos están feos».

### Hecho
- **Modelos gratuitos:** se buscaron bases anime con licencia que permita usarlas en un juego. Elegidas las
  muestras de VRoid Studio publicadas por pixiv en dominio público (CC0) en OpenGameArt
  (opengameart.org/content/vroid-studio-cc0-models). No son personajes de Dunk Nation ni de nadie.
  - `blender/fetch_vroid.sh` + `blender/vroid.sha256`: descarga y comprobación (6 archivos VRM a `blender/src/`,
    ignorado por git).
  - `blender/vroid_cast.py`: reparto (base, peinado, colores, complexión, cabeza, expresión).
  - `blender/build_vroid.py` (`VroidBuilder`, hereda de `build_character.Builder`): importa el VRM, hornea la
    expresión con las claves de forma, une el peinado de otra muestra, pone los brazos en nuestra pose de
    reposo, ajusta cuerpo y cabeza, calcula nuestras articulaciones desde las de VRoid, reasigna pesos a
    nuestros 40 huesos y hace la ropa copiando caras de la piel (con cortes limpios y suavizado). Atlas de
    1024 px por personaje (cara, ojos, cejas, boca) y color por vértice para lo demás.
  - Godot: `character.gdshader` con atlas y sombreado de dos tonos; `outline.gdshader` (contorno por casco
    invertido, sin contorno en los rasgos de la cara); `player_visual.gd` lo activa si existe el atlas.
- **Portada** (`menu.gd` `_page_main`), con `scripts/ui/ink.gd` (`InkButton`: botón en paralelogramo con
  contorno de tinta, retrato y subtítulo) y `scripts/ui/glyph.gd` (iconos dibujados). Aura: `shaders/aura.gdshader`.
  Retratos de los botones: `tools/portraits.tscn` → `assets/ui/mode_*.png`.
- Capturas: `tools/shots_v08.tscn` (guarda y restaura la partida guardada).

### Comprobado
- `tests.tscn --sims=4`: **312 bien, 0 fallos** con los modelos nuevos.
- `ball_track`: 85 de 86 combinaciones dentro del criterio; la de siempre (KAI, detrás → giro) da 0,235 m
  (antes 0,218; criterio 0,21).
- Capturas reales (render por software) de portada, personajes, vestuario y partido: `docs/media/v0.8/`.

### No comprobado
- Nada en un iPhone: ni rendimiento del contorno (dobla el dibujo de los personajes), ni del atlas, ni la
  portada en la pantalla real.
- La web exportada solo se comprobó que se genera; no se jugó en Safari.

## 2026-12-16 · v0.7 · Más streetball: arco de defensa y alley-oop

Petición de la persona: «más cosas como Dunk Nation». Se eligió primero el **arco de defensa** porque es
de los pocos sistemas de la referencia confirmados en guías, y el **alley-oop** porque es de lo más
reconocible del streetball (este es propuesta propia: las guías no lo describen).

### Hecho
- **Arco de defensa** (`match.gd`: `guard_q`, `guard_green`, `best_guard`, `drive_wall`, `_update_arc`;
  `rules.json` «guard_arc»):
  - calidad por distancia (0,8–1,7 m) y línea con el aro;
  - efectos en presión de tiro, robo, umbral de desequilibrio y velocidad de penetración;
  - dibujo verde/rojo con histéresis; ajuste ARCO DE DEFENSA en Ajustes (`save_game.gd`, `menu.gd`).
- **Alley-oop:**
  - Blender: animación `alley` (40 fotogramas: recepción en el 15, mate en el 22) en los 5 personajes.
  - Juego: estado `ALLEY_RUN` y mate con `an = "alley"` (`player.gd`); `alley_ok`, `alley_catch_point`,
    `alley_pressure`, `_launch_alley`, `_alley_arrived` (`match.gd`).
  - IA: busca el alley-oop y marca a sus cortadores (`cutting_t`).
  - Ejercicio ALLEY-OOP con su papel `alley_cut` en la IA.
- **Ejercicio DEFENSA: ARCO** (`drill.gd`: `_tick_defense`, `_defense_event`, `_def_txt`).
- La lista de ejercicios va en un `ScrollContainer` (con 10 no cabía).
- Rótulo «¡ALLEY-OOP! +2 …» al encestar.
- **Arreglo del generador aleatorio** (`rng.gd`): semilla mezclada y 8 tiradas descartadas.
- Pruebas nuevas en `game/tests/tests_v07.gd` (`--solo-v07`).
- Recuento de mates y alley-oops en la simulación.
- Capturas en `game/tools/shots_v07.gd`.

### Problemas encontrados y arreglados
- **Generador aleatorio sesgado:** en la captura, el alley-oop se escapaba siempre con las semillas 3 y 5, con
  una probabilidad del 10 %. Con xorshift32 y semilla pequeña, la primera tirada valía de media 0,003 (semillas
  1–100). Arreglado: media 0,512. Cambia todas las secuencias del juego.
- El alley-oop salía en un pase normal a un compañero que solo se movía (fallaban 4 pruebas antiguas) → ahora
  exige que esté cortando.
- Primera versión demasiado fuerte: 31,4 puntos por partido, 5 alley-oops por partido y 85 % de acierto →
  presión con acercamiento del defensor, la IA lo busca menos y la recepción falla algo más.
- El arco en el tiro subía el tiro tras regate al 45–48 % → peso k de 0,3 a 0,2 (40 % con 60 partidos).
- El compañero del ejercicio ALLEY-OOP no cortaba: la IA mandaba a su sitio a quien tenía un papel → el
  corte se atiende antes.
- La captura del arco salía con el rótulo de la cancha encima → se espera a que desaparezca.

### Cómo se comprobó
- `res://tools/check.tscn`: 0 errores.
- `res://tests/tests.tscn -- --sims=60` → **592 bien, 0 fallos** (antes de los últimos retoques de interfaz).
  Pasada final con todo: `--sims=12` → **352 bien, 0 fallos**.
- `--solo-v07` (34 pruebas):
  - el arco verde/rojo en 7 posiciones;
  - efecto en tiro, robo, desequilibrio y penetración;
  - dibujo y ajuste;
  - alley-oop sin defensa: 11 de 12 en mate, desfase de recepción 0,017 s;
  - con un defensor saltando junto a la recepción: 9 de 24 fallan;
  - cuándo no sale (parado, sin cortar, lejos, KAI receptor);
  - ejercicios DEFENSA: ARCO y ALLEY-OOP con acierto y fallo explicado.
- Simulación (60 partidos IA contra IA): 26,4 puntos y 41 %; 205 mates, 44 de alley-oop (69 intentados). Sin
  arco ni alley-oop (30 partidos, mismo generador): 25,5 y 38 %.
- Blender: poses de la animación `alley` revisadas en Cycles (despegue, brazos arriba, recepción, armado y mate).
- Capturas reales (render por software, 1280×592) y vídeo en `docs/media/v0.7/`.

- Web exportada y abierta en Chromium (Playwright, 844×390, toques reales):
  - ENTRENAMIENTO → ALLEY-OOP → EMPEZAR;
  - pulsar PASAR sin mirar el momento da fallos explicados («pasaste pronto: estaba a 6,3 m», «tarde: a 1,2 m»);
  - pulsar PASAR al encenderse el aro blanco (el ejercicio lo anota como `alley_window`): 2 alley-oops de 2;
  - sin errores en la consola.

### No comprobado
- **Nada en un móvil real**, ni con personas jugando.
- El arco de defensa jugado con toques en la web (solo en pruebas automáticas y capturas).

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


## 2026-12-17 · v0.13 · Fichajes, gemas, grado, tienda y personajes más anime

**Petición:** jugadores más anime («hay uno muy feo»), investigar cómo se conseguían los jugadores en Dunk Nation,
las gemas y todo lo demás, y hacerlo «igualito»; además, un prompt para ChatGPT con el estado del juego.

**Límite que se mantiene:** se copia la **estructura** de la economía de la referencia (fichar por posición con dos
monedas, tope de nivel, entrenar el grado, bebidas y balones, premios diarios). **No** se copian sus personajes, su
arte, sus nombres ni su interfaz, aunque la persona dijo que no pasaría nada con el copyright. Los números son propios.
No hay pagos con dinero real.

### Investigación
- Con el buscador: FAQ oficial (dn3x3.com) y guías de LevelWinner, GameSkinny, Touch Tap Play y Gamezebo.
  Las páginas no se abren desde aquí (DNS bloqueado; un agente lo intentó con las 5 y fallaron todas): solo se
  usan los resúmenes. Lo encontrado está en `docs/ECONOMY.md`, tabla «de la referencia / en COURT RIOT».
- No se encontró nada fiable sobre fragmentos de jugador, loterías, rangos de la clasificatoria ni VIP.

### Personajes
- Se revisaron las 5 caras con el motor del juego (`tools/portraits.tscn`), no solo con Blender.
  - ROCCO era el peor: rapado pintado, con forma de casco.
  - A GHOST el flequillo le tapaba los ojos.
  - A KAI y BRICK la piel les salía casi blanca.
- **ROCCO, pelo nuevo** (`build_vroid.py` → `make_spikes`, parámetros en `vroid_cast.py` → `spikes`):
  - el pelo es generado, no sale de ninguna muestra: volumen arriba (`cap`) y 33 mechones en punta de 6 lados,
    con raíz oscura y punta clara;
  - se probaron 5 versiones. Mechones finos parecían un erizo; peinados hacia atrás, una piña; con volumen y
    hacia arriba, la versión actual.
- **Nuca de ROCCO**: desde atrás se le veían los ojos. La cara de VRoid no tiene nuca y la capa del cráneo del
  cuerpo se recorta. Se añade `buzz2`, el cuero cabelludo de la nuca a partir del cuerpo.
- **GHOST**: `bangs_cut` quita las caras del pelo delante de los ojos (819 caras). El pelo pasa de `#e4e8f0` a
  `#c4ccdc` para que se note la sombra.
- **Ojos**:
  - el contorno y las pestañas usaban la textura clara sin teñir, y en la piel oscura salía un anillo blanco;
  - ahora se tiñen de `#1c1416` (`lash`) en los 5;
  - `eye_white` (encoger el blanco del ojo) también está, pero no era la causa.
- **Luz** (`shaders/character.gdshader`):
  - el sol (1,45), el relleno (0,5), la luz de jugadores (0,6) y el cielo se sumaban sobre el sombreado de dos
    tonos; la mejilla de KAI medía (255, 243, 212) y la piel #e8b48c salía blanca;
  - `diffuse_k = 0,5` y `ambient_k = 0,6`, solo en los personajes anime (`player_visual.gd`); ahora mide (251, 207, 178);
  - la cara, que es lo que usa el atlas, se sombrea más plana y sin brillo de contorno (`face_flat`).
- Los 5 regenerados (62 huesos, 54 animaciones):

  | Personaje | Triángulos |
  |---|---|
  | KAI | 25 841 |
  | NOVA | 26 002 |
  | GHOST | 24 637 |
  | BRICK | 25 706 |
  | ROCCO | 17 453 |

  Los retratos de `assets/ui/` están rehechos.

### Economía
- `data/economy.json`, `save_game.gd` (esquema 4), `quests.gd` (gemas de misiones y logros), `scenario.gd` (gemas
  de la carrera), `match.gd` (`attr_bonus` = talentos + grado) y `menu.gd`:
  - páginas FICHAR y TIENDA;
  - ventana del premio diario;
  - gemas en la portada;
  - grado y bebidas en PROGRESIÓN;
  - «SIN FICHAR» en PERSONAJES.
- Iconos nuevos dibujados en código: gema, contrato y carrito.
- VEX (sin modelo, «próximamente») no sale en FICHAR.

### Cómo se comprobó
- `check`: 0 errores.
- Suite completa con `--sims=6`: **561 bien, 0 fallos**. Incluye `tests_v13.gd` (56 pruebas): inicio, migración
  v3→4, guardado manipulado, fichar (y no cobrar dos veces), tope de nivel, bebidas, grado (requisitos, coste,
  bonus, máx. 99), tienda, cambio, premio diario de 7 días, fuentes de gemas, el grado en el partido y que la IA
  no lo tenga, y las páginas del menú.
- 11 pruebas antiguas suponían 0 monedas al empezar y ningún tope de nivel. Ahora parten de 0 monedas y cuenta de
  nivel 10 de forma explícita (`tests.gd` → `test_progress` y `tests_v04.gd` → `_fresh`).
- `tools/soak.tscn`: 30 partidos de IA sin problemas, y una tanda con pulsaciones al azar (10 partidos, más los
  desafíos y ejercicios) sin problemas.
- Capturas reales (render por software) en `docs/media/v0.13/`: caras antes/después, ROCCO antes/después,
  FICHAR, TIENDA, PROGRESIÓN, PERSONAJES, portada y partido.

### No comprobado
- **En un iPhone**: nada (ni el aspecto de las caras con la pantalla del móvil, ni el rendimiento).
- El ritmo de la economía con personas (cuántos días cuesta fichar): son cálculos.
- Web v0.13 exportada y probada en Chromium (render por software, 844x390, toque emulado): sale la ventana del premio
  diario (`docs/media/v0.13/v13_web_premio_diario.png`), se cierra, se juega un partido y se regatea sin errores en
  la consola. Rama `claude/web` en el commit 38ac3e6; artefacto privado actualizado a la versión 1797489487-b96c.
- No hay vídeo de esta versión: los cambios son de menú y de aspecto, y van en capturas.


## 2026-12-17 · v0.14 · Fase 1 del encargo integral (gameplay), medida con datos

**Petición:** un encargo de 54 puntos para convertir COURT RIOT en un juego «AAA». Pide primero la auditoría y la
fase 1 (gameplay). La fase 1 pasa a llamarse v0.14 porque la v0.13 ya existía. Las demás fases (visual,
fichajes, modos, extras, beta) quedan anotadas en `DESARROLLO.md`, sin empezar.

### Método
- Herramienta nueva `tools/balance.tscn`. Juega N partidos de IA contra IA en todos los formatos y dificultades
  y saca:
  - acierto por tipo de tiro, por zona y presión, y por momento de soltar;
  - pases, pérdidas, robos, tapones, rebotes de ataque y defensa, asistencias, regates y desequilibrios;
  - victorias por personaje y MVP por posición.
- Además, sondas de un solo uso para seguir cada tiro que debía entrar y ver qué le pasaba.

### Fallos encontrados y arreglados (antes → después)
1. **Tapón casi automático:** se sorteaba en cada fotograma de la ventana. Ahora hay una tirada por salto, en
   el punto más cercano. 5,8 → 1,1 tapones por partido.
2. **Soltar a tiempo no importaba:** mantener soltaba a +0,06 s («bien»). Ahora suelta a +0,14 s («tarde») y la
   IA comete errores de momento. Perfecto/bien 39 %/38 % → perfecto 39 %, bien 30 %, tarde 30 %, pronto 24 %.
3. **Tiros buenos que salían del aro:** el error iba hacia delante y el arco era plano. Ahora el error va hacia
   el fondo o a los lados y el arco mínimo da 50° de caída. Triples buenos que cuentan: 52/77 → 74/77.
4. **Interferencia tomada como rebote:** ya no se puede coger un tiro que no ha tocado el aro y sigue por encima.
5. **Rebote:**
   - el tirador de tres iba a por su rebote (35 de 117 rebotes de ataque);
   - ahora los defensores se colocan para el rebote (según dificultad), un rival delante quita alcance, el
     tirador exterior vuelve y en ataque solo pelea el más cercano o el grande;
   - rebote de ataque: 48 % → 26 %.
6. **Gancho:** 73 % → 60 %.
7. **Ejercicio «corte» con el balón suelto 8 s** (lo encontró el «mono»): regla común de 5 s y repetición.

### Añadido
- Estadísticas de pases, pérdidas, rebotes de ataque y defensa, pantallas y mates.
- Valoración y MVP (`rating.gd`, `rating.json`), pantalla final con VAL, PÉR y premios.
- Veredicto del tiro y barra de PRESIÓN.
- Zurdo, sensibilidad, vibración y restaurar controles.
- Esquema de guardado 5.

### Probado y descartado
- **Energía:** la IA casi no esprinta (energía media 0,98).
  - Se probó que la barra se recuperase más despacio corriendo, pero no cambió la medida.
  - No se podía comprobar el efecto en una persona, así que se deshizo.
  - Queda pendiente que la IA gestione la energía.
- **Peticiones de pase:** con 200 peticiones medidas, los compañeros pasan el 46 % de las veces. Cuando no,
  responden «LÍNEA CERRADA», «TE CUBREN» o «ESPERA…». No se cambió.

### Cómo se comprobó
- `check`: 0 errores.
- Batería completa: **595 bien, 0 fallos**, con 34 pruebas nuevas en `tests_v14.gd`. Se ajustaron tres pruebas
  antiguas:
  - «mantener = bien» pasa a «mantener = tarde»;
  - el esquema se compara con `Save.SCHEMA`;
  - el contador de c2 acepta todos los contadores nuevos, porque el tapón ya no es casi seguro.
- `soak`: 30 partidos de IA, 0 problemas.
- Mono: 3 tandas de 10 partidos más los desafíos y ejercicios (bases 300, 400 y 500), 0 problemas.
- Equilibrio: 60 partidos (`docs/balance/v0.14_60partidos.json`).
- Capturas reales con render por software en `docs/media/v0.14/`: medidor con presión, veredicto solo contra
  defendido, resultados con MVP.

### No comprobado
- Nada en un iPhone ni en un Android: cómo se siente soltar a tiempo, el modo zurdo, la vibración y el
  rendimiento.
- Las simulaciones son IA contra IA: no sustituyen a jugar con personas.


## 2026-12-17 · v0.15 · Fase 2 del encargo integral (visual): canchas, efectos y cámara

**Petición:** seguir con el encargo de 54 puntos («Sigue»). Antes de empezar la fase 2 se comprobó lo que la fase 1
pide: que 1v1, 2v2 y 3v3 funcionan. Así apareció un fallo de la herramienta: `--format=1v1` se leía como 11 y
jugaba 3x3. Arreglado. Con 12 partidos por formato, todos terminan:
- 1v1: 54 % de campo, 34 % en triples;
- 2v2: 47 % y 37 %;
- 3v3: 52 % y 34 %.

### Hecho
- **Canchas reutilizables:** `blender/build_court.py <id>` genera cualquier cancha con la geometría de juego
  común (pista, aro, tablero, red, poste, valla, gradas, bancos y focos) y un decorado propio (`decor_<id>`).
  - Comprueba al exportar que las medidas son las de `court.json` (Block 7).
  - Las texturas de Block 7 salen idénticas (mismo md5). Su `.glb` se dejó como estaba en git.
- **PIER 9** (15 246 triángulos): contenedores con navieras inventadas, grúa, agua, ciudad al otro lado,
  bolardos, guirnaldas, neón PIER 9 y NOODLE, y 4 focos.
- **SKYLINE** (12 826 triángulos): caseta con mural, depósito, antena, aire acondicionado, jardineras, pretil y
  14 rascacielos de cristal, con carteles RIOT CUP y AIR LAB.
- **Godot:**
  - `data/courts.json`: cielo, exposición, brillo, sol, relleno, luz de personajes, focos y brillo de los
    emisivos, por cancha;
  - `CourtWorld.new(id)` lee esos datos;
  - ajuste `court`, que llega al partido desde `App.start_match`;
  - selector CANCHA en PARTIDO, con el fondo del menú cambiando a la cancha elegida.
- **Efectos de jugada** (`scripts/fx/play_fx.gd`): partículas por CPU y anillo con tween, en mate (más anillo en
  el suelo), triple, perfecto, tapón y robo. Ajuste `fx` (low ×0,4 sin anillo, normal ×1, high ×1,6). Tope de 7
  efectos a la vez y borrado automático.
- **Cámara:** ajuste `camera`: near ×0,86, normal ×1, far ×1,15 sobre la distancia. El encuadre seguro actúa
  encima.
- PARTIDO: EMPEZAR fuera del panel, abajo a la derecha. AJUSTES: CÁMARA y EFECTOS. NOVEDADES y consejos v0.15.
- Rendimiento: las fachadas (`glass_*`, `windows`) dibujan solo la cara de fuera. Herramientas nuevas:
  `bench.tscn -- --court=` y `court_cost.tscn` (coste por pieza).

### Cómo se comprobó
- `check`: 0 errores.
- Batería completa: **659 bien, 0 fallos** (64 nuevas en `tests_v15.gd`). Cubren:
  - datos y modelos de las canchas, y focos según la calidad;
  - saneado de los ajustes nuevos;
  - cámara cerca < normal < lejos;
  - número de chispas y anillos por intensidad, tope y borrado;
  - un partido con pantalla en Skyline;
  - misma semilla en dos canchas da el mismo partido.
- `soak`: 30 partidos, 0 problemas. Mono (bases 600 y 700): 0 problemas.
- Capturas con render por software (`docs/media/v0.15/`): las tres canchas en partido, portadas, PARTIDO con el
  selector, cámara cerca y lejos, y efecto de mate.
- Rendimiento con render por software, misma jugada (`docs/perf/v0.15_bench_*.json`): ver `docs/PERFORMANCE.md`.

- **Web:** el primer paquete pesaba 41,2 MB. La mitad eran las texturas fuente de Blender (`assets/court/tex/`),
  que se exportaban sin usarse; ahora se excluyen y el balón pasa a `assets/ball/`. Además, las pistas nuevas a
  100 px/m y suelos de 512 px: queda en 24,6 MB (v0.14: 20,7). Probada en Chromium (844x390, toques emulados):
  - portada;
  - PARTIDO → CANCHA → PIER 9 (el fondo cambia);
  - EMPEZAR abajo a la derecha;
  - partido en Pier 9 con regate;
  - sin errores en la consola.

### No comprobado
- Nada en un iPhone ni en un Android: ni el rendimiento de las canchas nuevas (sobre todo los 4 focos de Pier 9
  y las torres de Skyline), ni cómo se ven los efectos en una pantalla pequeña.
- En Pier 9 el naranja del equipo tira a amarillo bajo los focos. Se bajaron, pero no del todo.
- No se tocaron caras, pelo, materiales ni animaciones de los personajes, que la fase 2 también pide. Quedan
  pendientes.

## v0.16 · 2026-12-17 · Ritmo, rebote y bloqueo
Petición: «que cuando alguien marque … ponga que ha marcado tal equipo», «el box out … para echar a la persona
para detrás y que no pueda coger rebote» y «que no sea tan rápido todo».
- Aviso de canasta: `_on_scored` usa `TEAM_NAMES[team]`.
- Bloqueo de rebote: botón 2 en contexto "air" → "box" (mantener). `Player._box_steer` coloca entre el rival y el
  aro; `Match._box_out` empuja con contacto según fuerza; `boxed_t` baja aceleración y alcance de rebote; la IA
  defensora bloquea a su par mientras el balón está por encima de 3,3 m. Estadística `bo`.
- Ritmo (`rules.json` → `pace`). Primer intento 3,8–5,4 m/s y aceleración 11–24: en 3x3 los mates bajaban de 53 a
  27 en 12 partidos. Probado por separado, el bloqueo solo apenas cambiaba los mates: era el ritmo. Se dejó en
  4,0–5,7 m/s, aceleración 12–26 y frenada ×1,5. Con 24 partidos 3x3 (semilla 9): tiro de campo 48 % → 48 %,
  mates 93 → 94, puntos 31,7 → 30,0, duración 214 → 232 s, rebote defensivo 73 % → 75 %
  (`docs/balance/v0.16_*_3x3_24.txt`).
- Pruebas antiguas que dependían del ritmo: esperas del check (0,9 → 1,2 s), el pase que llega (ahora espera hasta
  que el receptor lo coge) y el ejercicio de rebote (el rival te bloqueaba antes del tiro; ahora espera al tiro y
  la prueba bloquea antes de saltar).
- Resultados: suite completa 684 bien, 0 fallos; `--solo-v16` 25/25; soak 30 partidos 0 problemas; mono (600 y
  700) 0 problemas; capturas en `docs/media/v0.16/`.
- Web: exportada (paquete 24,7 MB; `index.wasm` e `index.js` sin cambios), rama `claude/web` e77bc02, artefacto
  versión 1797525722-ffa9. Probada en Chromium 844x390 con toques emulados: portada con «v0.16 · prototipo»,
  EMPEZAR, partido; manteniendo el botón 2 a intervalos aparecen BLOQUEAR / REBOTE con el balón en el aire y los
  avisos «¡TRIPLE DE BLOCK 7! +3» y «¡TRIPLE DE RIOT! +3». Consola sin errores. No se pudo comprobar desde la web
  que el empujón ocurra (solo el botón y la pose); el empujón está comprobado en las pruebas automáticas.

## v0.17 · 2026-12-17 · Fase 3: STREET RECRUITMENT, estrellas, inventario y probador
Petición: «Sigue» (siguiente fase del encargo integral, puntos 20-24).
- VEX y MIRA con `build_vroid.py vex mira` (unos 4 min): 26.322 triángulos, 62 huesos y 54 animaciones cada uno.
  Retratos con `tools/portraits.tscn -- --only=face_vex,face_mira`. Exclusivas `ex_vex` y `ex_mira`
  (`skills.json`, `player.gd` → `drib_exit_t`, `match.gd` → `shot_chance`), filtradas con `Db.skill_fits`.
- Errores encontrados por el camino:
  - `var r3 :=` no infería el tipo;
  - el icono «◇» no está en la fuente (cambiado a «◎»);
  - el VESTUARIO fallaba con VEX y MIRA porque no tenían prendas en `wardrobe.json` (los modelos sí las traían).
    Lo destapó la captura del probador, y se añadió una prueba.
- Economía: `economy.json` reescrito (`recruit`, `stars`, `items`, `skill_xp`, `match`). Guardado de esquema 6
  (grados → estrellas). El límite del 12 % se redondea hacia abajo: con techo daba hasta un 14,3 % (lo cazó la
  prueba).
- Pantallas en `menu.gd`:
  - `_page_sign` (STREET RECRUITMENT), `_reveal` (presentación con `Tween`, silueta con `material_override`
    guardado y repuesto), `_confirm`, `_surprise_ask`;
  - `_page_inventory`, `_use_ask`;
  - probador en `_page_wardrobe` (`ward_spin`, `ward_zoom`) y estrellas en `_page_progress`.
- Premios del partido: `Save.match_rewards` + `hud.show_results`.
- Resultados:
  - suite completa 784 bien, 0 fallos; `--solo-v17` 106/106;
  - soak de 30 partidos: 0 problemas; mono (600 y 700): 0 problemas;
  - equilibrio en `docs/balance/v0.17_*`; capturas en `docs/media/v0.17/`.
- Web (Chromium 844x390, toques emulados):
  - recorrido portada → FICHAR → MIRA → FICHAJE SORPRESA (probabilidades) → CANCELAR → PROBAR GRATIS (entrenamiento
    con MIRA, texto «PRUEBA GRATIS … sin premios») → PAUSA → SALIR AL MENÚ (vuelve a FICHAR) → INVENTARIO →
    VESTUARIO; consola sin errores.
  - Lo que destapó: estrellas como cuadros (la fuente de símbolos no las tenía), botones de FICHAR fuera del
    panel y el balón flotando en INVENTARIO. Arreglados y comprobados en la web de nuevo.
  - Paquete de datos: 24,7 → 29,1 MB por los dos modelos; `index.wasm` e `index.js` sin cambios.
- Rama `claude/web` 21b3310; artefacto actualizado a la versión 1797529811-6d03 (solo `index.html` e
  `index.data.js`; `index.wasm` e `index.js` iguales).

## v0.22 · 2026-12-18 · Repeticiones, celebraciones, música, RIOT PASS gratis y perfil
- Blender: `cel_flex`, `cel_shh` y `cel_chest` en `blender/anims.py` (tras `cel_cool`); `render_review.py
  --celebra` para revisar las poses (`docs/media/v0.22/kai_celebraciones.png`). Los 7 personajes reconstruidos con
  `build_vroid.py` (57 animaciones; se comparó `anim_events.json` con el anterior: solo 3 nuevas, ninguna cambiada).
- Música: `tools/gen_music.py` (numpy + ffmpeg/libvorbis) → `game/assets/music/{menu,match}.ogg`. `Sfx.music()`
  con fundido; `music_want` para que vuelva al subir el volumen desde 0 (lo destapó la prueba).
- Repetición: `scripts/fx/replay.gd` (`Replay`), creada por `Match` solo con pantalla. La primera cámara miraba
  entre el aro y el jugador y, con el jugador lejos, se quedaba de espaldas a él; después se metía detrás de la
  valla. Arreglado con encuadre lateral del tramo jugador-aro (máx. 6 m) y la cámara dentro de `court.bounds`.
  Se esconden `hud` y `touch` mientras dura. `BEFORE` bajó de 2,3 a 1,6 s (se veía demasiado tiempo parado).
- RIOT PASS: `economy.json` → `riot_pass`; `Save.pass_*`; pantalla `menu._page_riotpass` (tarjetas `Tier_N`,
  `Claim_N`, `PassClaimAll`); botón «RIOT PASS» (icono `ticket` nuevo en `glyph.gd`) con aviso en la portada.
- PERFIL: `menu._profile_history` (récords + `HistoryScroll`); `Hud.mode_label`; `Save.add_history` en
  `show_results` solo cuando el partido entrega premios (no se duplica).
- Guardado: `_sanitize` limpia `pass` (XP ≥ 0, niveles enteros sin repetir) e `history` (máx. 30, solo fichas).
- VEX y MIRA no generaban mipmaps de su textura (los otros 5 sí): corregido en sus `.import`.
- Resultados:
  - `--solo-v22` 137/137; batería completa 1226 bien, 0 fallos;
  - soak de 30 partidos: 0 problemas;
  - capturas en `docs/media/v0.22/` (portada, pase, perfil, ajustes, repetición, celebración).
- Sin probar: la música de oído; la repetición en un móvil.

## v0.23 · 2026-12-18 · IA y juego: órdenes, bloqueo y continuación, fueras, mates que se salen
- Investigación de los «triples cogidos bajo el aro»: `tools/diag_threes.tscn` mostró que eran tiros desde detrás
  de la línea de fondo (z ≈ -3,7) porque el que llevaba el balón podía salir de la pista. `Court.clamp_in_court`
  en `player.gd` (solo con balón) y regla de fuera en `try_grab` y `_on_pass_arrived` (`Match._out_by`).
  Pasó de 7 a 2 de ~150 (los 2 restantes son tapones legales).
- Mates: `Match.dunk_miss_chance` y `_dunk_miss` (tiro fallado con `touched_rim`, cuenta como intento).
- Regates: `on_drib_cut` calcula el grado con lo que se pasa del umbral; `lose_balance(dur, dir, grade)`;
  dibujo distinto por grado en `player_visual.gd`.
- `PlayerVisual.blend_for(from, to, asked)` para el tiempo de mezcla de las animaciones.
- IA (`team_ai.gd`): `clutch`, `reserve`, `tired`; órdenes (`give_order`, `ORDER_NAMES`, `_order_for`);
  bloqueo y continuación (planes `screening` → `roll` / `pop`, `_three_spot`, pase con `pnr_pass`).
- Mandos (`touch_controls.gd`): botón «order», menú con 3 botones, teclas 1-3; el aviso usa el nombre del
  personaje (la captura mostraba el nombre interno «P0_1_rocco»; corregido).
- Gancho más castigado con defensor cerca; `data/rating.json` con pesos por posición para el PF.
- `tools/balance.gd`: energía, «modelo %» por tipo de tiro, mates que se salen y bloqueo y continuación.
- Resultados:
  - `--solo-v23` 50/50; batería completa 1276 bien, 0 fallos;
  - equilibrio (40 partidos): de 2 54 %, gancho 52 %, triple 35 %, 28,4 puntos, 3,8 bloqueos y continuación;
  - capturas en `docs/media/v0.23/` (órdenes, corte, pide el balón, tobillos rotos, mate que se sale).
- Sin probar: las órdenes con el dedo; nada en un móvil real.

## v0.24 · 2026-12-18 · Contenido: ZURI (ICON), OMEN (SECRET), 3 canchas, regates variantes y prendas

### Hecho
- Canchas UNDERPASS, PARK y SUNSET BEACH (`blender/build_court.py`, `blender/textures.py`, `data/courts.json`).
- ZURI (ICON, 750 gemas) y OMEN (SECRET, 4 retos): modelos VRoid retocados (`blender/vroid_cast.py`,
  `build_vroid.py`), retratos, datos, 8 prendas cada uno, habilidades exclusivas «Sangre fría» y «Manos de sombra»
  (`Match.clutch_time`, `shot_chance`, `try_steal`).
- Retos SECRET: `economy.json → recruit.secret`, `Save.secret_challenges / secret_ready / claim_secret`,
  contador `ankles3` en `quest_tracker.gd`, página de fichajes con progreso y botón CONSEGUIR.
- Regates dcross, hesicross y legscross (`blender/anims.py`, `data/dribbles.json → variants`,
  `Player.drib_variant`) con habilidades x_doble, x_amago y x_tijera.
- `menu.gd` partido en `menu_core.gd`, `menu_modes.gd` y `menu.gd`.
- `tools/export_web.sh`: barra de carga real. `docs/ONLINE.md`: requisitos y costes del online.

### Cómo se comprobó
- `tools/check.tscn`: 0 errores. `--solo-v24`: 72 bien. Batería completa (`--sims=6`): ver CHANGELOG.
- Soak de 30 partidos: 0 problemas. Mono: 0 problemas. Equilibrio de 40 partidos: ver DESARROLLO §17.
- Capturas `tools/shots_v24.tscn` revisadas (`docs/media/v0.24/`).

### No comprobado
- Nada en un móvil real. Los retos de OMEN no los ha cumplido una persona. Los regates nuevos no se han visto en
  movimiento a ojo.

## 2026-12-18 · v0.25 · PROJECT REBORN, fases A y B
### Hecho
- `game/tools/char_lab.gd` y `.tscn`: laboratorio y auditoría.
  - 12 vistas, tabla de proporciones con referencias humanas, fotogramas con contactos y esqueleto.
  - `PlayerVisual.make_material` extraído para usar el mismo material que el juego.
- Auditoría «antes» de los 9; los hallazgos están en `docs/REBORN_AUDIT.md`.
- `blender/build_vroid.py`:
  - `_retarget_limbs`;
  - `girth`, `torso_w` y `torso_d` en `shape_body`;
  - zapatillas con `cr_side` en `add` y `_transfer`, con respaldo al pie propio;
  - pantalón con menos vuelo y bajo rematado.
- `blender/vroid_cast.py`: complexión de los 9 por posición.
- `blender/anims.py`: `DEFENSE` y `defense()` nuevos; `keys_anim` con cúbica monótona y `LAG`.
- Los 9 reconstruidos e importados; retratos regenerados (`tools/portraits.tscn`).
### Cómo se probó
- `check.tscn`: 0 errores.
- Batería completa: 1381 bien, 0 fallos.
- Soak de 30 partidos: 0 problemas. Mono: 0 problemas.
- `balance.tscn --n=40`: sin cambios raros.
- A ojo:
  - hojas de auditoría de los 9 (`docs/media/reborn/`);
  - fotogramas de defensa de los pies de KAI y ROCCO;
  - tiro de KAI fotograma a fotograma;
  - capturas en partido (GREEN PARK) y en PERSONAJES (`tools/shots_v24.tscn`).
### No probado
- Móvil real.
- Web en Safari (solo Chromium de escritorio con toques emulados; artefacto actualizado a 1797564644-b461).
- El resto de animaciones con la interpolación nueva, una a una.

## 2026-12-18 · v0.26 · Reborn: caras propias y estilos de movimiento
### Hecho
- `build_vroid.py`: `_sculpt_face` (ojos, inclinación, mandíbula, barbilla, cejas, pómulos; protege la nuca y la
  costura del cuello). Primer intento casi invisible (9 mm máximo): el factor de la parte delantera anulaba los
  lados; corregido.
- `vroid_cast.py`: `face` para los 9; ZURI con mechones generados (`hair="buzz"` + `spikes`).
- `anims.py`:
  - `DRIB_BODY` más bajo;
  - `STYLES`, `style_params` y `styled`;
  - `definitions(rig, style)` con poses base locales por estilo;
  - balanceo en `idle_ball`, rebote, braceo y giro en `run` y `run_ball`, remate del tiro.
- `build_vroid.py` lee el estilo de `game/data/characters.json`.
- `data/styles.json`, `Db.style_of` y línea ESTILO en PERSONAJES. Pruebas `tests/tests_reborn.gd`.
- Los 9 reconstruidos y retratos regenerados.
### Cómo se probó
- `check.tscn`: 0 errores.
- `--solo-reborn`: 63 bien.
- Batería completa: 1444 bien, 0 fallos.
- Soak de 30 partidos y mono: 0 problemas.
- Capturas de caras (antes y después) y del bote de los 9.
### No probado
- Móvil real.
- Las diferencias de estilo en partido real (solo en el laboratorio).

## 2026-12-18 · v0.28 · RIOT POWER (Reborn, fase D) y jugadores con más vida
### Qué
- Petición de la persona: «que tenga cada uno un poder que acumule haciendo cosas en el partido tipo moviéndose
  etc y cuando ya llegue que pueda utilizar ese poder», con «animaciones de poder súper guapas», y jugadores
  que no sean «npc tan básicos».
- `data/powers.json` y `scripts/match/riot_power.gd` (`RiotPower`): carga, activación, efectos por tipo
  (`shot`, `dunk`, `dribble`, `steal`, `wall`), IA (`_ai_try`, `_ai_follow`).
- Ganchos: `match.gd` (`power`, `_init_power`, `step`, `_log`, `shot_chance`, `_launch`, `try_block`,
  `dunk_slam`, `try_grab`, `on_drib_cut`, `_on_scored`, congelación en `_physics_process`), `player.gd`
  (`power`, `power_on`, velocidad, `can_dunk`, `drib_cost`, `begin_shot`), `intent.gd`, `human_input.gd`,
  `db.gd` (acción `power`).
- Imagen: `hud.power_cutin` y barra del poder, `player_visual._power_fx` (aura con `hollow` en
  `shaders/aura.gdshader`, anillo, chispas, resto de 0,9 s), `ball.set_power_trail`, `play_fx` (`power_on`,
  `power_score`, `quake`, `blink`), botón PODER en `touch_controls.gd`.
- Vida: `player_visual._look` (cuello y cabeza), `_calling` + animación `call_ball`, `power_up`; la IA con
  forma de tiro por posición (`match._equip_skills`).
- Menú: pestaña PODER en MOVIMIENTOS, línea en PERSONAJES, NEWS, TIPS, versión.
- Herramientas: `tools/shots_v28.tscn` (`--cids=`, `--life`), `tools/balance.tscn -- --no-powers`.
- Las pruebas antiguas que usan `_hm` van sin poderes salvo que pidan `powers` (para no cambiar su azar).
### Por qué así
- Toda la lógica del poder en una clase; el partido solo pregunta «¿tiene activo un poder de este tipo?».
- La IA carga al 60 % para que un partido de 3 minutos no sea una presentación detrás de otra.
- Fallo encontrado al revisar las capturas: BRICK lanzaba TERREMOTO parado y el juego le hacía un tiro en
  suspensión (el mate exigía ir hacia el aro). Arreglado en `begin_shot`.
### Cómo se probó
- `check.tscn`: 0 errores.
- `--solo-v28`: 85 bien. Batería completa: 1554 bien, 0 fallos.
- Soak de 30 partidos y mono: 0 problemas.
- `balance.tscn` con y sin poderes (40 partidos cada uno): ver CHANGELOG.
- Capturas `tools/shots_v28.tscn` de los 9 poderes y `--life`; animaciones nuevas en el laboratorio (KAI).
- Web exportada y probada en Chromium con toques emulados (`?debug=1&pow=1` llena las barras): PODER funciona,
  0 errores.
### No probado
- Móvil real. Mando.
- `call_ball` y `power_up` a ojo en los otros 8 personajes.
- Equilibrio con una persona jugando.
