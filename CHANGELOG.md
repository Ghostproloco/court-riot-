# Cambios

## v0.28 · 2026-12-18 · RIOT POWER (Reborn, fase D) y jugadores con más vida
- **RIOT POWER: un poder por personaje** (`data/powers.json`, `scripts/match/riot_power.gd`):
  - la barra se llena **jugando**: moverse (0,003 por metro), defender encima del rival, anotar, triple, mate,
    asistencia, robo, tapón, rebote, tobillos rotos y cada regate; la IA carga al 60 %;
  - con la barra llena se lanza con el botón **PODER** (táctil, junto a REGATE), la tecla **E** / **F** o el
    botón Y del mando; la IA lo lanza sola cuando la jugada lo pide;
  - al lanzarlo: pausa dramática de 0,55 s, **presentación a pantalla** (franja en diagonal con el retrato, el
    nombre del poder y su grito, en el color del poder; el del rival entra por el otro lado), pose de poder,
    aura de llamas, anillo y chispas mientras dura, y estela de fuego en el balón en los tiros;
  - los nueve poderes:
    - KAI · RELÁMPAGO: 6 s a más velocidad, regates sin gasto y el primero rompe los tobillos (grado 3);
    - VEX · GOLPE DE MANO: 6 s; roba seguro a quien lleve el balón a menos de 2,3 m;
    - NOVA · SUPERNOVA: el próximo tiro casi no falla (93 %) y no se puede taponar;
    - OMEN · ECLIPSE: desaparece y reaparece junto al que lleva el balón (hasta 5,5 m) para quitárselo;
    - GHOST · TIRO FANTASMA: un tiro sin tapón posible, hasta 10,5 m;
    - MIRA · LLUVIA DE ESTRELLAS: dos tiros seguidos con poder;
    - ZURI · SANGRE HELADA: 8 s, hasta tres tiros sin que la presión cuente;
    - BRICK · TERREMOTO: mate desde 5,4 m, sin tapón ni fallo, con una onda que tumba a los defensores cercanos;
    - ROCCO · MURALLA: 8 s; salta solo a cada tiro cercano, tapona lo que toca y coge los rebotes desde más lejos;
  - hay poderes en los partidos (y en STREET LAB, donde la barra carga 8 veces más deprisa para probar); **no**
    en entrenamientos, concursos ni desafíos con guion (`cfg.powers` lo fuerza);
  - barra del poder en el marcador del jugador (encima de la energía) y anillo de «listo» a los pies.
- **Menú**: pestaña **PODER** en MOVIMIENTOS (descripción, cómo usarlo y PROBAR con la barra llena) y línea
  RIOT POWER en PERSONAJES.
- **Jugadores con más vida**:
  - la cabeza y el cuello **siguen el balón**; el que lo lleva mira al defensor que tiene cerca o al aro
    (`PlayerVisual._look`, hasta 60° a cada lado);
  - los compañeros **piden el balón** con el brazo arriba cuando están solos (animación nueva `call_ball`);
  - pose de poder nueva (`power_up`);
  - la IA tira con su forma: exteriores RÁPIDO, interiores ALTO (en dificultad fácil, la de serie).
- **Pruebas nuevas**: `tests/tests_v28.gd` (`--solo-v28`): datos, dónde hay poderes, carga, activación, cada tipo
  de poder, partidos enteros, presentación con imagen, animaciones nuevas en los 9 y límites de la mirada.
- **Equilibrio** (IA contra IA, 40 partidos, `tools/balance.tscn`; con `--no-powers` para comparar):
  - puntos por partido 28,2 → 30,1; tiro de campo 45 % → 48 %; triples 32 % → 35 %;
  - robos 4,4 → 5,0; tapones 1,7 → 2,2; mates que se salen 42 → 24.
- Comprobado:
  - batería completa: 1554 bien, 0 fallos (`--solo-v28`: 85);
  - soak de 30 partidos y mono: 0 problemas;
  - capturas de los 9 poderes (presentación, aura, efecto) revisadas a ojo; así apareció un fallo (BRICK lanzaba
    TERREMOTO parado y acababa tirando en suspensión) que quedó arreglado;
  - `call_ball` y `power_up` revisadas fotograma a fotograma en KAI; la mirada, en capturas de un 3c3;
  - web en Chromium de escritorio con toques emulados (844×390): el botón PODER lanza RELÁMPAGO, sale la
    presentación y el aura, 0 errores de consola (`docs/media/reborn/v28_web_toques.jpg`).
- No comprobado: móvil real (iPhone o Android); mando; el gesto de pedir el balón y la pose de poder a ojo en
  los otros 8 personajes (solo que existen); equilibrio con una persona jugando.

## v0.27 · 2026-12-18 · PROJECT REBORN: formas de tiro por nivel, pantalla MOVIMIENTOS y caída de «tobillos rotos» (fase C, segunda parte)
- **Formas de tiro por nivel del personaje** (`data/moves.json → shots`):
  - CLÁSICO (nivel 1): el de siempre;
  - RÁPIDO (nivel 3): casi sin flexión, el balón sale desde la frente; ritmo ×1,12 y acierto base ×0,97;
  - ALTO (nivel 5): flexión profunda y suelta por encima de la cabeza; presión del defensor ×0,85 y ritmo ×0,93;
  - animaciones nuevas `shoot_quick` y `shoot_high` en los 9 (`blender/anims.py`), con los mismos tiempos de
    despegue, suelta y caída que `shoot`;
  - se equipa una por personaje y se guarda (`Save.shot_form`, `set_shot_form`); los guardados antiguos se
    completan solos;
  - si el nivel no llega (o el guardado se toca a mano), se juega con la forma de serie.
- **Pantalla MOVIMIENTOS** (`menu._page_moves`, botón en PERSONAJES y en HABILIDADES):
  - pestañas TIROS, REGATES y MATES;
  - vista previa con la animación real del personaje;
  - TIROS: candado por nivel, EQUIPAR y PROBAR (abre STREET LAB con esa forma);
  - REGATES: los de serie de su posición y los que da una habilidad (con enlace a HABILIDADES);
  - MATES: catálogo de 7 mates y cuándo sale cada uno (`data/moves.json → dunks`).
- **«Tobillos rotos» (grado 3) con caída propia** (`ankle_fall` y su espejo): el pie resbala, cae sobre la
  rodilla, apoya la mano y se levanta. Los grados 1 y 2 siguen con el tropiezo de siempre. La duración no cambia
  (0,91 s), así que el juego no cambia.
- **Pruebas nuevas** en `tests/tests_reborn.gd` (`--solo-reborn`): formas de tiro (datos, desbloqueo por nivel,
  guardado antiguo, ritmo, presión y suelta en partido) y caída (existe en los 9, cabe en el grado 3 y se
  reproduce solo en el grado 3).
- Comprobado:
  - batería completa: 1469 bien, 0 fallos (`--solo-reborn`: 88);
  - soak de 30 partidos y mono: 0 problemas;
  - formas de tiro y caída revisadas a ojo en KAI (y la caída en ROCCO), fotograma a fotograma;
  - pantalla MOVIMIENTOS en capturas y PROBAR abre STREET LAB con la forma elegida (comprobado con la herramienta
    `tools/shots_v27.tscn`);
  - versión web en Chromium de escritorio: carga y partido con toques emulados, 0 errores.
  - **No probado en un móvil real.**

## v0.26 · 2026-12-18 · PROJECT REBORN: caras propias y estilos de movimiento (fase C, primera parte)
- **Caras propias** (`_sculpt_face` en `blender/build_vroid.py`, parámetros `face` en `vroid_cast.py`):
  - cada personaje cambia el tamaño y la inclinación de los ojos, la mandíbula, la barbilla, las cejas y los pómulos;
  - la unión con el cuello no se toca, así que no se abre ningún hueco;
  - ROCCO y BRICK, mandíbula ancha y ojos pequeños; GHOST y OMEN, mirada afilada; NOVA y MIRA, ojos grandes.
- **ZURI, peinado nuevo**: mechones generados peinados hacia atrás (antes, una melena con cinta que parecía un casco).
- **Regate de reposo más bajo** y con la base más ancha.
- **Estilos de movimiento por personaje**:
  - 7 estilos: TECHNICIAN, SHOWMAN, SNIPER, ACROBAT, POWER, GUARDIAN y FLOW
    (`data/styles.json`, `characters.json → style`, `STYLES` en `blender/anims.py`);
  - cambian la postura, el bote, la carrera (rebote, braceo y giro del tronco), la defensa y el gesto del tiro;
  - **no cambian los tiempos** de los eventos: el juego es igual de justo para todos;
  - se ven en PERSONAJES.
- **Pruebas nuevas** (`tests/tests_reborn.gd`, `--solo-reborn`, 63): proporciones de los 9 modelos con referencias
  humanas, estilos válidos y mismos tiempos de eventos en los 9.
- Comprobado:
  - batería completa: 1444 bien, 0 fallos;
  - soak de 30 partidos y mono: 0 problemas;
  - caras de los 9 y bote de los 9 revisados en capturas.
  - **No probado en un móvil real.**

## v0.25 · 2026-12-18 · PROJECT REBORN, fases A y B: auditoría y nuevo estándar de los 9 personajes
- **Laboratorio de personajes** (`game/tools/char_lab.tscn`, no es parte del juego).
  - Modo interactivo con esqueleto, contactos, eventos y fotograma a fotograma.
  - Auditoría de 12 vistas por personaje y validación anatómica con referencias humanas.
  - Informe en `docs/REBORN_AUDIT.md` con capturas de antes y después en `docs/media/reborn/`.
- **Proporciones corregidas en los 9**:
  - El brazo era más corto que el antebrazo (relación 1,13; ahora ~0,83, como en una persona).
  - El muslo era corto y la pierna larga: la rodilla ahora está en su sitio.
  - La envergadura pasa de 0,90-0,98 a 0,97-1,07 veces la estatura.
- **Complexión según la posición**: ROCCO y BRICK, anchos y fuertes (espalda, cuello, brazos y manos);
  bases y escoltas, fibrosos; aleros con más envergadura.
- **Zapatillas**: ya no se estiran de un pie al otro al separar las piernas (pasaba en defensa y regates).
- **Pantalón**: menos vuelo por dentro y el bajo rematado con el color secundario.
- **Defensa nueva**: base ancha, cadera baja, espalda inclinada y cabeza arriba. Una mano alta delante y la
  otra baja y abierta; el peso pasa de un pie al otro (antes, pose casi en T con las rodillas rectas).
- **Animaciones más naturales**: las 41 animaciones con claves usan curvas con velocidad continua (ya no se paran
  todas las partes a la vez en cada clave). El tronco y la cabeza llegan un poco después (solape).
- Retratos del menú regenerados con los cuerpos nuevos.
- Comprobado:
  - batería completa: 1381 bien, 0 fallos;
  - soak de 30 partidos y mono: 0 problemas;
  - equilibrio de 40 partidos sin cambios raros;
  - revisado a ojo en las hojas de auditoría de los 9 y fotograma a fotograma en defensa (pies) y tiro.
  - **No probado en un móvil real.**

## v0.24 · 2026-12-18 · Contenido: 3 canchas, ZURI (ICON), OMEN (SECRET), 3 regates nuevos
- **3 canchas nuevas** hechas en Blender por script (ya son 6, todas con las mismas medidas):
  **UNDERPASS** (bajo un paso elevado, de noche, pilares con grafiti y luz de sodio), **GREEN PARK** (parque por
  la mañana: césped, árboles, fuente, quiosco) y **SUNSET BEACH** (playa al atardecer: arena, mar, palmeras,
  torre de socorrista y sombrillas). Texturas propias generadas (`blender/textures.py`).
- **ZURI** (categoría **ICON**, 750 gemas): alera veterana. Exclusiva **Sangre fría**: con el reloj quemando
  (últimos 20 s o posesión por debajo de 4 s) +5 % de acierto y la presión del defensor le pesa un 25 % menos.
- **OMEN** (categoría **SECRET**): escolta. **No se compra**: en FICHAR muestra 4 retos con su progreso (30 robos,
  5 «tobillos rotos», 3 partidos ganados al final y 16 desafíos del STORY MODE) y al cumplirlos se CONSIGUE gratis.
  Exclusiva **Manos de sombra**: +5 % de robo y esprint de 1,2 s tras robar. A veces sale de rival (escolta).
- Los dos con modelo de Blender (bases CC0 de VRoid retocadas), sus 8 prendas y salen en KING OF THE COURT.
- **3 regates nuevos** que se equipan con una habilidad (salen con la misma dirección del joystick):
  **DOBLE CRUCE** (el crossover cruza dos veces), **AMAGO Y CRUCE** (la hesitación termina en crossover) y
  **TIJERA** (entre las piernas y crossover de vuelta). Animados en Blender para los 9 personajes. La IA los usa
  si lleva la habilidad. La rueda de regates muestra el icono del variante.
- **Barra de carga real en la web**: porcentaje y MB del paquete y del motor (antes, una barra sin avance).
- Técnico: `menu.gd` partido en tres archivos (`menu_core.gd`, `menu_modes.gd`, `menu.gd`).
- Documento nuevo: `docs/ONLINE.md` con lo que haría falta para jugar online y sus costes (no se activa nada).
- Comprobado: `--solo-v24` 72 bien; batería completa 1381 bien, 0 fallos; soak de 30 partidos y mono sin
  problemas; equilibrio de 40 partidos (28,8 puntos por partido). **No probado en un móvil real.**

## v0.23 · 2026-12-18 · IA y juego: órdenes, bloqueo y continuación, fueras, mates que se salen
- **ÓRDENES a los compañeros**: botón nuevo sobre el joystick (teclas 1, 2 y 3) con el balón en tu equipo.
  **PANTALLA** (el compañero más cercano viene a bloquear a tu defensor y luego rueda o se abre), **CORTE** (tu mejor
  finalizador corta al aro y pide el balón) y **ABRIR** (los compañeros se van a las esquinas y alas). Dura 8 s
  (ABRIR, 14 s). El menú se cierra solo a los 3 s.
- **El compañero que pide el balón se marca en verde** (anillo) durante 1 s.
- **La IA juega bloqueo y continuación**: tras la pantalla, los interiores ruedan al aro y los tiradores se abren
  al triple; quien lleva el balón se lo pasa si queda libre. Medido: 3,8 por partido.
- **La IA guarda energía**: no esprinta por debajo de una reserva (más baja en los últimos 20 s o con la posesión
  a punto de acabar); cansada, pasa antes y regatea menos. En defensa superada, esprinta para recuperar.
- **Con el balón ya no te sales de la pista.** Antes un jugador podía ir con el balón por detrás del tablero y
  tirar desde allí (eran los «triples cogidos bajo el aro»). Además, **coger un balón suelto o recibir un pase
  pisando fuera es fuera**: saque para el rival.
- **Los mates se pueden salir** con un defensor encima (de 1 % a 45 %, según la defensa, el mate y la fuerza):
  el balón golpea el hierro y sale rebotado. Aviso «¡SE SALE!».
- **Desequilibrio por grados** al regatear: «¡LO DEJA ATRÁS!» (ligero), «¡DESEQUILIBRADO!» y «¡TOBILLOS ROTOS!»
  (resbala, baja el cuerpo y tarda más en volver).
- Transiciones de animación con tiempos según el tipo (los cambios bruscos más rápidos, salir de una caída o de
  una celebración más suave).
- El tiro de dos bajaba demasiado poco con un defensor cerca: ahora 54 % (antes 63-65 %). Gancho 52 %.
- La valoración del MVP cuenta más los rebotes, pantallas y bloqueos de rebote del PF.

## v0.22 · 2026-12-18 · Repeticiones, celebraciones, música, RIOT PASS gratis y perfil
- **Repetición de los mates** y alley-oops: a cámara lenta (×0,5), desde una cámara baja que encuadra la carrera
  y el aro y gira despacio, con bandas negras. Graba los últimos 4 s (posición, giro, animación y su punto, balón)
  y repite 1,6 s antes del mate y 0,8 s después. El partido se para mientras dura (no corre el reloj) y se esconden
  el marcador y los mandos. **Tocar la pantalla la salta.** Se apaga en AJUSTES → REPETICIONES. No graba sin
  pantalla (pruebas, simulaciones) ni en el entrenamiento (salvo el concurso de mates).
- **3 celebraciones nuevas** hechas en Blender para los 7 personajes: **Bíceps** (`cel_flex`), **Silencio**
  (`cel_shh`, dedo en los labios) y **Corazón** (`cel_chest`, golpe en el pecho y señalar). Solo estéticas.
- **Música propia** generada con `tools/gen_music.py` (numpy + ffmpeg): menú (86 BPM, re menor, 44,7 s) y partido
  (98 BPM, mi menor, 39,2 s), en bucle sin corte y con fundido al cambiar. Volumen en AJUSTES → MÚSICA.
- **RIOT PASS gratis** (botón nuevo en la barra de la portada, con aviso de niveles por recoger): «TEMPORADA 1 ·
  ASFALTO», 30 niveles de 350 XP que se llenan con la misma XP de cuenta que ya ganas jugando. Monedas, gemas,
  objetos de la bolsa y las 3 celebraciones (niveles 5, 15 y 25). RECOGER por nivel o RECOGER TODO. **No hay
  pase de pago ni compras**; cada nivel se cobra una vez aunque se toque el guardado.
- **PERFIL** ampliado: récords (mejor partido, MVP, personaje favorito, nivel del pase, celebraciones) e
  **historial de los 30 últimos partidos** (modo, formato, personaje, marcador, rival, fecha, tus números, MVP).
- Guardado: `pass` (xp, niveles recogidos) e `history`, limpiados al cargar; ajustes `music` y `replays`.
- VEX y MIRA ahora generan mipmaps de su textura (como los otros 5).

## v0.21 · 2026-12-18 · STORY MODE de 8 capítulos × 5 desafíos
- La carrera pasa a llamarse **STORY MODE** y tiene **8 capítulos y 40 desafíos** (antes 2 y 10). Capítulos nuevos:
  3 EL MUELLE DE PIER 9, 4 LA AZOTEA DE SKYLINE, 5 LA COPA DEL RÍO, 6 NOCHE DE APAGÓN, 7 LA LIGA DE LA CIUDAD y
  8 LEYENDA DEL ASFALTO. Cada uno con su organizador, su historia y una final con gemas y objetos.
- **Tipos de desafío**: concurso de triples con meta de puntos (FÁCIL 14, NORMAL 17, DIFÍCIL 20), concurso de mates
  con meta para el mejor mate (34 / 40 / 45), **final ajustado** (empiezas perdiendo o ganando por poco con 20-40 s
  y el empate es derrota), defensa con límite de puntos, 1 contra 1 a 7, objetivos y finales.
- **Reglas por desafío**: cancha, equipo rival temático, nivel de la IA, marcador inicial, canastas de 1 y 2,
  triple de 4, mate de 3, posesión de 8 s, energía máxima del 50-60 %, sin habilidades o sin talentos.
- **Objetivos nuevos**: desequilibrios (`ankles`), bloqueos de rebote ganados (`boxouts`), pantallas que frenan
  (`screens`), límite de triples del rival (`opp_threes`).
- La pantalla tiene 8 pestañas (con ✓ al completar un capítulo) y muestra el tipo, las reglas y un consejo.
- Los concursos de la historia guardan el intento y dan la recompensa del desafío una sola vez; no dan los
  trofeos del modo. En el de mates nadie te elimina antes de 4 intentos y se supera en cuanto un mate llega a la meta.
- El «mono» elige mates al azar en DUNK BATTLE y descuenta el marcador inicial al comprobar los puntos.

## v0.20 · 2026-12-18 · Fase 4 del encargo (3): STREET LAB, CUSTOM MATCH y misiones de modos
Detalle en `docs/MODES.md`.
- **STREET LAB** (MODOS): laboratorio sin premios con cualquier personaje (los no fichados, prestados), hasta 3
  habilidades de su posición a nivel 1-3 (también bloqueadas), defensor (ninguno, maniquí, IA normal o difícil),
  situación (frontal, ala, poste bajo, contraataque) y energía infinita o real. Repeticiones que se recolocan
  solas y un panel con números: calidad de cada regate, si el defensor lo leyó o perdió el equilibrio, veredicto,
  presión y probabilidad de cada tiro, habilidades activadas y resumen de la sesión.
- **CUSTOM MATCH** (MODOS): partido a medida que cambia las reglas de verdad: formato, cancha, valor de las
  canastas (2 y 3 / 1 y 2 / 2 y 4), valor del mate, a cuánto se gana, tiempo, reloj de posesión (8 / 12 / 24 s),
  nivel y estilo de la IA, habilidades y talentos sí o no, energía máxima de los 6 jugadores.
- **Misiones y logros de los modos**: 5 misiones diarias y 5 logros nuevos (jugar y ganar modos, puntos de
  concurso, puntos de jueces, LAST SHOT, concursos ganados).
- El partido acepta `pts_two`, `shot_clock`, `skill_lv` y `energy_cap_all` en la configuración.
- MODOS tiene ahora 12 tarjetas.

## v0.19 · 2026-12-17 · Fase 4 del encargo (2): concursos, supervivencia y draft
Cuatro modos nuevos en MODOS, todos offline contra la IA. Detalle en `docs/MODES.md`.
- **TRIPLE CONTEST**:
  - 5 posiciones × 5 balones; el último de cada carro es RIOT (2 puntos), el tercero de la frontal es la
    ESTRELLA (3) y eliges una posición RIOT entera;
  - EN LLAMAS: tras 3 aciertos seguidos, 3 balones a +1;
  - contra el reloj (65 / 50 / 42 s según la dificultad); el tiro en el aire con la bocina cuenta;
  - 3 tiradores de la IA, récord por dificultad, trofeos y premios.
- **DUNK BATTLE**:
  - antes de cada intento eliges mate (dos manos, a una mano, hachazo, molino) y si quieres alley-oop;
  - 5 jueces: finalización, dificultad, ejecución, variedad y tiempo (máximo 50). Un tiro, un alley fallido o
    12 s sin machacar es nulo. Repetir el mismo mate baja la variedad a 5 y luego a 0, y a la tercera la
    dificultad cuenta la mitad;
  - clasificación (pasan 2 de 4) y final contra 3 matadores de la IA.
- **SURVIVAL COURT**: partidos 3x3 seguidos contra la IA cada vez mejor; el cansancio baja la energía máxima de
  cada jugador de un partido a otro (barras en pantalla) y no se puede recuperar pagando; hitos a 2, 4, 6 y 8.
- **DRAFT CHALLENGE**: eliges 3 personajes entre cartas al azar (los no fichados vienen prestados) y hay que
  ganar 3 partidos seguidos.
- Salir a mitad de un partido de SURVIVAL o DRAFT cuenta como derrota (se avisa al pausar).
- El jugador guarda la energía gastada por partido (`energy_used`) y puede tener una energía máxima
  (`energy_cap`).
- En DUNK BATTLE se puede machacar desde 3,9 m (en el partido, 3,3 m): con el dedo y esprintando, la ventana
  normal se cruza en medio segundo.
- Arreglos: el cartel inicial muestra el nombre del concurso en vez de «COURT RIOT · BLOCK 7»; en los concursos
  no salen «CHECK BALL» ni el silbato entre intentos; en DUNK BATTLE no sale el aviso «¡MATE DE…! +2»; el reloj
  del concurso de triples ya no marca 0:00 antes de tiempo.

## v0.18 · 2026-12-17 · Fase 4 del encargo integral: modos offline
Todos los modos se juegan contra la IA en el dispositivo. No hay jugadores humanos, perfiles conectados,
emparejamiento ni clasificaciones mundiales, y las pantallas lo dicen. Detalle en `docs/MODES.md`.
- **MODOS**, botón nuevo en la portada, con acceso a cada modo y su estado.
- **STREET LEAGUE** (liga offline):
  - 13 divisiones, de BRONCE III a LEYENDA, con la IA del 8 % al 112 % y cada vez más estilos de rival;
  - puntos de liga: +30 por victoria (+10 si es amplia), −10 por derrota; con 100 subes de división;
  - no se baja de división; premio de ascenso y un reto por división, que se paga una vez.
- **RIOT CUP**:
  - torneo de 8 equipos (cuartos, semifinal y final) con cuadro barajado y guardado entre partidos;
  - resultados coherentes en los cruces de la IA;
  - 3 dificultades (copa de bronce, plata y oro), premios de semifinalista, finalista y campeón, vitrina de
    trofeos y ABANDONAR COPA.
- **KING OF THE COURT**:
  - 1 contra 1 en racha: el rival cambia en cada partido y la IA sube del 20 % al 112 %;
  - récord personal e hitos a 3, 5, 10, 15 y 20 victorias, que se cobran una sola vez;
  - salir o reiniciar a mitad de partido cuenta como derrota (se avisa).
- **LAST SHOT**: 20 finales de partido con marcador, tiempo y balón ya decididos; por ejemplo, triple o nada,
  aguantar la última defensa, robar y anotar, rebote ofensivo, asistencia ganadora, mate final, tapón, contra
  gigantes o tiradores, el pívot decide, la tiradora y la remontada. Sin prórroga (el empate es derrota). Al
  principio hay 5 abiertas.
- **RIVAL NIGHT**: 7 equipos temáticos (TIRADORES, GIGANTES, REGATEADORES, DEFENSORES, VELOCISTAS, MATADORES y
  ASISTENTES) en 3 dificultades. La primera victoria contra cada estilo da premio.
- **EVENTO DE HOY**:
  - lunes, entrenamiento especial; martes, noche de triples (el triple vale 4); miércoles, desafío defensivo;
    jueves, noche de regates; viernes, RIOT NIGHT (el mate vale 3); sábado, gran torneo (gana en la RIOT CUP);
    domingo, KING OF THE COURT (3 seguidas);
  - **tema de la semana**: 12 temas hechos con modificadores de reglas (valor del triple o del mate, sin
    habilidades, sin talentos, personaje prestado, remontada, rebotes, cancha, veteranos);
  - premio una vez por día; cambiar la fecha no bloquea nada.
- **IA de nivel continuo** (`TeamAI.set_level`, de 0 a 1,15) y **estilos de equipo** (`set_style`): solo cambian
  decisiones, nunca las físicas. Los partidos normales no cambian.
- **Canasta sobre la bocina**, en todos los partidos: si el tiempo se acaba con el tiro en el aire, se espera a ver
  si entra.
- Reglas especiales que entiende cualquier partido: `pts_three`, `pts_dunk` y `score` (marcador inicial).
- La pantalla de resultados de un modo muestra el avance del modo y el botón SIGUIENTE. MENÚ vuelve al modo.
- El marcador y los resultados llevan el nombre del equipo rival.
- Pruebas: `tests/tests_v18.gd` (114). Capturas: `tools/shots_v18.tscn`.

## v0.17 · 2026-12-17 · Fase 3 del encargo integral: STREET RECRUITMENT, estrellas, inventario y probador
- **Personajes nuevos** (modelos VRoid CC0 de base, generados con `blender/build_vroid.py`):
  - **VEX** #0, base ELITE, 1,88 m, cresta cian. Exclusiva «Primer paso»: la salida del regate dura más y la
    bandeja justo después entra mejor.
  - **MIRA** #24, alera ELITE, 1,82 m, coletas fucsia. Exclusiva «Mira lejana»: más acierto en triples y menos
    castigo desde muy lejos.
  - Las habilidades exclusivas solo las puede equipar su personaje (`Db.skill_fits`).
  - El rival a veces los trae (VEX de base, MIRA de alera).
  - Tienen sus 8 prendas en el VESTUARIO.
- **STREET RECRUITMENT** (FICHAR):
  - lista con retrato, categoría y precio, y el personaje en 3D con animación de presentación;
  - ficha con posición, categoría, altura, 10 barras de atributos, especialidades (3 mejores + texto),
    debilidades (2 peores), habilidad exclusiva o de firma, precio y estado;
  - **PROBAR GRATIS** (entrenamiento libre sin premios; al salir vuelves a FICHAR);
  - FICHAR con confirmación;
  - presentación que se puede saltar: posición → silueta con la luz de su categoría → nombre letra a letra → pose y
    sonido → «¡FICHADO!».
  - Precios: STREET 150 gemas (o 4.000 monedas), PRO 300 (o 8.000), ELITE 500, ICON 750 y SECRET por desafíos.
- **Fichaje sorpresa** de 100 gemas:
  - solo STREET y PRO que no tienes (sin duplicados), con las probabilidades a la vista;
  - confirmación antes de cobrar y sin animaciones de «casi»;
  - sin regalo de bienvenida (el directo sí);
  - se desactiva si no queda nadie o con `recruit.surprise.enabled`.
- **Estrellas 1-5** en lugar de los grados C/B/A/S (el guardado se migra: C=1, B=2, A=3, S=4):
  - nivel máximo 10/15/20/25/30;
  - ascensos de 1.500, 3.500, 7.000 y 12.000 monedas;
  - +0/2/4/6/8 a todo.
  - **Límite de progresión:** estrellas + talentos ≤ 12 % del atributo base, y nunca más de 99.
- **INVENTARIO** (nuevo botón en la barra):
  - bebida pequeña 250 XP (200 monedas), bebida grande 1.000 XP (750), balón 500 XP de habilidad (400) y manual
    táctico nuevo, 1.000 XP de habilidad (800);
  - rareza, descripción e icono; usar 1 o «lo que sirve», con confirmación;
  - nunca se gasta un objeto que no sirve ni hay cantidades negativas.
- **Probador** en VESTUARIO: arrastrar o ‹ GIRAR / GIRAR ›, ACERCAR / ALEJAR, PARAR GIRO y aviso «PROBANDO».
- **Premios por partido** según formato y resultado (3x3: victoria 200 monedas / 4 gemas / 160 XP), MVP +40/+1/+30,
  primera victoria del día +300/+15/+200. Partidas nuevas: 2.000 monedas y 100 gemas.
- Arreglos:
  - el texto del entrenamiento tenía poco contraste sobre el cielo (ahora lleva contorno);
  - la lista de PERSONAJES no cabía con 7;
  - en la web las estrellas ★☆ salían como cuadros: se añadieron a la fuente de símbolos, y la prueba de glifos
    ahora revisa también `scripts/core`;
  - a 844x390 los botones de FICHAR se salían del panel (ahora van en su propia fila);
  - en TIENDA e INVENTARIO el balón del fondo flotaba solo, sin el personaje (ahora se oculta).
- Pruebas: `tests/tests_v17.gd` (106). Actualizadas `tests_v13` (de grados a estrellas, precios nuevos) y
  `tests_v14` (esquema 6). Capturas: `tools/shots_v17.tscn`.

## v0.16 · 2026-12-17 · Ritmo, rebote y bloqueo (petición de la persona)
- **Aviso de canasta por equipo:** «¡TRIPLE DE RIOT! +3», «¡MATE DE BLOCK 7! +2», «¡ALLEY-OOP DE …!»,
  «¡CANASTA DE …!». Ya no nombra al personaje (sigue en las estadísticas).
- **Bloqueo de rebote (box out):** con el balón en el aire, el botón 2 pasa a ser **BLOQUEAR** (mantener).
  - Te pones de espaldas entre el rival más cercano y el aro, con pasos cortos y pose de defensa.
  - Con contacto, y si estás más cerca del aro, lo **empujas hacia atrás** y le quitas su carrera hacia el aro. La
    **FUERZA** de cada uno decide cuánto. Mientras le bloquean, acelera la mitad y salta peor al rebote.
  - La IA defensora también bloquea a su par mientras el balón está alto, y se suelta para saltar cuando baja.
  - Estadística nueva «bo» (bloqueos que acaban en rebote de tu equipo), cuenta en la valoración. Aviso
    «¡BLOQUEO DE REBOTE!» cuando lo consigues tú o tu equipo.
  - El ejercicio REBOTE lo enseña (el rival espera al tiro y luego pelea la posición).
  - Datos en `data/rules.json` → `box_out`.
- **Ritmo más pausado** (`data/rules.json` → `pace`): se corre y se arranca algo más despacio (4,0–5,7 m/s en vez
  de 4,4–6,3; aceleración 12–26 en vez de 16–34), pero **se frena rápido** (×1,5 al frenar o girar), el pase va
  un poco más lento, hay **2,2 s** de pausa tras canasta (antes 1,6) y el check arranca solo a los 1,2 s (antes 0,9).
- Medido IA contra IA (24 partidos 3x3, misma semilla): el tiro de campo sigue en el 48 %, mates 93 → 94, puntos
  31,7 → 30,0 por partido, duración 214 → 232 s, rebote defensivo 73 % → 75 %. Un primer intento más lento
  (3,8–5,4 m/s, aceleración 11–24) quitaba la mitad de los mates en 3x3 y se descartó.
- Pruebas: `tests/tests_v16.gd` (25). Se ajustaron esperas de pruebas antiguas al ritmo nuevo (el check tarda
  1,2 s, el receptor puede tirar antes de un tiempo fijo, el ejercicio de rebote ahora bloquea antes de saltar).
- Herramienta: `tools/shots_v16.tscn` (capturas del bloqueo y del aviso).

## v0.15 · 2026-12-17 · Fase 2 del encargo integral (visual): canchas, efectos y cámara
- **Canchas reutilizables:** todas comparten medidas, aro, tablero, líneas y colisiones (`data/court.json`); cada
  una cambia el decorado, la pintura de la pista y la luz (`data/courts.json`). `blender/build_court.py` genera
  cualquiera por nombre y comprueba que las medidas de juego son idénticas a las de Block 7.
- **Dos canchas nuevas:**
  - **PIER 9:** muelle de carga de noche. Contenedores apilados detrás de la canasta, grúa pórtico, agua con la
    ciudad al otro lado, bolardos, guirnaldas de bombillas sobre la valla, rótulos de neón y 4 focos sobre la
    pista (sin sombra; en calidad baja no hay focos y el sol sube para compensar).
  - **SKYLINE:** azotea a mediodía. Caseta con mural, depósito de agua, antena, aire acondicionado, jardineras,
    pretil con barandilla y rascacielos de cristal alrededor con carteles.
  - Se eligen en **PARTIDO → CANCHA**. El fondo del menú muestra la elegida.
- **Efectos de jugada** (`scripts/fx/play_fx.gd`): chispas y anillo en mates (también en el suelo), triples,
  tiros perfectos, tapones y robos. **AJUSTES → EFECTOS**: BAJOS (menos de la mitad de chispas, sin anillos),
  NORMALES o ALTOS. Como mucho 7 efectos a la vez; se borran solos.
- **AJUSTES → CÁMARA:** CERCA, NORMAL o LEJOS (±14–15 % de distancia). El encuadre seguro sigue funcionando
  encima: si el balón o tu jugador se salen, la cámara se aleja igual.
- **PARTIDO:** EMPEZAR va grande abajo a la derecha (con la fila de cancha ya no cabía en el panel).
- Fachadas de edificios con descarte de cara trasera (antes se dibujaban por las dos caras).
- `tools/balance.tscn` acepta `--format=1v1` además de `--format=1` (antes «1v1» se leía como 11 y jugaba 3x3).
- **Tamaño de la web:** las texturas fuente de Blender (`assets/court/tex/`) ya no se exportan (el juego usa las
  copias de dentro de cada `.glb`; el balón pasa a `assets/ball/`). Las pistas nuevas van a 100 px/m y los suelos
  repetidos a 512 px. Paquete: 20,7 MB (v0.14) → 24,6 MB con dos canchas más (sin estos recortes eran 41,2 MB).
- Herramientas: `tools/shots_v15.tscn` (capturas), `tools/bench.tscn -- --court=` y `tools/court_cost.tscn`
  (coste de dibujo por pieza).

## v0.14 · 2026-12-17 · Fase 1 del encargo integral: el partido, medido y arreglado
Se midió el juego con una herramienta nueva que simula partidos de IA contra IA (`tools/balance.tscn`) y se
arreglaron los fallos que salieron. Las cifras de antes y después están en `DESARROLLO.md` y
`docs/balance/v0.14_60partidos.json`.
- **Soltar a tiempo importa:** mantener TIRAR ya no da un buen tiro. Sale solo, pero TARDE (×0,85). La IA también
  suelta pronto o tarde según la dificultad.
- **Veredicto tras soltar:**
  - el momento: PERFECTO, BUEN TIRO, TEMPRANO, TARDE, MUY TEMPRANO o MUY TARDE;
  - debajo, por qué era difícil: FUERA DE RANGO, TIRO FORZADO, BIEN DEFENDIDO o DESEQUILIBRADO, con la
    probabilidad que tenía;
  - el medidor tiene franja buena, franja perfecta y una barra roja de PRESIÓN.
- **El tapón ya no es casi automático:** antes se sorteaba en cada fotograma; ahora hay una tirada por salto.
  Bajan de 5,8 a 1,1 por partido.
- **Los tiros buenos entran:** ya no rozan el aro delantero (antes 1 de cada 4 triples buenos salía). Además,
  nadie puede atrapar un tiro que aún va al aro (interferencia).
- **Rebote:** los defensores se ponen entre su rival y el aro, y el tirador de tres vuelve a defender. El rebote
  de ataque baja del 48 % al 26 % del total.
- **Gancho:** entra un 60 % (antes 73 %).
- **Fin de partido:**
  - columnas de pérdidas (PÉR) y valoración (VAL);
  - MVP del equipo ganador, con valoración por posición (un pívot puede ser MVP sin ser el máximo anotador);
  - mejor anotador, asistente, reboteador y defensor;
  - si el MVP eres tú: +40 monedas, +30 XP y +1 gema.
- **Estadísticas nuevas:** pases intentados y completados, pérdidas, rebotes de ataque y de defensa, pantallas
  que frenan y mates. El perfil suma MVP, pérdidas, triples y mates.
- **Controles (AJUSTES):** modo ZURDO (espejo), sensibilidad del joystick, vibración (solo donde el sistema la
  permite; Safari de iPhone no) y RESTAURAR CONTROLES.
- **Ejercicios:** si el balón se queda suelto más de 5 s, la repetición se reinicia.
- **Guardado esquema 5:** el medidor de tiro se enciende una vez, porque ahora importa.
- Pruebas: 595 bien (34 nuevas en `tests_v14.gd`).

## v0.13 · 2026-12-17 · Fichajes, gemas, grado, tienda y personajes más anime
- **FICHAR** (botón azul nuevo abajo): una partida nueva empieza solo con KAI. El resto se ficha con monedas o
  gemas: NOVA 2.000 monedas u 80 gemas; GHOST, BRICK y ROCCO 3.500 monedas o 120 gemas. Al fichar regalan 1 bebida
  y 1 balón. En PERSONAJES, los que no tienes salen como «SIN FICHAR» con su botón FICHAR. Quien ya jugaba conserva
  a los 5.
- **Gemas** (arriba, junto a las monedas): **solo se ganan jugando**. Salen de:
  - subir de nivel de cuenta: +10;
  - cada misión del día: +3;
  - los logros: +5, +10 y +20;
  - el primer desafío de carrera superado: +15;
  - el premio diario.

  No hay compras con dinero real.
- **TIENDA** (botón rosa abajo):
  - el **premio diario** (ciclo de 7 días; si faltas un día no pierdes el paso; al entrar sale una ventana con lo
    que te toca);
  - bebidas de XP (pequeña +150, grande +500) y balones de entrenamiento, con monedas o gemas;
  - un cambio de 10 gemas → 500 monedas.
- **Grado C→B→A→S** (PROGRESIÓN → ENTRENAR):
  - requisitos: nivel de personaje 4, 7 o 10, más balones de entrenamiento y monedas;
  - efecto: +1, +2 o +4 a todos los atributos en el partido, nunca más de 99.
- **El nivel de personaje no pasa del nivel de cuenta** (la XP de más se guarda y sube sola al subir la cuenta).
  Las bebidas se usan en PROGRESIÓN.
- **Personajes más anime**:
  - **ROCCO** tenía el pelo rapado «pintado» y parecía un casco. Ahora lleva un peinado propio generado en
    Blender: volumen arriba, mechones en punta y lados rapados. También se le veían los ojos por detrás de la
    cabeza (le faltaba la nuca), y eso está arreglado;
  - **GHOST**: el flequillo le tapaba los ojos; ahora está recortado y el pelo blanco tiene algo de volumen;
  - en todos, el contorno y las pestañas de los ojos son casi negros (en piel oscura salía un anillo blanco);
  - en todos, la piel ya no sale quemada en blanco: la luz de los personajes estaba sumada tres veces;
  - en todos, la cara se sombrea más plana y sin brillo de contorno, como en el anime;
  - los retratos de la portada y de la lista de PERSONAJES están rehechos con los modelos nuevos.
- Documentación nueva: `docs/ECONOMY.md` (qué se ha tomado de la referencia y qué números son propios).

## v0.12 · 2026-12-17 · Bote de verdad, enfriamiento de regates, cuerpos con cinco dedos y arreglos
- **Bote de verdad**: la mano recibe el balón arriba con la palma hacia abajo, lo empuja hasta soltarlo (el cuerpo
  acompaña el empuje), el balón cae acelerando, bota y sube frenando hasta la palma. Antes la palma miraba hacia
  arriba o de lado y el balón subía y bajaba bajo la mano sin tocarla. Igual al botar corriendo y en el retroceso.
- **Regates que botan pegados al cuerpo**: el punto de bote sigue al cuerpo hasta que el balón toca el suelo. Antes se
  calculaba con la velocidad del amago (hacia el lado contrario) y en el crossover el balón botaba por fuera del
  cuerpo. Crossover, entre las piernas, por la espalda, hesitación, amago y retroceso con la palma orientada al
  empujar y al recibir; la mano que recibe espera abierta cerca de la rodilla, no con el brazo estirado.
- **Enfriamiento de los regates** (`dribbles.json`, `cd`): crossover y amago 1,5 s · hesitación 1,2 s · retroceso
  1,4 s · entre las piernas 1,8 s · por la espalda 2,0 s · giro 2,4 s. Un regate distinto sí sale (combos). El botón
  REGATE se oscurece con la cuenta atrás y un anillo que se llena, y debajo pone «RECARGA x,x s»; en la rueda, los
  regates en recarga salen apagados. La IA respeta lo mismo.
- **Cuerpos**: cinco dedos por mano (esqueleto de 62 huesos), dedos que se cierran en puño al correr y se abren
  alrededor del balón al recibir; brazos, antebrazos, muslos y gemelos más gruesos, hombros más anchos y manos algo
  más grandes; camiseta metida por dentro del pantalón (antes bajaba hasta la entrepierna como un maillot), pantalón
  más ancho, muñequeras con bordes rectos.
- **Arreglos** encontrados con partidos simulados:
  - la pantalla de resultados del partido se cortaba a medias (error de script: comparaba números con texto);
  - en el ejercicio de REBOTE, si pedías el balón la compañera contestaba «¡AHÍ VA!» y se quedaba quieta con él;
  - los ejercicios de regate decían «sin energía» cuando el regate estaba recargando;
  - un nombre de regate desconocido daba un error de script; ahora no hace nada;
  - aviso de Godot en cada partido por el tamaño del HUD (con escala de interfaz distinta de 1 el HUD no se ajustaba).
- NOVEDADES resumida (el título se salía de la ventana) y un consejo nuevo sobre la recarga.

## v0.11 · 2026-12-17 · Misiones del día, logros y capítulo 2 de la carrera
- **MISIONES** (botón verde nuevo en la barra de abajo, con aviso de cuántas recompensas hay por recoger):
  - **3 misiones cada día**, elegidas de un catálogo de 15 con la fecha del móvil como semilla (el mismo día salen
    siempre las mismas). Ejemplos: anota 15 puntos, da 4 asistencias, haz 2 alley-oops, usa 2 veces tu activa, gana 1
    partido, acierta 6 repeticiones de entrenamiento. Al cambiar el día se renuevan y el progreso del día anterior se pierde;
  - **15 logros con 3 niveles** (ANOTADOR, VOLADOR, ROMPETOBILLOS, MUÑECA DE SEDA, CONSTANTE…) que suman toda tu historia;
  - recompensas en monedas y XP de cuenta; se **recogen a mano** con RECOGER;
  - cuentan los partidos, la carrera y los ejercicios (en los ejercicios solo las repeticiones acertadas, para que tirar
    solo no infle los puntos); al acabar el partido aparece «MISIÓN CUMPLIDA» con sonido propio.
- **CARRERA, capítulo 2 · LA LIGA DEL PUENTE** (se abre al ganar la final del capítulo 1; pestañas CAPÍTULO 1 / 2):
  1. POR EL AIRE: 2 alley-oops (pasando o rematando); tu compañero **se ilumina** cuando un pase tuyo sería alley-oop.
  2. SHOW EN LA PINTURA: 1 contra 1 con **habilidades prestadas** (europeo, bombita, fade): 3 canastas con movimiento.
  3. LADRONES DEL PUENTE: aguanta 2 minutos; roba o tapona tú 2 veces sin que lleguen a 9.
  4. MODO BESTIA: te prestan **EN RACHA** (activa): actívala y anota 4 canastas.
  5. LA FINAL DEL PUENTE: 3 contra 3 en **difícil**, a 15 puntos o 4 minutos.
- Sonido nuevo `reward` (recompensa). Icono nuevo de medalla. PERFIL vuelve a usar el trofeo.
- Arreglado un texto viejo en PROGRESIÓN («se equipan 2» → 3).

## v0.10 · 2026-12-16 · Alley-oop por tipo, pase por la espalda, gancho en carrera, ejercicio y sonidos
- **Alley-oop con tipos** (3 animaciones nuevas, mismo despegue y recepción que el de la v0.7):
  - a una mano: entra desde el ala (más de 35° respecto al eje del aro) sin defensor cerca;
  - con **MOLINO** (habilidad) si nadie llega al punto de recepción: atrapa arriba y da la vuelta al brazo;
  - con **HACHAZO** (habilidad): atrapa y arma el balón detrás de la cabeza;
  - si no, el de dos manos de siempre. El tipo se decide al lanzar el pase.
- **Pase por la espalda** (habilidad nueva, animación nueva): corriendo a más de 2,2 m/s hacia un lado con el
  compañero a más de 70° de tu dirección; no frenas (conservas el 85 %) e intercepción ×0,6.
- **Gancho en carrera** (habilidad nueva): con un rival pegado (< 1,6 m), la bandeja se convierte en gancho desde
  1,7 m del aro; presión ×0,8 y +4 % de acierto. El pívot rival la lleva de firma.
- **Ejercicio MOVIMIENTOS** en ENTRENAMIENTO: cada movimiento de habilidad por turno (europeo y bombita, o molino y
  hachazo si machacas; fade, pase picado y pase por la espalda). Te presta la habilidad, te coloca y, si sale otro
  movimiento, te dice qué faltó con números.
- **Sonidos nuevos** (sintetizados en `tools/gen_sfx.py`, propios): mate fuerte para molino y hachazo, «¡uuuh!» del
  público en esos mates y en los alley-oop, barrido al lanzar una habilidad activa, chasquido en el pase por la espalda y
  sin mirar, soplido del brazo en el molino.
- 33 habilidades. 54 animaciones por personaje.

## v0.9 · 2026-12-16 · Mates, bandejas, pases y 31 habilidades
- **10 animaciones nuevas** (para los 5 personajes): mate a una mano, HACHAZO (tomahawk), MOLINO, paso europeo,
  bombita, tiro en fade, pase picado, pase sin mirar y dos celebraciones.
- **Cómo salen en el partido:**
  - mate a una mano cuando llegas lanzado y solo; hachazo y molino con su habilidad (el molino solo si nadie te
    molesta y recarga energía a tu equipo);
  - paso europeo: bandeja con un defensor esperando delante → zigzag hacia el otro lado;
  - bombita: penetrando a 2,4–4,8 m con un defensor encima → parábola alta que pasa por encima;
  - fade: tiro con un defensor pegado → te alejas medio metro en el aire;
  - pase picado (bota a medio camino, por debajo de las manos) y pase sin mirar.
- **31 habilidades** (antes 11) en cuatro tipos: se activan solas, pasivas, **activas** (EN RACHA, MURO, SEGUNDO
  AIRE: botón morado junto a PASAR o tecla Q, con recarga) y **estéticas** (celebraciones; no dan ventaja).
  **3 ranuras** (antes 2). La IA lleva una habilidad de firma por posición y usa sus activas.
- **Pantalla de PERSONAJES** nueva: lista con caras a la izquierda, el personaje en grande en el centro y su ficha a
  la derecha (antes las fichas tapaban el modelo).
- Página de HABILIDADES ordenada: de tu posición, equipadas, desbloqueadas y por tipo.

## v0.8 · 2026-12-16 · Personajes anime y portada nueva
- **Personajes nuevos con estilo anime** (los 5). Petición: «busca modelos gratis… los personajes están feos».
  - Base: los modelos de muestra de **VRoid Studio** que pixiv publicó en **dominio público (CC0)**
    (OpenGameArt, «VRoid Studio CC0 models»). Se descargan con `blender/fetch_vroid.sh` (con comprobación
    SHA-256); no se suben al repositorio.
  - `blender/build_vroid.py` los convierte en Blender: cara, ojos y peinado de la muestra; cuerpo ajustado
    por personaje (complexión y tamaño de cabeza); expresión propia; color de piel, pelo, ojos y cejas;
    nuestro esqueleto de 40 huesos y nuestras 40 animaciones; ropa, zapatillas, número y accesorios propios.
  - Reparto: KAI pelo oscuro despeinado, ROCCO rapado, NOVA melena corta castaña, GHOST pelo blanco,
    BRICK pelirrojo (`blender/vroid_cast.py`).
  - Sombreado de dos tonos (estilo dibujo) y **contorno negro** (se quita con calidad baja).
  - 17 000–26 400 triángulos por personaje (antes 31 000–33 000).
- **Portada nueva** con la organización de la captura que mandaste, con aspecto propio:
  - arriba a la izquierda, perfil con nivel y barra de XP; arriba a la derecha, monedas y progreso de la carrera;
  - panel izquierdo plegable: NOVEDADES, CÓMO SE JUEGA, AJUSTES y CRÉDITOS;
  - en el centro, tu personaje con un **aura de fuego**;
  - a la derecha, tres botones grandes con retrato: PARTIDO, CARRERA y ENTRENAMIENTO;
  - abajo, accesos redondos: PERSONAJES, HABILIDADES, VESTUARIO, PROGRESIÓN y PERFIL; consejo que cambia cada 6 s.
  - **No** hay LADDER, PVP, club ni chat: necesitan servidor y jugadores reales, y no se fingen.

## v0.7 · 2026-12-16 · Más streetball: arco de defensa y alley-oop
- **Arco de defensa** (la referencia lo tiene; confirmado en guías). En defensa, un arco en el suelo delante
  del rival que marcas, orientado al aro: **verde** si estás bien colocado (entre él y el aro, a 0,8–1,7 m),
  **rojo** si no.
  - Tiene efecto real, igual para ti que para la IA: más presión en su tiro, más robos, cuesta más
    desequilibrarte y frenas su penetración si estás en su camino. En rojo, todo lo contrario.
  - Se puede ocultar en Ajustes (ARCO DE DEFENSA); el efecto sigue.
- **Alley-oop:** pasa a un compañero que machaca (GHOST, BRICK, ROCCO) mientras corta hacia el aro.
  - Pase alto; salta a tiempo, lo coge arriba con las dos manos y machaca.
  - Animación propia en los 5 personajes.
  - Con un defensor cerca de la recepción se le puede escapar.
  - La IA también lo busca.
  - Al encestar: «¡ALLEY-OOP!».
- **Ejercicios nuevos:**
  - DEFENSA: ARCO: aguanta 5 s con el arco verde al menos el 60 % del tiempo. Si fallas, te dice si estabas
    lejos, pegado o de lado.
  - ALLEY-OOP: pasa cuando tu compañero lleva el aro blanco. Si pasas antes o después, te lo explica.
- La lista de ejercicios se desliza con el dedo (con 10 ya no cabía).
- **Arreglo del azar:** con semillas pequeñas, las primeras tiradas salían casi 0 (media 0,003). Lo que se
  decidía al empezar un partido o un ejercicio salía casi siempre igual. Ahora la semilla se mezcla.

## v0.6 · 2026-12-16 · Entrega 2 (primera parte): cuerpos con articulaciones y amago de crossover
- **Modelos rehechos** (los 5 personajes, generados en Blender con Python):
  - Brazos y piernas con forma anatómica: deltoides, bíceps, **codo con su punta (olécranon)**,
    antebrazo, muñeca; cuádriceps, rodilla y gemelo. Cada personaje tiene su musculatura
    (`muscle`: NOVA 0,97 … BRICK 1,14).
  - Manos con dedos de tres falanges y nudillos.
  - Cuello con trapecio.
  - Camiseta con **sisas recortadas de verdad** y ribete redondo (antes, picos en la sisa).
  - 31 000–33 000 triángulos por personaje (antes 26 000–27 000).
- **Esqueleto de 40 huesos** (antes 30): 5 huesos de apoyo por lado (mitad del hombro, mitad del codo,
  torsión del antebrazo, mitad de la cadera, mitad de la rodilla). Siguen al hueso principal a media
  rotación, para que **codos y rodillas se doblen sin aplastarse** y el antebrazo gire sin retorcer la
  muñeca. Pesos por cadena (curva suave en cada articulación); la ropa copia los pesos de la piel.
- **Postura de bote nueva:** más baja e inclinada, cabeza arriba, el brazo libre doblado delante
  protegiendo el balón (antes estaba abierto «pidiendo parar»).
- **Regate nuevo: amago de crossover** (⇆, in-and-out). Hombros, cabeza y balón amagan hacia la mano
  libre; la mano gira sobre el balón y lo devuelve a su lado; sales por el lado del balón.
  - Control: REGATE con el joystick hacia el lado de la mano del balón (250°–330°).
  - El giro pasa al sector 205°–250° (diagonal hacia atrás del lado del balón).
  - Lo usan base, escolta y alero; se enlaza con los demás regates; la IA lo usa cuando su defensor se
    inclina hacia la mano libre.
  - Castiga al defensor que se tira a la mano libre; al que espera del lado del balón, no.
  - Animación propia (izquierda y derecha), con un solo bote, sin que el balón cambie de mano.
- Ejercicio REGATES: 7 pasos (incluye el amago). ENLACES: amago → penetración.

## v0.5 · 2026-12-16 · Entrega 1: seis regates completos, su defensa y su entrenamiento
- **Seis regates propios**, cada uno con su animación (izquierda y derecha), su bote y su salida:
  crossover, entre las piernas, por detrás, hesitación, giro y retroceso.
  - Desplazamientos distintos, medidos manteniendo el joystick hacia la salida:
    - crossover: 1,4 m lateral;
    - entre piernas: 1,0 m atrás y 0,9 m lateral;
    - por detrás: 1,5 m adelante y 1,2 m lateral;
    - hesitación: 1,3 m adelante, sin lateral;
    - retroceso: 1,9 m atrás;
    - giro: 1,7 m adelante y 1,6 m lateral.
  - Cada uno tiene coste, recuperación, ventana de enlace, exposición del balón y restricciones por
    posición y habilidad.
  - Datos en `game/data/dribbles.json`; diseño en `docs/DRIBBLES.md`.
- **Control:** REGATE + dirección del joystick, respecto al jugador mirando al aro, en 6 sectores anchos.
  - Sin joystick sale el regate firma de la posición (alternativa a un dedo).
  - Bajo REGATE se ve el regate que saldría; alrededor del joystick, una rueda con los iconos (ajuste
    RUEDA DE REGATES: siempre / entrenamiento / nunca).
  - Se conserva el arreglo de pulsaciones: PEDIR no se convierte en TIRO, y la cola de entrada guarda la
    pulsación hecha durante un regate.
- **Enlaces:**
  - hesitación → salida;
  - crossover → penetración;
  - entre piernas o retroceso + TIRAR atrás → paso atrás (0,6 m, presión ×0,8);
  - giro → bandeja (alcance 3,9 m);
  - retroceso → pase;
  - regate → parada y tiro (media penalización por velocidad).
- **Defensa:**
  - El defensor de la IA lee con retraso (0,24 / 0,17 / 0,11 s según dificultad) y no conoce tus botones.
  - Pierde el equilibrio **solo** si iba hacia el lado equivocado más rápido que un umbral. Sin azar, sin
    caída y con recuperación; como mucho una vez cada 5 s.
  - Repetir el mismo regate lo hace más legible.
  - El robo depende de la exposición del balón en cada fase.
- **IA que regatea** según lo que hace su defensor, más o menos según la posición, el manejo y la dificultad.
- **Entrenamiento:**
  - Ejercicios nuevos REGATES (cada regate de tu posición; si sale otro, te dice el ángulo usado y el correcto)
    y ENLACES (los seis enlaces).
  - Rehechos los de posición del base (regate y salida) y del alero (giro).
  - La pantalla mal puesta se explica al momento.
- **Habilidad nueva** «Manos rápidas» (`x_manos`): desbloquea entre piernas y por detrás para alero,
  ala-pívot y pívot.
- **Balón dibujado, medido fotograma a fotograma** con el modelo real (`game/tools/ball_track.gd`, 72 casos):
  de 50 casos fuera de criterio a 1. Se corrigió:
  - el salto al terminar cada regate;
  - el balón pegado a la cadera en el giro;
  - los botes demasiado rápidos del crossover y de «por detrás»;
  - la animación, que ahora avanza antes de colocar el balón (antes se leía la pose del fotograma
    anterior).
- **Equilibrio** (12 partidos IA contra IA): 23,0 puntos por partido y 37 % de acierto (v0.4: 21,2 y 38 %).
  Los tiros justo tras un regate entran al 48 % (27 de 56), aún sin ajustar.
- **Pruebas:** 312 comprobaciones (`--sims=12`), 58 de ellas de la v0.5 (`--solo-v05`).
  - La comprobación «el defensor rodea la pantalla» medía el recorrido y dejó de valer con la lectura con
    retraso; se cambió por «no atraviesa al bloqueador» (distancia mínima 0,72 m).
- Fuentes de símbolos ampliadas (⋈ ↻ ⇩ ⏸).

## v0.4 · 2026-12-16 · Prioridad 5: revisión de pantalla y cámara, vestuario, carrera, entrenamiento y progresión
- **Pantalla revisada.** La diferencia de 3,9 m de la v0.3 salía de una prueba en la que el defensor corría
  recto contra el pantallista sin rodearlo y, además, quedaba frenado a ×0,35 de velocidad hasta 0,75 s. Ahora
  la pantalla obstaculiza solo por posición y contacto: el defensor (IA) ve el cuerpo y lo rodea; si choca
  pierde el paso 0,06–0,35 s según la velocidad del choque y la fuerza de ambos (acelera al 35 %, no se le frena
  ni se le mueve); una pantalla en movimiento no desequilibra. En la misma jugada, medida y vista desde arriba
  (`docs/media/v0.4/pantalla_revision.jpg`, `tools/screen_lab.tscn`): ventaja máxima +0,69 m (antes +1,86 m),
  la presión sobre un tiro en ese momento baja de 0,62 a 0,17 durante 0,6 s.
- La IA con balón **usa las pantallas** (pasa rozando al pantallista por el lado contrario a su defensor).
- **Cámara.** El balón solo salía de imagen en una transición: el saque (check), con el balón en la mano y
  bajo el borde inferior. En juego activo: 0 fotogramas fuera en 3 partidos de 90 s. Ahora, en el saque la
  cámara hace un corte (foco y encuadre saltan a su sitio) y pesa más el balón: de 20 y 11 fotogramas fuera
  a **0 en las tres semillas** (90 s cada una). La causa del último fotograma: al dar el balón en el saque su
  posición no se actualizaba hasta el paso siguiente; ahora pasa a la mano en el mismo instante.
- **Rendimiento del vestuario:** 87 → 134 llamadas de dibujo y −13 % primitivas en la escena de medida
  (`docs/PERFORMANCE.md`). Sin medir en un móvil.
- **Vestuario modular** (Blender → GLB): camiseta, pantalón, zapatillas y accesorios como mallas separadas
  sobre el mismo esqueleto; un conjunto alternativo completo y propio para los 5 personajes (camiseta de manga
  corta, pantalón largo, otras zapatillas y accesorios). Revisado en 18 poses exigentes por personaje (correr,
  tiro, bandeja, mates, rebote, giro, gancho, tapón): corregido que la cintura del pantalón asomara por delante
  de la camiseta. Página VESTUARIO: vista previa girando, comprar, equipar y guardar; se ve en el partido con los
  colores de cada equipo. Solo estético: no toca atributos ni habilidades.
- **Carrera · capítulo 1** «La cancha del Block 7», 5 desafíos (pase y desmarque, tiro y selección, defensa,
  rebote y juego interior, final 3c3) con introducción, objetivos medidos en vivo, victoria, derrota con el
  motivo, REINTENTAR / SIGUIENTE y recompensa entregada una sola vez (prendas alternativas y monedas).
- **Entrenamiento guiado:** finta, pase, pantalla, corte, rebote y un ejercicio por posición (cambio de mano,
  recibir y tirar, giro, mate, espaldas y gancho). Cada repetición dice qué hacer, detecta si sale bien y
  explica el fallo con números. Se conserva el laboratorio de controles.
- **Progresión:** nivel de cuenta (+5 % de monedas por nivel, máx. +25 %), nivel de personaje (puntos de
  talento en los niveles 2, 4, 6 y 8) y nivel de habilidad, en una página con el efecto real de cada mejora.
  Talentos: 3 por posición, 2 rangos, máximo +4 por atributo. Recompensas y compras idempotentes (no se
  duplican al repetir, reiniciar o volver a abrir el resultado). Guardado v3 con migración desde v2.
- **Corte:** el compañero lo lee durante la carrera (0,8 s) en vez de solo en el instante de arrancar; antes
  un corte con el defensor en la línea de pase nunca recibía.
- **Pase:** manda la dirección del joystick; un compañero muy solo ya no «roba» el pase al que apuntas.
- **Símbolos de la interfaz:** las flechas, ✓ ✗ ○ 🔒 y los iconos de algunas habilidades salían como un
  cuadrado con el código en la web (Anton y Barlow no los traen; el escritorio los tomaba de las fuentes del
  sistema). Ahora van en dos fuentes de respaldo recortadas a esos 15 caracteres (DejaVu Sans Bold y
  FreeSerif, 22 KB en total).
- Pruebas: 252 comprobaciones (con `--sims=12`), entre ellas cada ejercicio con un acierto y un fallo jugados con la
  entrada táctil simulada, victoria y derrota de los desafíos, recompensas únicas, compras, talentos con límites y
  migración del guardado, y que todo carácter de los datos y la interfaz tenga glifo (fuente o respaldo).

## v0.3 · 2026-12-16 · Prioridad 4: controles, animaciones, cámara, luz y rendimiento
- **Controles (causa del fallo PEDIR → TIRAR):** el toque se traducía con la situación del paso de física en que
  se procesaba, no con la del momento del toque; y la finta se medía con el tiempo de simulación, así que con
  pocos FPS un toque corto acababa en tiro. Ahora cada pulsación tiene identificador, situación al tocar y hora
  real de pulsar y soltar; su significado queda ligado (PEDIR nunca se convierte en tiro). Se quitó el bloqueo
  general de 0,2 s.
- **Web:** la duración del toque la mide el navegador (hora del evento táctil). A ~6 FPS el motor medía 330–380 ms
  para un toque de 60 ms; con la hora del navegador, 10 de 10 fintas.
- Pulsaciones hechas estando ocupado (pase, regate…) se guardan hasta 0,6 s y se aplican al quedar libre.
- **Laboratorio de controles** (ENTRENAMIENTO): compañero que guarda el balón hasta que lo pidas y registro en
  pantalla de pulsaciones, perdidas, duplicadas e ignoradas. Prueba web `tools/web_controls_test.js`.
- **Animaciones propias** en Blender: giro (y espejo), pantalla y choque en pantalla, juego de espaldas con bote
  bajo (y espejo) y gancho con eventos propios. Integradas en el juego (27 animaciones por personaje).
- **IA:** el pívot juega de espaldas y lanza ganchos cuando tiene un defensor encima cerca de la zona; el gancho
  es más difícil de taponar (presión ×0,6). Pruebas de efecto real: la pantalla quita 3,9 m en 1 s al defensor,
  el corte gana un 36 % de terreno y la defensa intensa sube la presión sobre el tiro de 0,00 a 0,73.
- **Cámara:** encuadra mi personaje, el balón y el aro; mi personaje lejos del joystick y de los botones; se
  aleja despacio si algo se sale e inclina la mirada con el balón alto. Balón fuera de imagen: 22 → 5 fotogramas
  de 301 en la misma jugada.
- **Iluminación:** corregida la doble conversión de color de los personajes (las pieles oscuras salían casi
  negras) y la sombra de los edificios sobre toda la cancha; luz suave propia para los jugadores.
- **Rendimiento** (`docs/PERFORMANCE.md`): cancha unida por material (132 → 26 piezas), sombras solo donde hacen
  falta, detalle de malla por distancia. Llamadas de dibujo 199 → 87, primitivas 147 340 → 88 436, en la misma
  escena y con render por software.
- Pruebas: 139 comprobaciones (entrada de extremo a extremo, efecto de pantalla, corte y defensa intensa, uso del
  gancho por la IA).

## v0.2 · 2026-12-16 · Cambio de dirección: mi personaje, posiciones y habilidades
- Auditoría `DUNK_NATION_PARITY.md` (qué está verificado en fuentes, qué es propuesta propia y qué falta).
- **Modo «mi personaje» por defecto:** controlas al mismo jugador todo el partido; el control ya no salta al que
  recibe. El modo de control de equipo queda en Ajustes.
- **Botones contextuales:** con balón (TIRAR/BANDEJA/MATE/GANCHO, PASAR, REGATE/GIRO/ESPALDAS, SPRINT), sin balón
  en ataque (PEDIR, PANTALLA, CORTE, SPRINT) y en defensa (TAPÓN, DEFENSA, ROBAR, SPRINT). Parpadean al cambiar.
- **Finta** con toque breve en TIRAR; mantener tira sin espera. Menos peso del timing, sin tiro «verde» seguro,
  medidor apagado por defecto.
- **Pedir el balón** evaluado por el compañero (hueco y línea de pase); pantallas que frenan al defensor;
  cortes; defensa intensa manteniendo DEFENSA.
- **Cinco posiciones** con perfiles de movimiento, alcance, ritmo y decisiones de IA. Nuevos personajes
  **GHOST** (alero, giro) y **BRICK** (ala-pívot), con modelo propio. Juego de espaldas y gancho del pívot.
- **Habilidades equipables:** 10 propias (2+ por posición), 2 ranuras, niveles 1–3, página HABILIDADES con
  efectos numéricos y vista previa. La IA también las usa (limitadas).
- **Formatos 1v1, 2v2 y 3v3** contra la IA, con alineaciones por posición.
- **Progreso local:** monedas, nivel de personaje; guardado v2 con migración desde v1.
- Arreglo: el modelo de los jugadores no giraba hacia donde miraban (solo en el menú).
- Pruebas: de 64 a 117 comprobaciones (control, pedir balón, finta, posiciones, habilidades, espaciado,
  formatos, progreso).

## v0.1 · 2026-12-16 · Hitos 1 y 2 (prototipo)
- Generadores de Blender: KAI, ROCCO y NOVA (malla, cara, pelo, ropa, zapatillas, esqueleto, 20 animaciones con
  eventos), cancha Block 7 al atardecer con público, texturas y sonidos sintetizados.
- Godot: partido 3x3 contra la IA con reglas propias, balón con física y estados, modelo de tiro documentado,
  robos, tapones e intercepciones, IA con tres dificultades.
- Interfaz: menú, personajes, perfil con XP, ajustes de controles, HUD, pausa y resultados.
- Controles táctiles, teclado y mando.
- Guardado local con esquema versionado y recuperación de archivos rotos.
- Pruebas automáticas: reglas, guardado, física del tiro, partidos simulados y determinismo.
- Exportación web (un hilo, WebGL2) y script `tools/export_web.sh`.
- Arreglo: los toques rápidos en los botones táctiles se perdían (no se podía tirar ni pasar tocando).
- Ajuste: los tapones bajaron de ~26 a ~6 por partido tras la primera simulación.
