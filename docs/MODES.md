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

## Pendiente de los modos del encargo (punto 28)
- TRIPLE CONTEST, DUNK BATTLE, SURVIVAL COURT, DRAFT CHALLENGE, STREET LAB, CUSTOM MATCH ampliado y
  STORY MODE de 8 capítulos: **no están hechos** y no aparecen en el menú.
- Más misiones y logros ligados a los modos.
