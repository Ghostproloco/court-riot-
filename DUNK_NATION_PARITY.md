# Comparación con Dunk Nation 3X3 (referencia de jugabilidad)

COURT RIOT toma de Dunk Nation 3X3 **la forma de jugar y la profundidad de sus sistemas**. No copia nombres,
personajes, logos, interfaz, música, modelos ni nombres de habilidades: todo eso es propio.

## Cómo se ha investigado (2026-12-16)

- Las páginas indicadas (gamingcypher.com, toucharcade.com, gameskinny.com) **no se pudieron abrir**: la red de este
  entorno bloquea esos dominios. Se usó un buscador web, que devuelve resúmenes de esas y otras guías.
- No se han podido ver vídeos de partidos. **Nada sobre cámara, ritmo o animaciones está verificado.**
- Las guías encontradas son de 2017–2019. El juego pudo cambiar después.

Fuentes de los resúmenes:
[GameSkinny, guía de principiante](https://www.gameskinny.com/tips/beginners-guide-to-dunk-nation-3x3/) ·
[SegmentNext, guía](https://segmentnext.com/2017/08/07/dunk-nation-3x3-beginners-guide/) ·
[TouchArcade](https://toucharcade.com/games/dunk-nation-3x3) ·
[Gaming Cypher](https://gamingcypher.com/dunk-nation-3x3-now-available-mobile/) ·
[SEAGM News](https://news.seagm.com/dunk-nation-3x3/) ·
[Touch, Tap, Play](https://www.touchtapplay.com/dunk-nation-3x3-cheats-tips-strategy-guide/) ·
[LevelWinner](https://www.levelwinner.com/dunk-nation-3x3-ultimate-guide-17-tips-cheats-tricks-for-ruling-the-court/) ·
[Gamezebo](https://www.gamezebo.com/walkthroughs/dunk-nation-3x3-tips-cheats-and-strategies/)

Tipos de dato: **V** = verificado en una fuente (resumen de buscador) · **VID** = observado en vídeo (ninguno) ·
**P** = propuesta de COURT RIOT · **?** = pendiente de verificar.

## Tabla

| Sistema | Referencia comprobada | Tipo | Estado actual (v0.1) | Diferencia | Trabajo necesario | Prioridad |
|---|---|---|---|---|---|---|
| Control de un jugador | Cada jugador lleva un personaje en partidas 1v1/2v2/3v3 en tiempo real | V | Control de equipo: el mando salta al que tiene el balón | Grande | Modo «mi personaje» fijo; el cambio de jugador queda para un modo aparte | 1 |
| Botones de ataque | Tiro, pase y cambio de mano (crossover); joystick abajo a la izquierda, botones abajo a la derecha | V | Tirar, pasar, regate, sprint | Pequeña | Mantener; añadir acciones sin balón | 1 |
| Botones de defensa | Tapón, robo y sprint | V | Tapón, robo, cambio, presión | Pequeña | Quitar «cambio» del modo individual | 1 |
| Finta | Un toque rápido en tiro hace una finta | V | No existe | Falta | Toque breve = finta; mantener = tiro, sin espera | 1 |
| Mate | Ir recto al aro y mantener tiro hace un mate | V | Mate/bandeja contextual al pulsar cerca del aro | Pequeña | Ajustar condiciones (dirección hacia el aro) | 2 |
| Acierto del tiro | Una guía dice que depende sobre todo de los atributos, no tanto de la posición | V (una fuente) | Medidor de timing con mucho peso (PERFECTO ×1,35, verde seguro) | Grande | Bajar el peso del timing; medidor opcional; atributos y presión mandan | 1 |
| Arco de defensa | Aparece un arco delante del rival marcado; verde si estás bien colocado, rojo si no | V | No existe | Falta | Arco propio de colocación defensiva con efecto real en la presión | 2 |
| Pedir balón, pantallas, cortes | Ninguna fuente lo describe | ? | Pedir balón solo para la IA | Desconocida | Implementar como propuesta propia (pedir, pantalla, corte) | 1 (P) |
| Posiciones | Cinco: base, escolta, alero, ala-pívot y pívot. Escolta: media y larga distancia. Alero: completo. Ala-pívot: interior y mates | V | Tres personajes (base, escolta, pívot) | Faltan alero y ala-pívot | GHOST (SF) y BRICK (PF) con modelo; diferencias de movimiento, alcance y decisiones | 1 |
| Habilidades (skills) | Movimientos especiales que se activan en ciertas condiciones; se equipan; se mejoran con oro; ganan experiencia al jugar equipadas | V | No existen | Falta | Catálogo propio en datos; activación por condición; niveles | 1 |
| Talentos | Pasivos; se equipan; mejoran solos mientras están equipados | V | No existen | Falta | Sistema propio de talentos pasivos | 3 |
| Número de ranuras | No encontrado | ? | — | — | Decisión provisional propia: 2 habilidades + 1 talento | P |
| Modo carrera / historia | Partidos contra la CPU en progresión | V | No existe | Falta | Capítulo 1 propio | 3 |
| Competición 1v1, 2v2, 3v3 | Sí, en tiempo real contra personas | V | Solo 3v3 contra IA | Falta 1v1 y 2v2 | 1v1 y 2v2 contra IA; online más tarde | 3 |
| Clasificatoria (Ladder) | Partidas de rango con tabla de clasificación | V | No existe | Falta | Solo con servidor real (no se finge contra bots) | 5 |
| Práctica / entrenamiento | Modo práctica para mejorar | V | Tiro libre en media pista | Parcial | Ejercicios guiados | 3 |
| Reglas: puntos y valor | 2 puntos dentro del arco, 3 fuera | V | Igual | — | Mantener | — |
| Reglas: objetivo, tiempo, posesión | No encontrado | ? | 21 puntos, 3 min, 12 s (decisión propia) | Desconocida | Formatos configurables y documentados como propios | 2 |
| Cámara y ritmo | No verificado (sin vídeos) | ? | Tres cuartos alta | Desconocida | Ajustar para leer bien a MI personaje | 2 |
| Progresión | Niveles, oro para mejorar habilidades | V (parcial) | Nivel de cuenta y XP | Parcial | Monedas locales, nivel de habilidad, nivel de personaje | 3 |
| Personalización | No encontrado en detalle | ? | Pantalla pendiente | — | Vestuario modular propio | 4 |
| Social (amigos, clubes) | No encontrado en detalle | ? | No existe | — | Tras el online real | 5 |

## Decisiones tomadas en esta actualización

1. **Modo principal = mi personaje.** Elijo personaje (posición) y lo llevo todo el partido. Los otros cinco son IA.
   El control de equipo sigue existiendo como opción en Ajustes.
2. **Toque breve en TIRAR = finta**; mantener y soltar = tiro. El tiro empieza al pulsar (sin espera); si sueltas
   antes del despegue, se convierte en finta.
3. **Timing con menos peso** y medidor desactivado por defecto: manda el atributo, la distancia y la presión.
   (Ranuras: la decisión provisional queda en **2 habilidades**; los talentos aún no existen.)
4. **Habilidades equipables** activadas por condición (como describen las guías), con nombres y efectos propios.
5. Reglas de partido: siguen siendo propias y configurables, porque no se pudieron verificar las del original.

## Estado tras v0.2 (2026-12-16)

Etiquetas: **implementado y probado** (prueba automática o captura) · **sin probar** (hecho, sin prueba) ·
**parcial** · **pendiente** · **bloqueado**. «Probado» aquí significa pruebas automáticas sin gráficos y
capturas en Linux; **nada se ha probado aún en un iPhone real**.

| Sistema | Estado | Evidencia / qué falta |
|---|---|---|
| Control de un personaje | implementado y probado | Pruebas: sigo con KAI tras pasar y tras perder el balón; modo equipo aparte |
| Botones contextuales (con balón / sin balón / defensa) | implementado y probado | Pruebas de etiquetas y entrada táctil; falta probar en móvil real |
| Finta (toque breve) y tiro mantenido | implementado y probado | Prueba: toque = FAKE conservando el balón; mantener = tiro «bien» |
| Pedir balón (evaluado, no forzado) | implementado y probado | Pruebas: solo → me pasan; cubierto → «TE CUBREN» |
| Pantalla, corte, defensa intensa | sin probar | Hechas y usadas por la IA (pantallas en las simulaciones); sin prueba dedicada |
| Peso del timing reducido, sin «verde» | implementado y probado | Modelo nuevo en GAMEPLAY.md; simulaciones 27 pts / 49 % |
| Arco de defensa | implementado y probado (v0.7) | Arco verde/rojo con efecto en tiro, robo, desequilibrio y penetración; ejercicio DEFENSA: ARCO; 18 pruebas en `tests_v07.gd`; capturas en `docs/media/v0.7/`. Sin probar en un móvil |
| Cinco posiciones | implementado y probado | GHOST y BRICK con modelo propio; prueba de diferencias de perfil, giro (SF) y juego de espaldas (C) |
| Habilidades (10, 2+ por posición) | implementado y probado | Catálogo en datos; pruebas de efecto (mate, rebote, tiro en carrera); se activan en partido |
| Pantalla de habilidades | implementado (captura) | Equipar/quitar/comprar/mejorar y vista previa; sin prueba de toque en móvil |
| Talentos | pendiente | P5 |
| 1v1 y 2v2 contra IA | implementado y probado | Simulaciones 1v1 y 2v2 terminan sin errores de posesión |
| Carrera capítulo 1 | pendiente | P5 |
| Entrenamiento con ejercicios | parcial | Sigue siendo tiro libre en media pista |
| Clasificatoria / salas / social / online | pendiente | Necesita servidor autoritativo; no se finge con bots |
| Progresión (monedas, nivel de habilidad y de personaje) | implementado y probado | Prueba: comprar, mejorar, equipar, guardar y cargar; economía local manipulable |
| Vestuario | pendiente | P5 |
| Cámara centrada en mi personaje | sin probar | Peso 0,55 hacia mi jugador; falta valorarlo jugando |

## Catálogo de movimientos con balón (v0.5 · entrega 1)

**Tipos:** C = confirmado en una fuente · V = visto en vídeo (no aplicable: no he podido ver vídeos desde
este entorno) · P = decisión propia · ? = pendiente de verificar.

- Que la referencia tiene **cambio de mano** está confirmado (C, ver la tabla de arriba).
- **No he podido verificar** cómo elige entre varios regates ni qué lista tiene (?). Las páginas que pasó la
  persona no cargan aquí (el DNS está bloqueado) y dos búsquedas no lo aclaran.
- El catálogo de 14 viene del encargo; los nombres, la animación y las reglas son propios (P).

| # | Movimiento | Tipo | Implementado | Animado (L/R) | Integrado (control, IA, ejercicio) | Probado | Pendiente |
|---|---|---|---|---|---|---|---|
| 1 | Crossover | P | ✅ | ✅ | ✅ | ✅ pruebas + medida del balón + capturas | probar en un móvil |
| 2 | Entre las piernas | P | ✅ | ✅ | ✅ | ✅ | idem |
| 3 | Por detrás | P | ✅ | ✅ | ✅ | ✅ | idem |
| 4 | Hesitación | P | ✅ | ✅ | ✅ | ✅ | idem |
| 5 | Giro | P | ✅ | ✅ (cuerpo de la v0.3, balón nuevo) | ✅ | ✅ | un enlace de 72 algo rápido (`KNOWN_ISSUES.md`) |
| 6 | Retroceso | P | ✅ | ✅ | ✅ | ✅ | idem |
| 7 | Paso atrás (tras regate) | P | 🟡 enlace | ⬜ animación propia (usa la del tiro) | ✅ enlace y ejercicio | ✅ | animación propia |
| 8 | Parada y tiro | P | 🟡 enlace | ⬜ (tiro) | ✅ | ✅ | animación de frenada |
| 9 | Doble crossover | P | ⬜ (se puede encadenar dos) | ⬜ | ⬜ | ⬜ | movimiento propio |
| 10 | Amago de crossover (in-and-out) | P | ✅ v0.6 | ✅ | ✅ (sector 250°–330°, IA, ejercicios REGATES y ENLACES) | ✅ pruebas + medida del balón + capturas + vídeo | probar en un móvil |
| 11 | Cambio de ritmo (frenada y arrancada) | P | ⬜ | ⬜ | ⬜ | ⬜ | todo |
| 12 | Media vuelta | P | ⬜ | ⬜ | ⬜ | ⬜ | todo |
| 13 | Euro-step (finalización) | P | ⬜ | ⬜ | ⬜ | ⬜ | entrega 3 |
| 14 | Protección en poste (sellar) | P | 🟡 espaldas (v0.3) | ✅ espaldas | ✅ | ✅ | variantes |

**v0.12:** todos los regates con bote tienen **enfriamiento propio** (`dribbles.json`, `cd`; botón con cuenta
atrás) —en Dunk Nation los regates también tienen recarga; los valores de aquí son propios, no medidos de ese juego—
y el balón bota de verdad: la palma lo empuja hacia abajo y lo recibe; el bote sigue al cuerpo. Medido con
`ball_track` (85 de 86 combinaciones dentro de criterio) y `tests_v12.gd`.

**Criterio de «completo»** (del encargo): control + lógica + animación + balón + defensa + sonido + prueba.
Los movimientos 1 a 6 y el 10 (v0.6) lo cumplen. En la v0.6 los 1 a 6 se rehicieron con la postura de bote
nueva (brazo libre en barra) y el esqueleto de 40 huesos, y se volvieron a medir (1 caso de 86 fuera de
criterio, el de siempre):
- **Sonido:** zapatillas al empezar y bote al tocar el suelo.
- **Prueba:** `tests_v05.gd`, `tools/ball_track.gd` y las capturas de `docs/media/v0.5/` y `docs/media/v0.6/`.

## Petición de la v0.6: «todo igual a Dunk Nation»

La persona pidió que el menú, los regates y todo lo demás sean iguales a Dunk Nation. Límite que se mantiene:
- **Sí:** acercar la jugabilidad (qué se puede hacer, cómo se encadena, el ritmo) y el **flujo** del menú
  (qué pantallas hay y en qué orden).
- **No:** copiar su interfaz, su arte, sus modelos, sus animaciones, sus nombres ni sus sonidos. El aspecto
  sigue siendo propio de COURT RIOT.
- La captura del menú llegó en la v0.8 y se usó para la organización de la portada.

## v0.7: más sistemas de la referencia

| Sistema | Referencia | Tipo | Estado | Evidencia / qué falta |
|---|---|---|---|---|
| Arco de defensa | Arco delante del rival marcado, verde si estás bien colocado, rojo si no | V (guías) | ✅ implementado | Regla, números y efectos propios (`GAMEPLAY.md`). Falta probarlo con personas y en un móvil |
| Alley-oop | Las guías encontradas no lo describen | ? / P | ✅ implementado | Decisión propia: pase a un compañero que machaca y corta; animación propia; IA y ejercicio. Falta probarlo en un móvil |
| Menú | Captura que mandó la persona | V (captura) | ✅ v0.8 (organización) | Misma colocación: perfil y nivel arriba a la izquierda, monedas arriba a la derecha, iconos plegables a la izquierda, personaje con aura en el centro, modos grandes con personaje a la derecha, accesos abajo. Aspecto propio. Sin LADDER/PVP/club/chat (necesitan servidor) |
| Personajes | Estilo anime de la referencia | V (captura) | 🟨 v0.8 | Bases CC0 de VRoid, adaptadas. No son sus personajes. Falta más variedad de caras y ropa |

## v0.9: movimientos y habilidades

| Sistema | Referencia | Tipo | Estado | Evidencia / qué falta |
|---|---|---|---|---|
| Habilidades como movimientos especiales que se equipan | Guías: «movimientos especiales que se activan en ciertas condiciones; se equipan» | V | ✅ ampliado (31) | Nombres, efectos y animaciones propios. Las activas con botón y las estéticas son decisión propia (P) |
| Variedad de mates | No verificado en detalle (sin vídeos) | ? / P | ✅ 5 (dos manos, una mano, hachazo, molino, alley-oop) | Elección por situación y habilidad, decisión propia |
| Paso europeo, bombita, fade | No verificado | P | ✅ | Habilidades propias con efecto medido (`tests_v09.gd`) |
| Pase picado y sin mirar | No verificado | P | ✅ | Picado: bota de verdad a medio camino; sin mirar: menos intercepción |
| Ranuras de habilidad | No encontrado | ? | 3 (antes 2) | Decisión propia |
| Alley-oop por tipo | No verificado | P | ✅ v0.10 (dos manos, una mano, molino, hachazo) | Decisión propia; medido en `tests_v10.gd` |
| Pase por la espalda, gancho en carrera | No verificado | P | ✅ v0.10 | Habilidades propias con efecto medido |
| Entrenamiento de cada movimiento | No verificado | P | ✅ v0.10 (MOVIMIENTOS) | Ejercicio propio con explicación de fallos |
| Sonidos de los movimientos | No verificado | P | 🟨 v0.10 | Sintetizados y propios; sin escuchar en este entorno |
| Misiones diarias | No verificado en detalle | ? / P | ✅ v0.11 (3 al día de 15, locales) | Catálogo y recompensas propios; sin servidor, usa la fecha del móvil |
| Logros | No verificado en detalle | ? / P | ✅ v0.11 (15, con 3 niveles) | Nombres y metas propios |
| Carrera por capítulos | Partidos contra la CPU en progresión | V | ✅ capítulos 1 y 2 (10 desafíos) | Historia, personajes y objetivos propios |


## v0.13: economía (fichar, gemas, grado, objetos)

Investigado el 2026-12-17 con el buscador. Las páginas no se abren desde este entorno: solo hay resúmenes, de
guías de 2017–2019. Los detalles están en `docs/ECONOMY.md`.

| Sistema | Referencia | Tipo | Estado | Diferencia |
|---|---|---|---|---|
| Dos monedas (gemas y oro) | FAQ oficial: gemas de logros o compradas; oro de eventos o cambiando gemas | V | ✅ gemas y monedas | Gemas solo jugando; sin compras |
| Fichar por posición con oro o gemas | Guías y FAQ: menú Sign, por posición | V | ✅ FICHAR | Precios propios; se empieza con KAI |
| Nivel de personaje ≤ nivel de equipo | Guía | V | ✅ (nivel de cuenta) | — |
| Bebida de XP / pociones | Guía y página de eventos | V | ✅ bebida pequeña y grande | Valores propios |
| Entrenar el grado (letra) en el nivel 10 | Guía | V | ✅ C→B→A→S en los niveles 4, 7 y 10 | Niveles intermedios propios (con el máximo en 10 no había nada que hacer hasta el final) |
| Balones de entrenamiento | Página de eventos | V | ✅ | — |
| Premios por entrar y eventos | Guías | V | ✅ premio diario de 7 días | No hay eventos semanales |
| Tarjeta mensual, gastar gemas, VIP | FAQ y eventos | V | ⛔ no se hace | Son pagos con dinero real |
| Paquetes de la clasificatoria | FAQ | V | ⛔ | Necesita servidor |
| Fragmentos, lotería | No encontrado | ? | — | — |
| Aspecto de sus personajes | — | — | ⛔ no se copia | La persona pidió personajes «igual que los de ellos»; se mantiene un aspecto propio |
