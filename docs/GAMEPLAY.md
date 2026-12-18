# Jugabilidad de COURT RIOT: control, posiciones, habilidades, reglas, tiro, defensa e IA

Todo esto está en el código (`game/scripts/match/match.gd`, `rules.gd`, `player/player.gd`, `ai/team_ai.gd`)
y en los datos (`game/data/positions.json`, `skills.json`, `characters.json`).
Si cambias un número allí, actualízalo aquí.

## Control: MI PERSONAJE (por defecto) o EQUIPO

- **Mi personaje:** eliges personaje (y con él su posición) y lo controlas **todo el partido**. Al pasar, al
  perder el balón o al recuperarlo, el control **no cambia**. Tus compañeros los lleva la IA.
- **Equipo** (Ajustes → CONTROL): el modo anterior; el control pasa al que tiene el balón y en defensa puedes
  cambiar de jugador.
- La cámara sigue sobre todo a tu personaje (peso 0,6 frente al balón en modo «mi personaje»). Cada fotograma
  comprueba que tu personaje, el balón y el aro caben en la imagen, y tu personaje además lejos del joystick y
  de los botones (20 % de cada lado). Si algo se sale, se aleja poco a poco (hasta ×1,35, con la velocidad de
  zoom limitada a 0,3 por segundo); con el balón alto inclina la mirada en vez de alejarse
  (`scripts/camera/game_camera.gd`).

### Botones contextuales

Cuatro botones en posición fija (abajo a la derecha) y joystick a la izquierda. La **función** de cada botón
cambia según la situación y el botón parpadea 0,35 s cuando cambia:

| Botón | Con balón | Sin balón en ataque | Balón en el aire / suelto | En defensa |
|---|---|---|---|---|
| Grande | TIRAR / BANDEJA / MATE / GANCHO | PEDIR | REBOTE | TAPÓN |
| 2 | PASAR | PANTALLA | BLOQUEAR (mantener, v0.16) | DEFENSA (mantener) · CAMBIO en modo equipo |
| 3 | REGATE + dirección (7 regates, v0.5–v0.6: ver `DRIBBLES.md`) · ESPALDAS / ENCARAR (pívot, joystick suelto) | CORTE | — | ROBAR |
| 4 | SPRINT | SPRINT | SPRINT | SPRINT |

- **BLOQUEAR (v0.16, bloqueo de rebote):** con el balón en el aire (tiro o balón suelto), mantener el botón 2 elige
  al rival más cercano (a menos de 2,5 m) y te coloca entre él y el aro, de espaldas, a 0,78 m, con pasos cortos
  (55 % de tu velocidad). Si hay contacto (menos de 0,95 m) y estás más cerca del aro que él, lo empujas hacia
  atrás a 1,3 m/s × fuerza (la diferencia de FUERZA va de ×0,35 a ×1,7) y le quitas la velocidad que llevaba hacia
  el aro; durante 0,35 s acelera la mitad y su alcance de rebote baja 0,3. Con el joystick puedes corregir. Suelta
  y pulsa REBOTE cuando el balón baje. La IA defensora hace lo mismo con su par mientras el balón está por encima
  de 3,3 m. Si tu equipo coge el rebote de un tiro en el que bloqueaste con contacto, cuenta como bloqueo («bo»,
  suma 0,5 en la valoración). Datos: `data/rules.json` → `box_out`.
- **Ritmo (v0.16):** `data/rules.json` → `pace`. Velocidad 4,0–5,7 m/s según el personaje (antes 4,4–6,3), esprint
  ×1,26 (antes ×1,22), aceleración 12–26 m/s² (antes 16–34) pero ×1,5 al frenar o cambiar de sentido, pase de
  10–14 m/s (antes 10,5–15), 2,2 s de pausa tras canasta (antes 1,6) y el check arranca solo a los 1,2 s (antes 0,9).
- **TIRAR:** el tiro empieza al pulsar (sin espera). Si sueltas en menos de 0,17 s es una **finta** (0,38 s,
  conservas el balón). Si mantienes, el balón sale solo en el punto alto con calificación BIEN. Soltar justo en
  el punto alto da PERFECTO (pequeña ventaja). El medidor visual está **apagado por defecto** (Ajustes).
- **PEDIR:** el compañero con balón lo **evalúa**: pasa si estás solo (defensor a más de 1 m; 0,85 m en un
  corte) y la línea de pase tiene riesgo < 0,25. Si no, responde «TE CUBREN» o «LÍNEA CERRADA». No es un
  pase forzado.
- **PANTALLA (v0.4):** te plantas hasta 1,6 s (moverte tras 0,35 s la cancela). La pantalla funciona **solo por
  posición y contacto**: tu cuerpo ocupa sitio y el defensor tiene que rodearte (no te atraviesa ni se le
  desplaza). Si choca contigo, pierde el paso un instante según lo rápido que venía contra ti:
  `0,06 + 0,04 × velocidad de choque × k` segundos (entre 0,06 y 0,35), con
  `k = potencia de pantalla × (0,6 + 0,4 × tu fuerza) / (0,6 + 0,4 × su fuerza)`. Mientras dura, **acelera
  al 35 %** (no corre menos: le cuesta arrancar). Si te movías a más de 1,2 m/s es **pantalla en movimiento**:
  no hay desequilibrio. Aviso «¡PANTALLA!» o «PANTALLA EN MOVIMIENTO».
  La v0.3 frenaba al defensor a ×0,35 de velocidad hasta 0,75 s y la prueba lo hacía correr recto contra el
  pantallista sin rodearlo: de ahí la ventaja exagerada de 3,9 m. Medido ahora en la misma jugada con
  ambos rodeando (`tools/screen_lab.tscn`): ventaja máxima +0,69 m a los 0,65 s (antes +1,86 m), presión
  sobre el tiro si tira en ese momento 0,62 → 0,17 durante 0,6 s, choque a 1,2 m/s y 0,14 s de desequilibrio.
- **CORTE:** arrancada de 0,8 s hacia el aro (+20 % de velocidad) y pide el balón automáticamente. Desde la
  v0.4 el compañero **lee el corte mientras corres** (hasta 0,8 s, «CORTANDO…»): si en ese tiempo se abre la
  línea de pase y te separas 0,85 m, pasa; si no, contesta «TE CUBREN» o «LÍNEA CERRADA».
- **PASAR:** el pase va al compañero hacia el que apuntas con el joystick. Sin joystick, al más libre. Desde la
  v0.4, estar muy solo ya no le gana a la dirección del joystick (el hueco cuenta como mucho 3 m).
- **DEFENSA (mantener):** te colocas solo entre tu marca y el aro, a 1,05 m, de cara a ella.

### Cómo se lee una pulsación (v0.3)

Antes, el significado de un botón se decidía en el paso de física en el que se procesaba el toque, con la
situación de *ese* momento. Si el balón te llegaba entre el toque y su proceso, un PEDIR se convertía en TIRAR.
Además, la finta se medía con el tiempo de simulación: con pocos FPS la suelta llegaba tarde y un toque corto
acababa en tiro. Ahora (`scripts/core/virtual_input.gd`, `scripts/player/human_input.gd`):

1. Cada pulsación tiene un **identificador**, el botón, la **situación en el instante del toque** (con balón,
   ataque sin balón, aire, defensa) y la hora real de pulsar y soltar (`Time.get_ticks_usec`, no FPS).
2. El significado queda **ligado** al pulsar: PEDIR sigue siendo PEDIR aunque recibas con el dedo encima. Si
   al procesarse ya no tiene sentido (p. ej. PEDIR cuando ya tienes el balón), se registra como «ignorada:
   cambió la situación» y no hace nada. Una pulsación **nueva** tras recibir responde de inmediato. No hay
   bloqueo general de 0,2 s.
3. La finta se decide con la **duración real del toque**: menos de 0,17 s = finta, aunque la suelta se procese
   varios fotogramas tarde.
4. Si pulsas mientras tu jugador está ocupado (pase, regate, robo…), la pulsación se **guarda** hasta 0,6 s y
   se aplica al quedar libre. Si caduca o la sustituye otra, se registra como perdida o sustituida.
5. Cada pulsación acaba con **un** resultado en el registro (pase, tiro, finta, pedir, pantalla, corte,
   regate, giro, espaldas, gancho…). Las pruebas y el laboratorio cuentan pérdidas (sin resultado) y
   duplicados (más de un resultado).

**Laboratorio de controles** (ENTRENAMIENTO → LABORATORIO DE CONTROLES): un compañero guarda el balón quieto
hasta que lo pidas; en pantalla salen las últimas pulsaciones con su duración y resultado, y los contadores
PULSACIONES / PERDIDAS / DUPLICADAS / IGNORADAS.

## Reglas de la casa (no son el reglamento oficial de 3x3)

- Canasta desde dentro del arco: **2 puntos**. Desde fuera (más de 6,75 m del aro, o en la esquina a 6,6 m
  o más del centro): **3 puntos**.
- Gana quien llega a **21** (configurable: 11, 15 o 21). Si se acaba el tiempo (**3 min**, configurable:
  2, 3 o 5), gana quien vaya por delante. Con empate hay **prórroga**: gana la siguiente canasta.
- El reloj de partido solo corre con el balón vivo.
- **Reloj de posesión de 12 s.** Se para con el balón en el aire tras un tiro. Si el balón toca el aro, se
  reinicia para quien lo recupere. Al llegar a 0, el balón pasa al rival.
- **Sacar el balón:** tras un robo o un rebote defensivo, el equipo debe llevar el balón fuera del arco antes
  de anotar. Una canasta sin sacar **no vale** y la posesión cambia. El rebote ofensivo no obliga a sacar.
- Tras cada canasta el rival hace **check ball** en lo alto de la zona (8,3 m del aro).
- **Fuera de banda:** posesión para el equipo que no tocó el balón el último.
- **Interferencia:** tocar un tiro que ya baja hacia el aro, encima del aro, concede la canasta.
- **(v0.23) Pisar fuera:** con el balón en las manos no se puede salir de la pista (el jugador se queda en la
  línea). Coger un balón suelto o recibir un pase con los pies fuera es fuera: saque para el otro equipo.
- **(v0.23) Mates que se salen:** probabilidad `0,03 + 0,55·defensa − 0,1·mate − 0,06·fuerza (+0,05 alley-oop)`,
  entre 1 % y 45 %. Cuenta como tiro fallado y el balón queda en juego para el rebote.
- **(v0.23) Desequilibrio por grados:** según cuánto se pasa el defensor del umbral de lectura (menos de 0,7 →
  grado 1, menos de 1,6 → grado 2, más → grado 3); duración ×0,7 / ×1 / ×1,65.
- **(v0.23) Órdenes:** PANTALLA, CORTE y ABRIR (botón sobre el joystick o teclas 1, 2 y 3), solo con la
  posesión. La IA las cumple 8 s (ABRIR, 14 s).

## El balón: una sola autoridad

`Ball` (`scripts/ball/ball.gd`) tiene un estado explícito: `HELD` (alguien lo tiene), `PASS`, `SHOT`, `LOOSE`
o `DEAD`. Solo `Ball.give()` asigna poseedor; los jugadores nunca se lo quedan por su cuenta. Las pruebas
comprueban en cada paso que nunca hay dos poseedores ni un `HELD` sin poseedor.

- Física a 60 Hz con 4 subpasos: gravedad, choque con el aro (como toro), con el tablero y el poste (cajas),
  frenado al pasar por la red y botes en el suelo.
- La **canasta** se cuenta cuando el centro del balón cruza el plano del aro **de arriba abajo**, dentro del
  aro, y solo **una vez por tiro**.
- Lo que se dibuja (el balón en la mano durante el bote) es solo visual: la lógica no depende de ello.

## Posiciones

Cada personaje tiene una posición (`positions.json`). La posición cambia **movimiento, alcance, ritmo y
decisiones de la IA**, no solo atributos; los atributos del personaje se aplican encima.

| | Base (PG) KAI | Escolta (SG) NOVA | Alero (SF) GHOST | Ala-pívot (PF) BRICK | Pívot (C) ROCCO |
|---|---|---|---|---|---|
| Velocidad × | 1,04 | 1,02 | 1,00 | 0,96 | 0,92 |
| Aceleración × | 1,12 | 1,05 | 1,00 | 0,94 | 0,90 |
| Giro × | 1,15 | 1,05 | 1,00 | 0,92 | 0,88 |
| Velocidad de pase × | 1,15 | 1,00 | 1,00 | 0,95 | 0,92 |
| Ritmo del tiro × | 1,00 | 1,12 | 1,04 | 0,96 | 0,94 |
| Alcance extra (tapón/rebote) | 0 | 0 | 0,04 m | 0,08 m | 0,14 m |
| Rango de mate extra | 0 | 0 | 0,2 m | 0,45 m | 0,3 m |
| Potencia de pantalla | 0,6 | 0,6 | 0,8 | 1,25 | 1,35 |
| Bloqueo de rebote | 0,6 | 0,6 | 0,8 | 1,15 | 1,3 |
| Movimiento base | regate a mitad de energía | gatillo rápido | **giro** | contacto | **juego de espaldas + gancho** |

- **Giro (alero):** con balón, yendo hacia el aro a más de 2,2 m/s con un defensor delante a menos de 1,9 m,
  el botón 3 hace un giro de 0,5 s que lo rodea; el defensor puede quedarse clavado 0,35 s
  (`0,25 + 0,4·manejo − 0,35·velocidad del defensor`).
- **Juego de espaldas (pívot):** con balón entre 1,2 y 5,6 m del aro, el botón 3 te pone de espaldas. Empujando
  hacia el aro ganas terreno (más si eres fuerte y el defensor no). TIRAR lanza un **gancho** (medio paso, más
  difícil de taponar: la presión cuenta ×0,6, también mientras estás de espaldas; base −0,05 y −0,06 por metro a
  partir de 1,6 m). El botón 3 vuelve a encarar.
- **Animaciones propias (v0.3, `blender/anims.py`):** `spin`/`spin_L` (pivote sobre un pie, la otra pierna
  barre por detrás, balón protegido con las dos manos; el juego gira el modelo 360° hacia el lado de salida),
  `screen` (base ancha, manos cruzadas delante de la cadera) y `screen_hit` (encaja el choque), `post`/`post_L`
  (cadera baja, bote bajo con la mano exterior, antebrazo libre en barra, mirada al aro por encima del hombro)
  y `hook` (hombro libre hacia el aro, despega con un pie y sube la rodilla contraria, el brazo barre por
  encima de la cabeza; eventos `takeoff` 0,27 s · `release` 0,47 s · `land` 0,8 s; el cuerpo se pone de lado
  90° durante el gancho).
- **Alineaciones:** tus compañeros completan lo que te falta (base → pívot + alero; alero → base + pívot;
  interior → base + alero; 2 contra 2: base ↔ pívot). El rival rota entre PG-SF-C, SG-PF-C y PG-SG-PF (3v3),
  PG-C y SG-PF (2v2) o tu misma posición (1v1).
- **Saque:** sube el balón quien tiene más manejo + rol de base.

## Habilidades equipables

Catálogo en `game/data/skills.json` (10 habilidades, al menos 2 por posición). Cada una tiene: id, nombre,
descripción, posiciones compatibles, tipo de activación (contextual o pasiva), condición, animación de vista
previa, recarga, precio de desbloqueo, valores por nivel y texto de efectos con números.

- **Ranuras: 2** por personaje (decisión provisional propia, no se atribuye a ninguna referencia). Nivel máximo 3;
  mejorar cuesta 150 y 300 monedas. Las de precio 0 empiezan desbloqueadas.
- Se activan solas al hacer la acción base en la condición indicada (no hay botón extra). Aviso «HABILIDAD ·
  nombre» (o «RIVAL · nombre») y lista de recargas bajo la barra de energía.
- **IA:** lleva las gratuitas de su posición a nivel 1 (nivel 2 en difícil), así nadie tiene ventaja ilimitada.

| Habilidad | Posiciones | Efecto a nivel 1 (mejora por nivel) |
|---|---|---|
| Cambio relámpago | PG, SF | regate ×0,75 de duración (−0,05), +8 % de dejar atrás (+4), impulso ×1,25 |
| Lectura de pase (pasiva) | PG, SG, SF | +0,3 m para interceptar (+0,1), +6 % de intercepción (+3) |
| Recibir y tirar | SG, SF | tiro en el 1 s tras recibir: ×1,2 más rápido, +6 % (+2) |
| Paso atrás | SG, PG | tirando hacia atrás con defensor a < 2,2 m: retrocede 1 m, presión ×0,55, base ×0,94; recarga 2,5 s |
| Tiro tras parada | SF, SG, PG | tiro corriendo sin penalización de equilibrio, +5 % (+3) |
| Bandeja a contramano | SF, PG, SG | bandeja con defensor cerca: tapón ×0,45, presión ×0,7 |
| Mate potente | PF, C | +0,6 m de rango de mate (+0,15), tapón ×0,5, aturde 0,6 s a defensores a < 2 m |
| Palmeo | PF, C, SF | rebote ofensivo en el aire a < 1,5 m del aro: lo empuja dentro (45 % +8) |
| Tapón dirigido | C, PF | tapón ×1,12; 70 % (+10) de que el balón vaya a un compañero |
| Bloqueo de rebote (pasiva) | C, PF | +15 % de alcance propio al rebote; −25 % al rival que tienes detrás |

Página **HABILIDADES** del menú: lista (desbloqueadas, bloqueadas con precio, incompatibles con tu posición),
detalle con números del nivel actual y del siguiente, EQUIPAR / QUITAR / COMPRAR / MEJORAR y vista previa
animada con tu personaje al fondo.

### Ampliación v0.9: 31 habilidades en cuatro tipos

- **Ranuras: 3** (antes 2). Tipos: ◎ **se activa sola** (contextual, 15) · ○ **pasiva** (11) · ✸ **activa** (3):
  la lanzas con el botón morado junto a PASAR (o la tecla Q) y tiene recarga · ▣ **estética** (2): solo cambia la
  celebración; no ocupa ranura ni da ventaja.
- **IA:** además de las gratuitas, cada posición lleva una de firma (`ai_extra` en `skills.json`): base → pase sin
  mirar, escolta → fade, alero → paso europeo, ala-pívot y pívot → hachazo. Las activas las lanza cuando le
  convienen (racha con el balón cerca del aro, muro defendiendo al que tiene el balón, segundo aire sin energía).

| Habilidad nueva | Tipo | Animación | Efecto a nivel 1 (mejora por nivel) |
|---|---|---|---|
| Molino | se activa sola | molino | mate sin rivales a < 2,5 m: +15 % de energía (+5) para todo tu equipo |
| Hachazo | se activa sola | hachazo | +0,3 m de rango de mate (+0,1), tapón ×0,7 (−0,1) |
| Paso europeo | se activa sola | europeo | bandeja con defensor delante a < 2,2 m: zigzag, presión ×0,55 (−0,07), tapón ×0,6 (−0,1); recarga 3 s |
| Bombita | se activa sola | bombita | TIRAR penetrando a 2,4–4,8 m con defensor a < 2 m: parábola alta, base 0,42 + 0,3·finalización (+4 %), presión ×0,6, tapón ×0,5 |
| Fade | se activa sola | fade | tiro con defensor a < 1,5 m: te alejas 0,5 m en el aire, presión ×0,65 (−0,07), base ×0,93 (+0,02); recarga 2 s |
| Pase picado | se activa sola | pase picado | rival a < 1,2 m de la línea: el balón bota, alcance de intercepción ×0,6 (−0,08), pase 15 % más lento |
| Pase sin mirar | se activa sola | sin mirar | tu defensor a < 2 m: intercepción ×0,5 (−0,1); recarga 2 s |
| Lanzador | pasiva | — | alley-oop desde +0,8 m más lejos (+0,3), fallos de recepción ×0,7 (−0,1) |
| En racha | activa (40 s) | — | 6 s (+1): +6 % de acierto (+2), velocidad ×1,06 (+0,02) |
| Muro | activa (40 s) | — | 6 s (+1): +15 % de presión sobre el tiro (+5), +8 % de robo (+3) |
| Segundo aire | activa (45 s) | — | +40 % de energía al momento (+10) |
| Pulmones | pasiva | — | recuperación de energía ×1,25 (+0,1) |
| Francotirador | pasiva | — | triples sin defensor a < 2,5 m: +5 % (+2) |
| Media distancia | pasiva | — | tiros de dos en suspensión: +4 % (+2) |
| Defensa pegajosa | pasiva | — | ±0,3 m (+0,1) de margen en la distancia buena del arco de defensa |
| Anticipación | pasiva | — | +6 % de robo (+3) |
| Muelles | pasiva | — | +8 % de alcance en el rebote (+4) |
| Fuerza en la zona | pasiva | — | bandeja o gancho con defensor a < 1,2 m: presión ×0,8 (−0,05) |
| Al cielo / Con calma | estética | celebraciones | solo cambian la celebración al encestar |

**Mate a una mano (sin habilidad):** si machacas lanzado (más de 4,2 m/s) sin un rival a menos de 1,6 m, el mate
es a una mano; si no, a dos manos. El orden de elección es: molino → hachazo → una mano → dos manos.
Pruebas con números: `tests/tests_v09.gd` (`--solo-v09 --verbose` los imprime).

### Exclusivas y variantes (v0.24)
- **Sangre fría (ZURI)**: con el reloj quemando (últimos 20 s del partido, sin prórroga, o posesión por debajo
  de 4 s) el tiro gana +5 % (+2 % por nivel) y la presión del defensor pesa un 25 % menos (+5 % por nivel).
  Se calcula en `Match.clutch_time()` y `shot_chance`.
- **Manos de sombra (OMEN)**: +5 % de robo (+1,5 % por nivel) y, tras robar, esprint gratis de 1,2 s (+0,2 s
  por nivel) (`try_steal`).
- **Regates variantes**: x_doble, x_amago y x_tijera cambian un regate base por otro (ver `docs/DRIBBLES.md`).

## Modelo de tiro

Al pulsar TIRAR empieza el salto. El momento ideal de soltar es el evento `release` de la animación
(fotograma 16 de 30 fps = 0,533 s; antes con el ritmo de la posición y de «Recibir y tirar»).

`timing = momento de soltar − release` (negativo = pronto, positivo = tarde).

El acierto depende **sobre todo** de atributos, distancia y defensa; el momento de soltar lo ajusta
(v0.14, valores en `data/rules.json` → `shot_timing`):

| Timing | Calificación | Multiplicador |
|---|---|---|
| \|t\| ≤ 0,035 s (NOVA: 0,050 s) | **PERFECTO** | × 1,15 |
| \|t\| ≤ 0,08 s | BUEN TIRO | × 1,0 |
| \|t\| ≤ 0,16 s | TEMPRANO / TARDE | × 0,85 |
| \|t\| > 0,16 s | MUY TEMPRANO / MUY TARDE | × 0,6 |

**v0.14:** si mantienes el botón, el tiro sale solo 0,14 s después de `release` y cuenta como **TARDE** (antes
salía a 0,06 s y contaba como BIEN, así que soltar a tiempo no importaba). Soltar antes de 0,17 s (duración
real del toque) es una finta. Una pulsación hecha como PEDIR nunca se convierte en tiro.

Tras soltar se ve el **veredicto** (`Match.shot_verdict`): el momento y, si lo hay, por qué era difícil, con la
probabilidad que tenía: FUERA DE RANGO (triple a más de 8,6 m), TIRO FORZADO (presión ≥ 0,85), BIEN DEFENDIDO
(presión ≥ 0,5) o DESEQUILIBRADO (tiro en carrera). Junto al medidor, una barra roja de PRESIÓN.

La IA también suelta pronto o tarde: su error es `±timing_sd × 1,6` (fácil 0,1 · normal 0,07 · difícil 0,045 s).

**Probabilidad base** según la distancia `d` al aro y los atributos (0..1):

- Cerca (d < 2,2 m): `0,52 + 0,36·bandeja`
- Media distancia: `0,27 + 0,43·media − 0,018·(d − 2,2)`
- Triple: `0,16 + 0,42·triple − 0,06·max(0, d − 7,4) − 0,08·max(0, d − 8,6)` (fuera de rango, v0.14)
- Gancho (v0.14): `0,58 + 0,34·bandeja − 0,1 − 0,07·max(0, d − 1,6)` (antes −0,05 − 0,06; entraba el 66 %)
- Bandeja y mate no tienen timing: `0,58 + 0,34·bandeja`.

**Probabilidad final** = base × timing × (1 − 0,55·presión) × cansancio × equilibrio × especialidad.

- **Presión** (0..1): el defensor más molesto según distancia (empieza a 1,9 m), si está delante entre tú y
  el aro, si está saltando (×1,35) y si es más alto.
- **Cansancio:** `0,85 + 0,15·energía` (la energía baja al esprintar).
- **Equilibrio:** × 0,85 si tiras corriendo a más de 3 m/s.
- **Especialidad:** NOVA × 1,08 en triples con poca presión; ROCCO × 1,06 cerca del aro.
- **Habilidades:** suman a la base o multiplican la presión o el resultado (ver tabla de habilidades).
- **Reglas fijas:** ya **no** hay tiro «verde» que entra siempre. Con presión ≥ 0,85 el máximo es 35 %.
  El resultado se limita a 2 %–95 %.

**Aleatoriedad reproducible:** todas las tiradas usan un generador xorshift32 (`scripts/core/rng.gd`) con la
semilla del partido. Misma semilla y mismas entradas = mismo partido (lo comprueba una prueba).

Si el tiro falla, el balón se lanza **contra el hierro** (un punto del aro) para que rebote de verdad.

**Bandeja o mate:** si pulsas TIRAR a menos de 3,4 m y vas hacia el aro (o a menos de 2,2 m), es bandeja o mate.
Hay mate si `mate ≥ 0,6` (a menos de 3,3 m), o si `mate ≥ 0,45` yendo en sprint con el camino libre (a menos
de 2,6 m). El mate se cuelga del aro y puede taponarse si un defensor ya está en el aire al lado.

## Defensa: nada es automático

- **Robo** (botón de acción en defensa): ventana de la animación (fotogramas 4–9). Tienes que estar a menos de
  1,45 m y de cara. Probabilidad `0,16 + 0,32·robo − 0,24·manejo` (+0,12 si la mano del bote está a tu lado,
  −0,05 si no; +0,1 si el rival está tirando o pasando; −0,1 durante un cambio de mano), entre 3 % y 60 %.
  Si fallas, te quedas un momento sin poder hacer nada.
- **Tapón** (TIRAR en defensa): saltas; la ventana va de los fotogramas 8 a 16. Solo tapona si tu mano llega
  a menos de 0,6 m del balón en los 0,35 s después de soltar. **Una sola tirada por salto** (v0.14), en el punto
  en que la mano pasa más cerca del balón (antes se tiraba en cada fotograma y el tapón era casi seguro). Probabilidad
  `(0,12 + 0,38·tapón + 0,4·(tu altura − la suya)) × (0,4 + 0,6·cercanía)`, entre 3 % y 65 %.
  A una bandeja o un mate se le puede taponar antes de que suelte el balón (entre 3 % y 60 %).
- **Intercepción de pase:** se decide al lanzar el pase según la línea del pase y la posición de los
  defensores. KAI pasa con un 25 % menos de riesgo.
- **Regates** (v0.5, `DRIBBLES.md`): un defensor que va hacia el lado equivocado más rápido que un umbral pierde el equilibrio 0,55 s; sin azar.
  Cada regate tiene enfriamiento propio (v0.12, 1,2–2,4 s); el botón REGATE muestra la cuenta atrás y la IA respeta la misma regla.
- **Rebote:** gana quien llega con la mano al balón; el salto de rebote da más alcance según el atributo.

### Arco de defensa (v0.7)

La referencia tiene un arco delante del rival que marcas, verde si estás bien colocado y rojo si no
(confirmado en guías; ver `DUNK_NATION_PARITY.md`). La regla y los números de COURT RIOT son propios
(`data/rules.json`, «guard_arc»; código en `match.gd`, `guard_q`).

- **Calidad del arco (0 a 1)** = distancia × línea:
  - **distancia:** vale 1 entre 0,8 y 1,7 m del atacante; baja a 0 en 0,35 m (pegado: te supera con un
    paso) y en 2,7 m (demasiado lejos);
  - **línea:** el coseno entre «atacante → tú» y «atacante → aro». Vale 0 por debajo de 0,3 (más de 72°) y 1
    desde 0,85 (menos de 32°). A menos de 0,9 m del aro solo cuenta la distancia.
  - Desequilibrado o en el aire: 0.
- **Verde** desde 0,55 (unos ±53° delante del atacante, hacia el aro). El dibujo es un arco de 120° a 1,1–1,25 m
  del atacante, orientado al aro, alrededor del que tiene el balón si está a menos de 3,5 m (si no, de tu marca).
  Se puede ocultar en Ajustes (ARCO DE DEFENSA); el efecto sigue.
- **Efectos** (iguales para ti y para la IA):
  - **Tiro:** la presión de cada defensor se multiplica por `1 − 0,6·k + k·calidad`, con k = 0,2. Bien
    colocado ×1,08; de lado o detrás ×0,88.
  - **Robo:** +6 puntos de probabilidad con el arco verde; −4 con el rojo.
  - **Regate:** el umbral para desequilibrarte sube `0,5·(calidad − 0,5)` m/s. Bien colocado aguantas mejor el
    amago; mal colocado caes antes.
  - **Penetración:** si el atacante corre hacia el aro a más de 2 m/s y un defensor con el arco verde está en
    su camino (a menos de 1,15 m, delante), corre a ×0,8: choque de cuerpos.

### Alley-oop (v0.7)

Decisión propia (`data/rules.json`, «alley»; `match.gd`, `alley_ok`, `_launch_alley`; animación «alley»).
- **Cuándo sale:** al PASAR a un compañero que:
  - machaca bien (mate ≥ 60: GHOST, BRICK, ROCCO);
  - está **cortando** (pulsó CORTE o hace un corte de la IA) y sigue yendo hacia el aro;
  - está a 1,6–5,2 m del aro y delante de él;
  - y tú estás a más de 3 m.

  Si no se cumple todo, es un pase normal: un pase a un compañero que solo se mueve no se convierte en
  alley-oop por sorpresa. Mientras se cumple, el compañero lleva el **aro blanco** en el ejercicio ALLEY-OOP.
- **Cómo va:**
  1. Pase alto (0,62–1,2 s de vuelo) al punto donde estarán sus manos.
  2. El receptor corre y salta en el momento justo para recibir en el fotograma de recepción (desfase
     medido: 0,017 s, un fotograma).
  3. Lo arma detrás de la cabeza y machaca en el fotograma del mate.
- **Fallo:** el balón se escapa con probabilidad `0,32 − 0,14·pase − 0,1·mate + 0,4·presión`, entre 4 % y 65 %.
  La presión mide a los defensores cerca de la recepción, contando lo que se acercan durante el vuelo (3 m/s
  tras 0,4 s de reacción). El mate se puede taponar como cualquier mate.
- **IA:** busca el alley-oop si un compañero corta y la recepción está libre (presión < 0,4). Lo ve más quien
  pasa mejor.

### Azar reproducible (arreglo v0.7)

El generador (xorshift32) daba números casi 0 en las primeras tiradas con semillas pequeñas: la primera
tirada valía de media 0,003 en las semillas 1–100. Ahora la semilla se mezcla y se descartan 8 tiradas
(media 0,51). Cambian todas las secuencias, así que las cifras de simulación de antes de la v0.7 no se
pueden comparar una a una con las nuevas.

## IA

La IA usa exactamente las mismas entradas que el jugador humano (`Intent`): no se teletransporta, no sabe si un
tiro va a entrar y no tiene ventajas físicas.

- **Defensa:** asigna marcas buscando la permutación de menor coste (prefiere el mismo puesto), se coloca
  entre su par y el aro, se hunde según lo lejos que esté el balón y ayuda si un rival supera a su defensor.
  Antes de cada tiro decide una sola vez si salta a taponar y cuándo, con error.
- **Ataque:** el poseedor decide entre sacar el balón, penetrar, tirar (valor esperado ≥ 0,86 con 1,45 m de
  espacio, o ≥ 0,7 con poco reloj), pasar, finta (7 % si le cubren), juego de espaldas (pívot), cambio de mano,
  amague o esperar. El **pívot** con un defensor a menos de 2,3 m, entre 1,8 y 5,6 m del aro, juega de espaldas
  (probabilidad 0,6 × 1,3 por decisión) antes de plantearse penetrar; de espaldas empuja hacia el aro y lanza
  el gancho al llegar a 2,2 m o al agotar su tiempo (0,8–2,2 s); si el defensor se separa más de 2,6 m, encara. Los demás ocupan los huecos de su posición (`positions.json` → `ai.spots`), hacen cortes,
  ponen pantallas al compañero con balón (sobre todo PF y C) y piden el balón.
- **Petición del humano:** se evalúa al momento (ver PEDIR); si acepta, pasa tras 0,05 s + 40 % de su reacción.
  Un corte se sigue leyendo 0,8 s (ver CORTE).
- **Pantallas (v0.4):** el defensor ve los cuerpos que tiene delante (1,3 m en normal; 0,9 fácil, 1,7 difícil)
  y los **rodea** por el lado más corto, con el mismo joystick que un humano. El atacante con balón **usa la
  pantalla** de un compañero: si el pantallista está a menos de 2,8 m y su defensor pegado a él, pasa rozando
  al pantallista por el otro lado y decide (tirar o penetrar) al salir.
- **Fintas:** el defensor del tirador «pica» (salta) con probabilidad 45 % / 30 % / 18 % (fácil / normal /
  difícil), menos si su atributo de tapón es alto.
- **Rebote:** bloquea al rival, persigue el balón con una predicción sencilla y salta.

**Dificultad:**

| | Fácil | Normal | Difícil |
|---|---|---|---|
| Tiempo de reacción | 0,45 s | 0,28 s | 0,17 s |
| Error al soltar el tiro (desviación) | 0,10 s | 0,07 s | 0,045 s |
| Frecuencia de robos | baja | media | alta |
| Ayudas defensivas | no | sí | sí |
| Salta a taponar | 35 % | 55 % | 70 % |

Referencia de las simulaciones IA contra IA (6 partidos, v0.2): unos 27 puntos por partido entre los dos
equipos y alrededor de 49 % de acierto (en v0.1, con el tiro «verde», eran 28 y 60 %). Es una medida de
equilibrio entre IAs, **no** prueba que el juego sea divertido para una persona: eso necesita partidas reales.

## Economía y progreso (local, de prueba)

- **Monedas:** 20 por partido, +30 si ganas, +1 por cada punto tuyo. Sirven para desbloquear y mejorar
  habilidades. Se guardan en el dispositivo: **se pueden manipular** y no valen para nada competitivo.
- Tres niveles distintos (v0.4), cada uno con un efecto concreto y un límite:

| | Cómo sube | Qué da | Límite |
|---|---|---|---|
| **Cuenta** | toda la XP (partidos, carrera, ejercicios) | +5 % de monedas por nivel desde el 2 | +25 % (nivel 6); no cambia nada en la cancha |
| **Personaje** | la mitad de la XP de cada partido con él; 300 + 100·(n−1) por nivel | 1 punto de talento en los niveles 2, 4, 6 y 8 | nivel 10, 4 puntos |
| **Habilidad** | con monedas (150 y 300) | sus efectos por nivel (página HABILIDADES) | nivel 3, 2 equipadas |

- **Talentos** (`data/talents.json`): 3 por posición, 2 rangos cada uno, +2 a un atributo por rango (o +1/+1).
  Como mucho **+4 por atributo** y nunca más de 99. La página PROGRESIÓN muestra el efecto con el número real
  del juego (p. ej. «TRIPLE 74 → 76 (triple a 7 m sin defensa: 47 % → 48 %)»). Reiniciar es gratis. La IA no
  tiene talentos.
- **Recompensas una sola vez:** cada partido tiene una clave única y cada desafío o ejercicio la suya
  (`career:c1_3`, `drill:pase`). Se guardan en `granted`: repetir, reiniciar la app o volver a abrir el
  resultado no vuelve a pagar. Comprar una prenda o habilidad que ya tienes no cobra.

## Vestuario (v0.4)

Cuatro ranuras (camiseta, pantalón, zapatillas, accesorios) con dos variantes por personaje: la base y un
conjunto alternativo propio (camiseta de manga corta, pantalón largo, otras zapatillas y accesorios). Solo
estética: **no cambia atributos**. Se compra con monedas (150/150/120/80) o se gana en la carrera; se ve en el
menú (el modelo gira) y en el partido, también con los colores del equipo rival. Cada prenda es una malla del
GLB (`<modelo>_<ranura>_<variante>`) con el mismo esqueleto; se muestra una variante por ranura.

## Carrera · capítulo 1 «La cancha del Block 7» (v0.4)

Cinco desafíos en orden (`data/career.json`); cada uno se abre al superar el anterior. Juegas con tu personaje
(salvo el 4, con ROCCO); los compañeros completan las posiciones que faltan sin repetir personaje. Todos tienen
introducción, objetivos medidos con los eventos del partido, condición de derrota, REINTENTAR y una recompensa
que se entrega una sola vez.

| | Desafío | Formato | Gana | Pierde | Recompensa (1.ª vez) |
|---|---|---|---|---|---|
| 1 | Pase y desmarque | 2c2, 150 s | 3 pases recibidos tras PEDIR/CORTE y 2 asistencias | 3 pérdidas | accesorios alternativos |
| 2 | Tiro y selección | 1c1, 120 s | 4 canastas, 2 con presión < 0,4 | 4 tiros con presión ≥ 0,7 | zapatillas alternativas |
| 3 | Defensa | 2c2, 120 s, saca el rival | aguantar el tiempo con 3 recuperaciones | el rival llega a 9 | pantalón alternativo |
| 4 | Rebote y juego interior (con ROCCO) | 2c2 | 3 rebotes y 2 canastas interiores | se acaba el tiempo | camiseta alternativa de ROCCO |
| 5 | Final 3c3 | a 11, 180 s | ganar el partido | perderlo | 250 monedas y la camiseta alternativa de tu personaje |

## Entrenamiento guiado (v0.4)

Además de TIRO LIBRE y del LABORATORIO DE CONTROLES, seis ejercicios (`data/drills.json`, `scripts/match/drill.gd`).
Cada repetición coloca a los jugadores, dice qué hacer, detecta la ejecución con los mismos eventos del partido
y explica el fallo con números; se completa con 2 o 3 aciertos (la primera vez: +40 monedas, +60 XP). En los
ejercicios la IA no roba.

| Ejercicio | Acierto | Ejemplos de explicación del fallo |
|---|---|---|
| Finta | finta (toque < 0,17 s) y luego tiro o 1,2 m de penetración en 1,6 s | «Mantuviste TIRAR 0,48 s: eso es un tiro» |
| Pase | pase al compañero sin defensor (aro blanco) | «Pasaste a GHOST, con el defensor a 0,9 m» · «Te lo cortaron» |
| Pantalla | pantalla quieta a < 1,4 m del defensor con choque, o que tu compañero saque 1,8 m | «Pusiste la pantalla a 3,3 m» · «Te moviste a los 0,4 s» |
| Corte | CORTE y recibir a menos de 4 m del aro | «Pediste el balón sin cortar y tu defensor estaba en medio» |
| Rebote | saltar con el balón bajando y cogerlo | «Saltaste pronto: el balón aún subía 0,9 m por encima del aro» |
| Posición | base: regate a < 1,6 m y superarlo (2 m, o 1 m y por delante) · escolta: tirar < 1 s tras recibir · alero: giro a < 1,9 m con el joystick hacia el balón · ala-pívot: mate · pívot: espaldas y gancho | «Moviste el joystick a 92° y salió Crossover. Para Giro: …» |

## Iluminación (v0.3)

- **Jugadores oscuros, causa 1 (color):** los colores de los personajes van horneados en el color de vértice, en
  espacio lineal. El renderizador de Godot los volvía a convertir de sRGB a lineal, de modo que cada color quedaba
  elevado a ~2,2. Las pieles oscuras casi desaparecían (ROCCO, piel `#5b3926`, salía con el brazo en (27, 9, 5)).
  Comprobado midiendo píxeles: el modelo «doble conversión + tonemap fílmico» predice 28 para ROCCO y 75 para
  NOVA, y la captura dio 27 y 77. `shaders/character.gdshader` deshace esa conversión. Ahora ROCCO sale con el
  brazo en (98, 51, 27), como en Blender.
- **Jugadores oscuros, causa 2 (sombra):** el sol bajo (28°) desde la izquierda hacía que el edificio de ese lado
  (14 m) proyectara ~26 m de sombra sobre toda la cancha. Los edificios, el depósito, los carteles y los focos ya
  no proyectan sombra; los jugadores, el aro y los bancos sí.
- **Luz de jugadores:** una luz direccional suave sin sombra, solo para la capa de los jugadores
  (`PlayerVisual.CHAR_LAYER`), llega desde el lado de la cámara y algo a la derecha (energía 0,6). Da volumen a la
  cara que ve la cámara (el sol llega desde atrás a la izquierda) sin aclarar la cancha.
- Revisado con `game/tools/look.gd`: filas de los cinco personajes de frente y de espaldas, primeros planos y
  las cuatro zonas de la cancha (izquierda, derecha, bajo el aro, arriba).


## Ejercicios de regate (v0.5)
- **REGATES:** cada regate de tu posición por turno; si sale otro, dice el ángulo usado y el sector correcto;
  si falta energía, el coste y lo que quedaba.
- **ENLACES:** hesitación → salida, crossover → penetración, entre piernas → paso atrás, giro → bandeja,
  retroceso → pase y regate → parada y tiro.

### Ampliación v0.10: alley-oop por tipo, pase por la espalda, gancho en carrera

- **Alley-oop:** el tipo se decide al lanzar el pase. Molino (habilidad) si la presión sobre el punto de recepción es
  < 0,35; hachazo con la habilidad; a una mano si el receptor entra desde el ala (> 35° del eje del aro) con presión
  < 0,25; si no, a dos manos. Todos atrapan en el mismo fotograma (0,5 s tras el despegue), así que el pase es el mismo.
  El molino del alley también da energía al equipo y el hachazo también reduce el tapón.

| Habilidad nueva | Tipo | Animación | Efecto a nivel 1 (mejora por nivel) |
|---|---|---|---|
| Pase por la espalda | se activa sola (recarga 1,5 s) | pase por la espalda | PASAR corriendo (> 2,2 m/s) a un compañero a > 70° de tu dirección: conservas el 85 % de la velocidad (+5), intercepción ×0,6 (−0,1) |
| Gancho en carrera | se activa sola (recarga 2 s) | gancho | bandeja con un rival a < 1,6 m (sin europeo): gancho desde 1,7 m del aro, presión ×0,8 (−0,07), +4 % (+2) |

- **Ejercicio MOVIMIENTOS:** quien machaca practica molino y hachazo; quien no, paso europeo y bombita; todos, fade,
  pase picado y pase por la espalda. El ejercicio presta la habilidad del paso.

### Ampliación v0.11: misiones, logros y capítulo 2

- **Misiones del día:** 3 de 15 (`data/missions.json`), elegidas con la fecha (`Quests.refresh`). Cuentan partido,
  carrera y ejercicios; en ejercicios solo las repeticiones acertadas (`drill_ok`). Se recogen a mano.
- **Logros:** 15 contadores de toda la historia (`Save.data.stats`) con 3 niveles; cada nivel paga 100/150, 250/300 o
  500/600 (monedas/XP).
- **Qué cuenta como tuyo:** tu jugador; con control de equipo, todo tu equipo. Alley-oop: pasándolo o rematándolo.
  «Movimiento de habilidad»: europeo, bombita, fade, gancho en carrera, mates a una mano, hachazo y molino, alley-oop
  a una mano / molino / hachazo, pase picado, sin mirar y por la espalda.
- **Capítulo 2 (LA LIGA DEL PUENTE):** se abre tras la final del capítulo 1.

| Desafío | Formato | Gana | Pierde | Ayudas |
|---|---|---|---|---|
| 2-1 POR EL AIRE | 2c2, fácil, 180 s | 2 alley-oops | 4 pérdidas | compañero iluminado cuando el pase sería alley-oop |
| 2-2 SHOW EN LA PINTURA | 1c1, normal, 150 s | 3 canastas con movimiento | 6 tiros forzados | prestadas: europeo, bombita, fade |
| 2-3 LADRONES DEL PUENTE | 2c2, normal, 120 s, empieza el rival | aguantar con 2 robos/tapones tuyos | rival a 9 | — |
| 2-4 MODO BESTIA | 2c2, normal, 150 s | activar EN RACHA y 4 canastas | 4 pérdidas | prestadas: EN RACHA, europeo, fade |
| 2-5 LA FINAL DEL PUENTE | 3c3, difícil, 240 s | ganar (a 15) | perder | — |


## v0.14 · Arreglos de juego medidos con `tools/balance.tscn`

- **Interferencia:** un tiro que aún no ha tocado el aro y sigue por encima de él no se puede coger como rebote.
- **Tiros buenos que entran:** si el tiro va a entrar, el error va hacia el fondo o a los lados (nunca hacia el
  aro delantero) y el arco garantiza una caída de ≥ 50° (`Match._min_arc`). Antes 1 de cada 4 triples «buenos»
  rozaba el aro delantero y salía.
- **Rebote:** los defensores se colocan entre su par y el aro tras un tiro (`box_rate`: fácil 0,45, normal 0,8,
  difícil 0,95); un rival pegado y más cerca del aro te quita 0,18 de alcance de rebote (`rules.json → rebound`);
  quien tira de media o larga distancia vuelve a defender salvo que el balón le caiga cerca; en ataque solo
  pelea el rebote el más cercano o el grande.
- **Estadísticas nuevas** (`Player.stats`): pases intentados/completados, pérdidas, rebotes de ataque/defensa,
  pantallas que frenan, mates. **Valoración** por posición y **MVP** (`scripts/match/rating.gd`, `data/rating.json`).
