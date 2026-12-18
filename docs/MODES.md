# Modos offline (v0.18)

Todo se juega contra la IA en tu dispositivo. **No hay jugadores humanos, perfiles conectados, emparejamiento ni
clasificaciones mundiales**, y las pantallas lo dicen. Los datos están en `game/data/modes.json` y el código en
`game/scripts/modes/` (`modes.gd` para liga, copa, rey de la pista y Rival Night; `events.gd` para eventos y LAST
SHOT). El estado se guarda en `Save.data["modes"]`, un campo nuevo con valor por defecto, así que el esquema
sigue siendo el 6. Los premios se entregan con `Save.grant(clave, premio)`, que nunca paga dos veces la misma
clave.

## Cómo se engancha al partido
- Un partido de modo lleva `cfg["series"]` (`kotc`, `cup`, `league` o `rival`), `ai_level` (de 0 a 1,15),
  `rival_style`, `rival_name` y `roster1`.
- Al acabar, `Hud.show_results` entrega el premio normal del partido y después llama a
  `Modes.on_result(cfg, result, match_id)`. Esa función avanza el modo y devuelve las líneas de texto y el
  siguiente partido (botón SIGUIENTE / SIGUIENTE RIVAL / REVANCHA). El `match_id` evita contar dos veces el mismo
  partido.
- LAST SHOT y los eventos usan el sistema de desafíos (`Scenario`) con `mode` = `lastshot` o `event` y la
  definición en `cfg["scenario_def"]`.
- **MENÚ** vuelve a la página del modo y **‹ VOLVER** de cada modo lleva a MODOS.

## IA de nivel continuo y estilos (`TeamAI.set_level`, `TeamAI.set_style`)
- El nivel interpola los mismos parámetros que FÁCIL (0), NORMAL (0,5) y DIFÍCIL (1): reacción, error al soltar,
  robos, tapones, picar en fintas, lectura de pantallas y regates, regate propio y bloqueo de rebote.
- Por encima de 1, hasta 1,15, sigue la tendencia pero con topes, para que no haya una IA imposible.
- La IA no hace trampas: no lee botones ni tiene ventajas físicas.
- Solo cambia el rival; tus compañeros juegan con la dificultad normal. Con nivel ≥ 0,8 la IA lleva sus
  habilidades a nivel 2.
- Los estilos (`modes.json → styles`) solo cambian decisiones:
  - TIRADORES: aceptan triples algo peores y entran menos.
  - GIGANTES: juego de espaldas ×1,7 y más bloqueo de rebote.
  - REGATEADORES: regatean ×1,5.
  - DEFENSORES: roban ×1,3 y taponan ×1,2.
  - VELOCISTAS y MATADORES: atacan el aro desde más lejos.
  - ASISTENTES: pasan antes.
  - Cada estilo trae además su plantilla (`cids`/`pos`).

## STREET LEAGUE
- 13 divisiones: BRONCE III, II, I; PLATA III, II, I; ORO III, II, I; PLATINO; DIAMANTE; ELITE; LEYENDA.
- La IA va del 8 % (BRONCE III) al 112 % (LEYENDA).
- Cada división mezcla más estilos que la anterior; el rival rota entre ellos.
- Puntos de liga (PL):
  - victoria +30, y +10 más si ganas por 6 o más;
  - derrota −10;
  - con 100 PL subes de división;
  - no se baja de división y los PL no bajan de 0;
  - en LEYENDA los PL se acumulan.
- Premio de ascenso una vez por división: de 200 monedas + 5 gemas a 1.300 monedas + 37 gemas.
- Cada división tiene un **reto** que solo cuenta si ganas. Por ejemplo: ganar por 4, anotar 6, dar 2
  asistencias, dejar al rival en 10 o menos, coger 3 rebotes, 2 robos o tapones, 2 triples o 2 mates. Se paga
  una vez por división.
- Partido: 3 contra 3, a 15, 3 minutos.

## RIOT CUP
- 8 equipos: tú y 7 de la IA elegidos al azar entre 9 equipos inventados. El cuadro se baraja, así que no
  siempre estás arriba.
- Cuartos, semifinal y final. Partido: 3 contra 3, a 15, 3 minutos.
- Eliges la dificultad. La IA por ronda es:

| Dificultad | Cuartos | Semifinal | Final | Trofeo |
|---|---|---|---|---|
| FÁCIL | 15 % | 25 % | 35 % | COPA DE BRONCE |
| NORMAL | 40 % | 50 % | 62 % | COPA DE PLATA |
| DIFÍCIL | 72 % | 88 % | 102 % | COPA DE ORO |

- Los demás cruces se simulan con una semilla propia. El resultado es coherente: el ganador llega a 15 y el
  perdedor se queda entre 5 y 14.
- El cuadro se guarda entre partidos y se puede cerrar el juego a mitad de copa.
- Si pierdes, quedas fuera y el resto del cuadro se completa para ver quién gana.
- Premios por copa (clave `cup:<número de copa>:…`):
  - semifinal: 120 / 200 / 350 monedas;
  - finalista: 300, 500 + 5 gemas o 900 + 10 gemas;
  - campeón: 800 + 10 gemas, 1.500 + 20 gemas + bebida grande o 2.500 + 40 gemas + manual.
- Los trofeos se guardan en la VITRINA.
- ABANDONAR COPA pide confirmación y no da premio.

## KING OF THE COURT
- 1 contra 1, a 11, 2 minutos. El rival rota entre los 6 personajes que no son el tuyo.
- Cada rival juega con un estilo según su personaje.
- La IA empieza en el 20 % y sube un 5 % por victoria hasta el 112 %.
- Récord personal. Hitos a 3, 5, 10, 15 y 20 victorias seguidas (de 300 monedas + 5 gemas a 2.500 monedas
  + 50 gemas), cobrados **una sola vez** en toda la partida guardada.
- **Abandonar o reiniciar un partido cuenta como derrota**: el partido queda «pendiente» al empezar y, si no
  termina, la próxima vez la racha vuelve a 0. Se avisa en la pausa y en la página del modo.

## RIVAL NIGHT
- Eliges uno de los 7 equipos temáticos y una dificultad (25 %, 50 % o 85 %).
- Partido: 3 contra 3, a 15.
- La primera victoria contra cada estilo y dificultad da premio una vez: 150 monedas; 300 + 3 gemas; o
  500 + 8 gemas.

## LAST SHOT
- 20 situaciones (`modes.json → lastshot.list`), cada una con:
  - formato;
  - marcador inicial;
  - segundos restantes;
  - quién tiene el balón;
  - nivel y estilo del rival;
  - a veces un personaje prestado (ROCCO, MIRA, KAI);
  - objetivos y fallos.
- Situaciones: uno abajo, triple o nada, aguantar la última defensa, robar y anotar, rebote ofensivo, asistencia
  ganadora, empate en 1 contra 1, tres abajo, mate final, tapón final, contra gigantes, contra tiradores, cuatro
  abajo, saque con 4 s, el pívot decide, la tiradora, manos rápidas (no perder el balón), velocidad, muerte
  súbita y la remontada (−6 con 30 s).
- Final `clutch`: al acabar el tiempo hay que ir ganando **y** cumplir los objetivos. No hay prórroga: el
  empate es derrota, y se explica.
- **Canasta sobre la bocina** (vale en todos los partidos): si el tiempo llega a 0 con un tiro en el aire,
  `MatchRules` espera. Si entra, cuenta y se decide; si no, el partido acaba (o hay prórroga si el partido normal
  queda empatado).
- Al principio hay 5 abiertas, y cada una que superas abre otra.
- Premio la primera vez: de 100 monedas + 120 XP a 300 monedas + 300 XP + 5 gemas.

## Eventos semanales
- Un evento por día (la fecha sale del dispositivo; el día de la semana se calcula con la fecha a mediodía):
  - **lunes**, ENTRENAMIENTO ESPECIAL: 1 contra 1, 2 canastas tras regate y 1 robo o tapón;
  - **martes**, NOCHE DE TRIPLES: 2 contra 2, el triple vale 4; gana metiendo 2;
  - **miércoles**, DESAFÍO DEFENSIVO: 90 s, 3 recuperaciones sin que el rival llegue a 8;
  - **jueves**, NOCHE DE REGATES: 1 contra 1, 3 canastas tras regate sin perder 3 balones;
  - **viernes**, RIOT NIGHT: 3 contra 3 contra MATADORES; el mate vale 3;
  - **sábado**, GRAN TORNEO 3x3: gana un partido de la RIOT CUP;
  - **domingo**, KING OF THE COURT: gana 3 seguidas hoy.
- **Tema de la semana** (cambia el lunes; 12 temas en rotación). No es un evento aparte, sino una lista de
  modificadores que se aplica al desafío del día:
  - el mate vale 3 o el triple vale 4;
  - personaje prestado de base o de pívot, o al azar del día;
  - sin habilidades;
  - estadísticas normalizadas (sin talentos ni estrellas);
  - empezar 0-4 en contra;
  - objetivo extra de 3 rebotes;
  - cancha PIER 9 o SKYLINE;
  - veteranos: +15 % de IA y +50 % de premio.
- Los modificadores que entiende el partido son `pts_three`, `pts_dunk`, `no_skills`, `no_talents`, `court`,
  `score` y `ai_level`, y sirven para cualquier modo futuro.
- Premio: 250 monedas + 5 gemas + 150 XP, una vez por fecha (clave `event:AAAA-MM-DD:día`).
- **Cambiar la fecha o viajar no bloquea nada**: simplemente ves el evento de ese día. Esto también permite
  repetir premios cambiando la fecha, como con todo guardado local (ver `KNOWN_ISSUES.md`).

## TRIPLE CONTEST (v0.19) · `scripts/modes/contest.gd` (`Contest`)
- 5 posiciones (esquina izquierda, ala izquierda, frontal, ala derecha, esquina derecha), cada una con un carro de
  5 balones. El balón normal vale 1; el último de cada carro es un **balón RIOT** (2); el tercer balón de la
  frontal es la **ESTRELLA** (3). En la pantalla del modo se elige la **posición RIOT** (todos sus balones valen
  2). Máximo sin fuego: 36 puntos (35 si la posición RIOT es la frontal, porque la estrella ocupa uno).
- **Fuego**: tras 3 aciertos seguidos, los 3 balones siguientes valen +1 («¡EN LLAMAS!»).
- **Tiempo**: FÁCIL 65 s, NORMAL 50 s, DIFÍCIL 42 s. El tiro que está en el aire cuando suena la bocina cuenta.
  Medido con tiro perfecto inmediato y carrera a 6 m/s: 27,5 s para los 25 balones. **No medido con una persona.**
- El **medidor** es el del tiro normal (soltar en el punto alto). Con balón no te puedes alejar más de 0,7 m de
  la posición; si entras en la zona de dos, vuelves a la línea. El siguiente balón llega solo cuando estás
  quieto en la posición (0,22 s). Sin balón, TIRAR no hace nada y los botones son siempre los de ataque.
- **Rivales**: 3 tiradores de la IA (NOVA, MIRA, KAI, GHOST o VEX, sin repetir el tuyo) con su resultado
  simulado con semilla: acierto 34 / 46 / 57 % según la dificultad, con los mismos balones especiales y fuego.
- **Récord** por dificultad, trofeos y premio: 4 monedas por punto en cada concurso, y por ganar por primera vez
  300 monedas + 3 gemas (FÁCIL), 600 + 8 (NORMAL) o 1000 + 15 + una bebida pequeña (DIFÍCIL).
- OTRA VEZ repite con rivales nuevos (semilla nueva).

## DUNK BATTLE (v0.19) · `scripts/modes/dunk_battle.gd` (`DunkBattle`)
- Antes de cada intento eliges el mate (DOS MANOS 4, A UNA MANO 6, HACHAZO 8, MOLINO 10) y si quieres
  **alley-oop** (te la pasa KAI, o VEX si juegas con KAI). Luego: carrera desde 9 m (o corte desde el ala en el
  alley) y MATE. Todos los personajes pueden machacar en el concurso (atributo mínimo 0,62).
- **Jueces** (máximo 50 por mate):
  - FINALIZACIÓN 10: machacar. Un tiro, una bandeja, un alley fallido, el balón suelto en el suelo o 12 s sin
    machacar es **nulo** (0);
  - DIFICULTAD 0-15: valor del mate + 3 alley-oop + 2 si saltas a 2,6 m o más + 1 desde el fondo. **Repetir**
    un mate por tercera vez la deja a la mitad;
  - EJECUCIÓN 0-10: 3 + 5 × velocidad de la carrera + hasta 2 por regates (o 2 por coger el pase en el aire);
  - VARIEDAD 0-10: mate nuevo 10, repetido 5, a la tercera 0; −2 si repites exactamente el mismo mate y lado;
  - TIEMPO 0-5: 5 si machacas en 4 s o menos, bajando hasta 0 a los 12 s.
- **Rondas**: CLASIFICACIÓN (2 mates, pasan los 2 mejores de 4) y FINAL (2 mates). En empate gana el rival.
- Rivales: 3 matadores de la IA (BRICK, ROCCO, GHOST o VEX) con notas simuladas con semilla: media 29 / 35 / 40.
- Récord por dificultad y mejor mate; premio de 1 moneda por punto y, por ganar por primera vez, 300 + 3 / 600 + 8
  / 1000 + 15 + bebida pequeña.

## SURVIVAL COURT (v0.19)
- Partidos 3 contra 3 seguidos (a 11 puntos, 2 minutos) contra los equipos temáticos de la IA en un orden
  barajado; la IA empieza en 25 % y sube 7 puntos por victoria (tope 110 %).
- **Cansancio arrastrado**: cada jugador de tu equipo pierde energía máxima tras cada partido:
  `0,03 + 0,02 × energía gastada − 0,03 (descanso por ganar)`, con tope del 50 % (la energía máxima nunca baja
  del 50 %). Medido: un jugador gasta 1,8-3,7 de energía en uno de estos partidos, así que son unos 6-8 puntos
  menos por partido. La pantalla muestra la barra de cada uno.
- **No hay energía de pago**: no se puede recuperar con monedas, gemas ni bebidas. Solo ganando (descanso) o
  empezando una serie nueva.
- Una derrota termina la serie. Salir o reiniciar a mitad de partido cuenta como derrota (se avisa).
- Hitos una sola vez: 2 victorias (250 monedas + 3 gemas), 4 (500 + 8), 6 (900 + 15 + bebida pequeña),
  8 (1500 + 25 + bebida grande). Récord de victorias seguidas.

## DRAFT CHALLENGE (v0.19)
- Eliges tu equipo en 3 rondas de 3 cartas al azar entre todos los personajes listos, **fichados o no**: los
  que no tienes vienen **prestados** solo para este draft (no se desbloquean). El primero que eliges es el que
  manejas; si es prestado, la experiencia del partido va a tu personaje elegido.
- Luego hay que ganar 3 partidos seguidos (a 11, 2 minutos) contra equipos de la IA al 35, 55 y 78 %.
- Una derrota (o salir a mitad) termina el draft. Premio: la primera vez 800 monedas + 12 gemas; después,
  250 monedas por draft completado.

## STREET LAB (v0.20) · `scripts/modes/street_lab.gd` (`StreetLab`)
- Laboratorio libre, sin premios ni derrota, que no cuenta para misiones. Se elige en `_page_lab`:
  - **personaje**: cualquiera de los listos; si no lo tienes, viene prestado (no se desbloquea);
  - **habilidades**: hasta 3 (las ranuras) de su posición, también las que no tienes (🔒), a **nivel 1, 2 o 3**
    (`cfg.skills` y `cfg.skill_lv`, que `_equip_skills` respeta);
  - **defensor**: SIN DEFENSOR, MANIQUÍ (quieto, `frozen`), IA NORMAL (nivel 0,5) o IA DIFÍCIL (1,0). El defensor
    es un personaje de la misma posición que el tuyo;
  - **situación**: FRONTAL (8,2 m), ALA (5,6 / 5,0, alternando el lado), POSTE BAJO (de espaldas, defensor a
    0,95 m) o CONTRAATAQUE (desde 12,5 m con el defensor 2,2 m por detrás);
  - **energía**: INFINITA (se rellena cada fotograma) o REAL.
- Cada **repetición** coloca a los dos jugadores y te da el balón. Termina con canasta, cuando el tiro ya ha
  caído (0,8 s después de tocar suelo o mano, o 4 s después del tiro), si cambia la posesión, si el balón queda
  suelto 3 s o a los 14 s. Luego, 1,4 s de pausa y otra repetición. Se sale desde la pausa.
- **Panel** (arriba a la izquierda): tiros y acierto, puntos, tiros perfectos, regates, desequilibrios y
  pérdidas; las habilidades con su nivel y cuántas veces se activaron; la energía; y las 4 últimas lecturas:
  - regate: nombre, calidad, distancia del defensor y si fue ENLACE; si no salió (sin energía) lo dice con el
    coste; si el defensor lo leyó, cuánto iba al lado malo y cuánto hacía falta; si lo desequilibraste;
  - tiro o mate: tipo, distancia, veredicto del momento (perfecto, pronto, tarde…), presión y probabilidad;
  - robo y tapón; habilidades activadas.
- Pruebas: `-- --solo-v20`. Capturas: `tools/shots_v20.tscn`.

## CUSTOM MATCH (v0.20)
- Antes, el partido rápido tenía formato, rival y dificultad. CUSTOM MATCH (`_page_custommatch`, guardado en
  `Save.data.modes.custom`) deja elegir y **cambia el partido de verdad** (`Modes.custom_cfg`):
  - formato 1 contra 1, 2 contra 2 o 3 contra 3; cancha BLOCK 7, PIER 9 o SKYLINE;
  - **canastas**: 2 y 3 (normal), 1 y 2 (calle) o 2 y 4 (triple de oro) → `pts_two` / `pts_three`;
  - **el mate vale** lo normal, 3 o 4 → `pts_dunk`;
  - gana a 7, 11, 15 o 21; tiempo 2, 3, 5 o 10 minutos; **posesión** de 8, 12 o 24 s (`shot_clock`);
  - nivel de la IA (muy fácil 0,2, normal 0,5, difícil 0,8, leyenda 1,1) y estilo del rival (mixto o uno de
    los 7 equipos temáticos);
  - habilidades SÍ / NO (nadie las usa), talentos SÍ / NO, energía máxima 100 / 75 / 50 % para los 6 jugadores
    (`energy_cap_all`).
- Cuenta partidos y victorias (una vez por partido). Da la experiencia y las monedas de un partido normal.

## Misiones y logros de los modos (v0.20)
- Estadísticas nuevas que suma `QuestTracker`: `mode_games` y `mode_wins` (fin de un escenario de LAST SHOT o
  evento, de un concurso o de una serie), `clutch_wins` (LAST SHOT superado), `contest_pts`, `contest_wins`,
  `dunk_pts`, `dunk_wins`.
- Misiones diarias nuevas: jugar 2 partidos de modos, ganar 1, 12 puntos en TRIPLE CONTEST, 60 puntos de jueces
  en DUNK BATTLE, superar 1 LAST SHOT.
- Logros nuevos (3 niveles): TODOTERRENO (5 / 25 / 100 victorias en modos), FRANCOTIRADOR (30 / 200 / 800 puntos
  de concurso), SHOWMAN (150 / 1000 / 4000 puntos de jueces), SANGRE FRÍA (3 / 10 / 20 LAST SHOT), CAMPEÓN DE
  CONCURSOS (1 / 5 / 20 concursos ganados).

## STORY MODE (v0.21) · `data/career.json`, `scripts/match/career.gd`
- 8 capítulos × 5 desafíos. Tipos: `objectives` (gana al cumplir objetivos), `survive` (defensa: aguanta el tiempo),
  `match` (gana el partido), `clutch` (final ajustado: hay que terminar ganando y cumplir los objetivos, empate =
  derrota), `contest` y `dunk` (concursos con meta).
- Reglas por desafío en `setup`: `court`, `rival_style`, `ai_level`, `score`, `first`, `target`, `time`,
  `pts_two`, `pts_three`, `pts_dunk`, `shot_clock`, `energy_cap_all`, `no_skills`, `no_talents`, `skills`.

| Cap. | Desafíos |
|---|---|
| 1 BLOCK 7 | pase y desmarque · tiro y selección · defensa · rebote y juego interior · final 3x3 |
| 2 EL PUENTE | alley-oops · movimientos de habilidad · robos · activa EN RACHA · final difícil |
| 3 PIER 9 | triples (meta 14) · 1x1 desequilibrios · 2 abajo en 24 s · defensa contra tiradores · final contra regateadores |
| 4 SKYLINE | mate de 34 · bloqueos de rebote · sin habilidades con 4 asistencias · energía al 60 % · final con mate de 3 |
| 5 COPA DEL RÍO | 1x1 a 7 · canastas de 1 y 2 · 1 arriba en 20 s defendiendo · triples (meta 17) · final contra velocistas |
| 6 APAGÓN | sin habilidades ni talentos · pantallas y asistencias · posesión de 8 s · mate de 40 · 3 abajo en 40 s |
| 7 LA CIUDAD | 3 triples y ganar · 1x1 defensivo · triple de 4 · triples (meta 20) · final contra gigantes |
| 8 LEYENDA | 1x1 contra IA al 100 % · 1 abajo en 30 s con energía al 50 % · mate de 45 · defensa contra pasadores · gran final a 21 contra IA leyenda |
