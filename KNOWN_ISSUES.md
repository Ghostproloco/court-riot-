# Problemas conocidos

## Bloqueos
- **APK de Android:** el SDK de Android se descarga de `dl.google.com`, que está bloqueado por la red de este
  entorno. Sin el SDK, Godot no puede exportar el APK. Solución: exportar desde un ordenador con Android Studio
  (gratis) o permitir ese dominio.
- **Probado solo en Linux con render por software** (lavapipe / llvmpipe y SwiftShader en Chromium). No se ha
  probado en ningún móvil ni con GPU real. Las mediciones de `docs/PERFORMANCE.md` comparan configuraciones en
  ese entorno; no son FPS de un móvil.

- **Versión web en el visor de Claude:** no se pudo comprobar que arranque dentro del visor (el navegador de
  comprobación no tiene WebGL). En Chromium normal sí arranca y se juega. Si en el iPhone no carga, el motivo más
  probable es la política de seguridad del visor con WebAssembly o la memoria de Safari (~40 MB de descarga).
- (v0.24) La web ya tiene barra de carga con porcentaje y MB. Probada en Chromium de escritorio (también con la red
  frenada a 4 MB/s); **no en Safari**. La descarga total es de **73,6 MB** (paquete de 45 MB en base64 + motor de
  32 MB): en datos móviles es mucho, y en un iPhone con poca memoria puede no arrancar (sin probar).

## v0.28 (RIOT POWER, jugadores con más vida)
- Los 9 poderes comparten la misma pose de activación (`power_up`); lo que cambia es el efecto, el color y la
  presentación. No hay una animación de cuerpo propia para cada poder.
- La pose de poder solo se ve si el jugador no lleva el balón (con balón sigue botando, para no soltarlo).
- ECLIPSE (OMEN) mueve al jugador de golpe: se ven los destellos de salida y llegada, pero no hay animación de
  desaparición.
- MURALLA da una zancada instantánea de hasta 1,4 m hacia el tirador antes de saltar.
- El gesto de pedir el balón es estético: sale a ratos cuando el compañero está solo y quieto; no cambia a quién
  pasa la IA.
- La cabeza sigue el balón con un giro de hasta 60°; si el balón queda justo detrás, mira al frente.
- En pantallas lentas la presentación del poder dura lo mismo en tiempo real (1,25 s), aunque el partido solo
  se congela 0,55 s.
- La barra de poder no se guarda entre partidos ni cuenta para misiones o logros.
- Equilibrio medido solo IA contra IA; con una persona jugando no está medido.
- No probado en un móvil real.

## v0.27 (formas de tiro, MOVIMIENTOS, caída)
- Las formas de tiro se diferencian en la flexión y en el punto de suelta; el salto (altura) lo pone el juego y es
  igual en las tres.
- En la caída de grado 3 la mano apoya «cerca» del suelo según el personaje; no hay contacto exacto (sin IK de mano).
- En la vista previa de MOVIMIENTOS el personaje lleva el balón en la mano también en la caída y en algunos mates de
  alley-oop (en el partido el balón va donde debe).
- Los regates no se desbloquean por nivel todavía: dependen de la posición y de las habilidades.
- No probado en un móvil real.

## v0.25 (PROJECT REBORN, fases A y B)
- (v0.26) **Caras**: ya tienen rasgos propios (ojos, mandíbula, barbilla, cejas), pero los cambios son moderados y
  no hay expresiones que cambien durante el partido. La nariz no se toca. El peinado nuevo de ZURI (mechones hacia
  atrás) es una apuesta de estilo: de espaldas parece un erizo; **falta que lo vea la persona**.
- (v0.26) **Estilos de movimiento**: las diferencias entre estilos son sutiles. Afectan a la postura, el bote, la
  carrera, la defensa y el tiro; los regates, mates y celebraciones todavía son iguales para todos.
- **Ropa**: con camiseta y pantalón del mismo color y la franja negra de la cintura, de lejos parece un vestido.
- La locomoción sigue sin «bloquear» el pie de apoyo al suelo: en
  defensa los pies pueden deslizar un poco cuando el jugador se desplaza.
- La interpolación nueva se revisó fotograma a fotograma solo en el tiro de KAI y en la defensa; el resto pasa
  las pruebas automáticas, pero no se ha mirado una a una.
- Las chicas (NOVA, MIRA y ZURI) quedan bajo el rango de hombros de la tabla del laboratorio, que está pensada
  para hombres; es deliberado.

## v0.24 (contenido)
- ZURI y OMEN tienen 8 prendas cada uno, pero no hay variantes de cara ni de pelo nuevas para ellos.
- Regates: 10 en total (7 base + 3 variantes). Los variantes reutilizan poses de los base; el doble cruce solo se
  ha visto en capturas fijas, **no en movimiento a ojo**.
- Los retos de OMEN están puestos a ojo (30 robos, 5 tobillos rotos fuertes, 3 victorias ajustadas, 16 desafíos de
  la historia). Pueden ser lentos o rápidos para una persona real.
- `tools/balance.tscn` no simula a ZURI con persona (usa los 5 personajes originales).
- `match.gd` (~1900 líneas) y `player.gd` (~1400) siguen sin partir.
- La textura de la pista de la playa tiene manchas grandes; se ve bien en capturas pero puede parecer sucia.
- El online no existe: `docs/ONLINE.md` explica qué haría falta y cuánto costaría. No hay usuarios, rankings ni
  emparejamiento reales.

## v0.23 (IA y juego)
- En IA contra IA la energía casi nunca baja (media 0,99): la IA guarda energía, pero se recupera tan deprisa
  que la reserva apenas entra en juego. Con una persona que esprinta mucho sí se nota.
- Las ÓRDENES solo se han probado por código y en capturas, **no con el dedo** ni en un móvil.
- El PF sigue saliendo poco de MVP (5 de 40 partidos) aunque su valoración cuenta más rebotes y bloqueos.
- En la captura de «¡TOBILLOS ROTOS!» la caída se ve poco: el cuerpo baja 16 cm y resbala; puede hacer falta más.

## v0.22 (repeticiones, música, RIOT PASS)
- **La música no la ha escuchado nadie**: está comprobada por números (volumen, sin recorte, bucle sin salto),
  no de oído. Puede sonar repetitiva (40-45 s en bucle).
- La repetición solo se ha visto en escritorio con render por software. En el móvil guarda unos 240 fotogramas
  × 6 jugadores (poca memoria), pero no se ha medido si la cámara lenta va fluida.
- La repetición usa la animación y la posición grabadas, no las partículas ni los efectos del momento.
- Los 7 modelos pesan unos 3,4 MB más en total por las 3 celebraciones (la web también).
- El RIOT PASS es local: la «temporada» no caduca ni cambia sola. Una temporada 2 necesitaría datos nuevos.

## v0.21 (STORY MODE)
- Nadie ha jugado los 30 desafíos nuevos a mano. Las metas (puntos de concurso, mate mínimo, niveles de la IA,
  segundos de los finales ajustados) están puestas a ojo y con el «mono»; algunas pueden ser demasiado fáciles o
  difíciles en el móvil.
- No hay escenas animadas de historia: el texto del organizador sale en la pantalla del desafío y en la intro.
- Las recompensas de los capítulos nuevos son monedas, XP, gemas y objetos de la bolsa; no hay prendas nuevas.
- El concurso de mates de la historia necesita elegir mate en el panel; en el de triples la cancha es BLOCK 7.

## v0.20 (STREET LAB y CUSTOM MATCH)
- STREET LAB no se ha jugado a mano: la duración de cada repetición (14 s máximo) y la pausa (1,4 s) están
  elegidas a ojo.
- En STREET LAB el defensor es siempre de la misma posición que tu personaje; no se puede elegir quién.
- El panel del laboratorio ocupa la esquina superior izquierda; en un iPhone con muesca puede quedar justo
  (se respeta la zona segura, pero no se ha visto en un iPhone).
- En CUSTOM MATCH con «1 y 2» el tiro libre de calle no existe (no hay tiros libres en el juego); la canasta de
  dentro vale 1 y la de fuera 2.
- CUSTOM MATCH da la experiencia y las monedas de un partido normal aunque elijas la IA más fácil.

## v0.19 (concursos, supervivencia y draft)
- **Ningún concurso se ha jugado a mano.** El tiempo del concurso de triples se calibró con un tiro perfecto
  inmediato (27,5 s para 25 balones); una persona tardará más. Puede que NORMAL (50 s) o DIFÍCIL (42 s) sean
  demasiado justos en el móvil.
- Las notas de los rivales del concurso de mates son simuladas (media 29 / 35 / 40, sin animación): no los ves
  machacar.
- En DUNK BATTLE el alley-oop depende del corte y del momento del pase, igual que en el partido. Con los dedos
  puede costar más que en las pruebas: con toques emulados solo se probaron mates sin alley.
- En DUNK BATTLE se machaca desde 3,9 m (en el partido, 3,3 m). Si pulsas TIRAR cuando ya pasaste el aro, sale
  un tiro y el intento es nulo (se explica en pantalla).
- La versión web con render por software va algo más lenta que el reloj real; el tiempo del concurso cuenta el
  tiempo del juego, no el de la pared.
- El cansancio de SURVIVAL se midió con partidos de la IA contra la IA; si una persona esprinta más, se
  cansará más rápido (es la idea, pero sin medir).
- En DRAFT las cartas son al azar entre los personajes listos: puede tocar un equipo sin base o sin pívot.
- Salir de SURVIVAL o DRAFT a mitad de partido (también si Safari descarga la pestaña) cuenta como derrota.

## v0.18 (modos offline)
- Las 20 situaciones de LAST SHOT y los eventos **no se han jugado a mano**. Solo sé que empiezan con su marcador,
  tiempo y balón y que terminan bien. Su dificultad real está sin medir.
- En los partidos de prueba sin mandos, la IA rival (nivel 0,5) solía ganar las situaciones de ataque, pero eso no
  dice cómo se sienten con un jugador.
- La IA de nivel 1,02–1,15 (ELITE, LEYENDA, copa de oro) es «difícil, algo más rápida»; no se ha comprobado que
  siga siendo divertida.
- Eventos y premios dependen de la fecha del dispositivo: cambiándola se pueden repetir. Es un guardado local sin
  servidor, igual que el premio diario.
- Los cruces de la copa entre equipos de la IA se deciden al 50 % con semilla; no tienen en cuenta el estilo.
- En LAST SHOT el reloj de posesión (12 s) puede ser mayor que el tiempo que queda; se muestra igual.
- Salir de KING OF THE COURT a mitad cuenta como derrota también si el juego se cierra (por ejemplo, si Safari
  descarga la pestaña). Es a propósito, pero puede molestar en el móvil.

## v0.17 (fichajes, estrellas, inventario)
- ICON y SECRET existen como categorías con precio, pero **no hay personajes** de esas categorías todavía.
- La cresta de VEX y las coletas de MIRA se revisaron en capturas con render por software, no en un móvil.
- Equilibrio con VEX y MIRA de rivales (24 partidos 3x3): tiro de campo 46–47 % (antes 48 %), mates 74–82
  (antes 94). Con 7–8 partidos por personaje no se puede decir si están fuertes o flojos.
- La presentación del fichaje tiene sonido, pero en este entorno no hay audio: no se ha oído.
- El ritmo de la economía (cuánto se tarda en fichar o en llegar a 5 estrellas) es una estimación, no una prueba con
  personas. Del nivel 1 al 30 de personaje hacen falta unos 49.000 XP; además, el nivel de cuenta sigue siendo tope.
- Arrastrar para girar en el VESTUARIO se probó con un evento de arrastre simulado, no con un dedo.

## Arte
- **v0.13:**
  - el pelo nuevo de ROCCO está generado por código: los mechones son conos con aristas y el borde del contorno se
    ve en cada uno, así que de cerca se nota que es geometría sencilla;
  - la luz de los personajes se ha bajado a mano (`ANIME_DIFFUSE` 0,5, `ANIME_AMBIENT` 0,6 en `player_visual.gd`)
    mirando capturas con render por software; en la pantalla de un móvil puede verse más oscura o más clara;
  - el flequillo de GHOST tiene un corte recto, con algún diente en el borde.
- **v0.12:** el enfriamiento de cada regate (1,2–2,4 s) es una decisión propia sin probar con las manos; puede que
  convenga acortarlo. «Por la espalda → giro» encadenados (KAI): un fotograma del balón a 0,235 m (límite de
  `ball_track` 0,21) al empezar el giro. Las animaciones de tiro, mates y celebración tienen dedos pero no se
  revisaron una a una de cerca. Los retratos de la portada (botones PARTIDO, CARRERA…) siguen hechos con los modelos
  de la v0.11. El rendimiento con 62 huesos por personaje no se ha medido en un móvil.
- **v0.9:** las animaciones nuevas se revisaron en imágenes sueltas y en el vídeo; el molino gira el brazo por el
  costado y el balón puede rozar la cadera desde algunos ángulos. Las celebraciones no tienen balón (se suelta antes).
  (Desde la v0.10 el molino y el hachazo tienen su propio sonido de mate.)
- **v0.11:** las misiones del día dependen de la fecha del dispositivo y todo está en el guardado local: se puede
  manipular. No vale para nada competitivo (no hay ranking ni servidor).
- **v0.11:** la dificultad del capítulo 2 se midió con la IA jugando por ti, no con una persona. El 2-1 (alley-oop)
  depende de que sigas la ayuda del compañero iluminado; sin ella, la IA no lo consigue nunca en 150–180 s.
- **v0.11:** el sonido `reward` no se ha escuchado.
- **v0.10:** los sonidos nuevos no se han escuchado (no hay audio en este entorno); solo se comprobaron sus
  números. El ejercicio MOVIMIENTOS presta la habilidad durante el ejercicio (no hace falta tenerla).
  Los alley-oop se ven en las capturas con la cámara de revisión; en el partido la cámara normal está más lejos.
- **v0.9, cámara:** las capturas de `docs/media/v0.9/` usan una cámara de revisión más cercana que la del partido;
  en el juego los movimientos se ven desde la cámara normal (más lejos).
- **v0.8, personajes anime:** el contorno negro dibuja cada personaje dos veces (sin medir en un móvil; con
  calidad baja se quita). Algunos bordes de la camiseta en la axila se ven algo duros de cerca. (Arreglado en la v0.9: en
  PERSONAJES las fichas ya no tapan al personaje.) ROCCO tiene menos triángulos (16 900) porque lleva rapado.
- El número de KAI avisa «dorsal fuera de la camiseta» al generarse (un vértice); a la vista está bien.
- Desde la v0.6 los modelos tienen 31 300–33 000 triángulos cada uno (antes 26 000–27 000), por los codos,
  rodillas y dedos. **Sin medir en un móvil.** (Lo que sigue se midió con los modelos de la v0.4.)
- Los modelos base tenían unos 26 000–27 000 triángulos cada uno. En el partido se dibuja el detalle reducido del
  importador (umbral de 2 px: ~88 000 primitivas en total con sombras, antes 147 000). Sin medir en un móvil real
  (`docs/PERFORMANCE.md`).
- El borde del pelo parece un gorro en algunas vistas. (Las sisas con picos se arreglaron en la v0.6.)
- Caras: mejoradas poco en la v0.6; siguen siendo sencillas.
- En `run` algunos ángulos de brazo pueden verse raros.
- En la postura de defensa los brazos quedan muy abiertos.
- Las animaciones están generadas por código, no capturadas: correctas pero rígidas en algunos momentos.

## Juego
- (v0.16) El ritmo y el bloqueo de rebote solo se han probado en simulación y con toques emulados: falta saber si
  en un móvil el ritmo se siente bien y si mantener BLOQUEAR y luego pulsar REBOTE es cómodo con dos dedos.
- (v0.16) Mientras mantienes BLOQUEAR, mover mucho el joystick (más de la mitad) anula la colocación automática:
  te mueves tú, pero el empujón sigue si hay contacto.
- (v0.16) El rival bloqueado no intenta rodear al bloqueador de forma activa: solo empuja hacia su sitio.
- **v0.15:**
  - Pier 9: bajo los focos el naranja de tu equipo se ve algo amarillo;
  - Skyline cuesta más de dibujar que Block 7 (render por software: unos +25–40 % de tiempo de fotograma; lo que
    más pesa es el suelo grande de la azotea y las torres de cristal). Sin medir en un móvil;
  - Pier 9 añade 4 focos (no en calidad BAJA). Sin medir en un móvil;
  - los efectos de jugada se ven pequeños con la cámara LEJOS;
  - el marcador tapa el rótulo de neón de Pier 9 y el mural de Skyline durante el partido (se ven en el menú).
- **v0.14:**
  - la IA casi no esprinta ni gestiona la energía (energía media 0,98 en partidos de IA);
  - unos 3 de cada 80 triples buenos los coge alguien por debajo del aro sin que hayan tocado el hierro (sin
    explicar todavía);
  - el tiro de dos entra un 65 % entre IA, sobre todo por los mates (unos 4,6 por partido);
  - el PF sale poco como MVP (6 de 60);
  - soltar a tiempo ahora importa (mantener = TARDE): falta ver en un móvil si la franja es justa con el
    retraso táctil real;
  - la vibración no funciona en Safari de iPhone (el navegador no la ofrece).
- **v0.13, economía:**
  - es local: gemas, fichajes y grados se pueden manipular editando el guardado o cambiando la fecha (premio diario);
  - los precios no se han probado con personas;
  - un jugador de grado S (+4 a todo) tiene ventaja contra la IA;
  - una partida nueva empieza solo con KAI; los desafíos de carrera que te prestan otro personaje se pueden jugar
    sin tenerlo fichado.
- Equilibrio: medido solo con simulaciones IA contra IA. Falta
  ajustarlo jugando personas de verdad, sobre todo la potencia de las habilidades (p. ej. «Bloqueo de rebote»
  a nivel 2 quita un 32 % de alcance al rival).
- **Economía local:** monedas, habilidades y niveles se guardan en el dispositivo; se pueden manipular editando
  el guardado (o cambiando la hora, cuando haya premios diarios). No valen para nada competitivo.
- Giro, pantalla, juego de espaldas y gancho tienen animación propia (v0.3), generada por código: revisadas en
  poses clave y en el juego, no en un móvil. El giro sigue rotando el modelo 360° además de la animación del
  cuerpo. La vista previa de habilidades usa las animaciones de cada habilidad (tiro, mate, robo…).
- Iluminación de jugadores corregida (v0.3): doble conversión de color y sombra de los edificios. Revisado en
  capturas con render por software; los colores pueden variar en una pantalla de móvil real.
- El arco de colocación defensiva no existe todavía.
- Pantalla (v0.4): ventaja medida en una jugada preparada (+0,69 m, 0,6 s de menos presión). En partidos IA
  contra IA: 21 puntos y 38 % de acierto (antes de v0.4: 24 y 44 %). Falta ajustarlo jugando personas.
- La IA del pívot juega de espaldas y lanza ganchos (45 y 39 en 12 partidos simulados; 26 ganchos dentro). El
  alero de la IA casi nunca usa el giro (3 en 12 partidos).
- Equilibrio tras v0.4: ~21 puntos por partido y 38 % de acierto en simulaciones IA contra IA (v0.3: ~24 y 44 %):
  la pantalla ya no regala ventaja y los defensores la rodean.
- Sin música (solo efectos y público).

## Vestuario, carrera y entrenamiento (v0.4)
- La ropa alternativa se revisó en 18 poses por personaje con Cycles y en el juego con render por software
  (capturas en `docs/media/v0.4/`). **No se ha visto en un móvil.** La camiseta alternativa es algo
  cuadrada y larga (va holgada por fuera del pantalón para que la cintura no asome).
- Cada prenda es una malla aparte: un jugador pasa de 1 a 5 mallas visibles (cuerpo + 4 prendas). Medido en
  `docs/PERFORMANCE.md`: 87 → 134 llamadas de dibujo, −13 % primitivas, +26 % de coste de los personajes con
  render por software. Sin medir en un móvil.
- La descarga web crece de 12,3 MB a 14,6 MB (`index.data.js`) por las prendas alternativas.
- Los desafíos y ejercicios se probaron con entrada táctil simulada (acierto y fallo de cada uno) y la IA; el
  **equilibrio de dificultad** (p. ej. si 3 recuperaciones en 2 minutos es justo en NORMAL) no se ha probado con
  personas. El desafío 4 se juega siempre con ROCCO.
- En los ejercicios la IA no roba (para no cortar la repetición). En el ejercicio de rebote tu compañero falla
  a propósito.
- El cambio de mano del base cuenta como acierto si avanzas 2 m hacia el aro en 1,6 s tras el regate (o superas
  al defensor); el defensor de la IA es tan rápido como tú, así que «superarlo» de verdad depende de que pierda
  el paso (probabilidad, como en el partido).
- Economía local: monedas, prendas, talentos y recompensas se guardan en el dispositivo y se pueden manipular
  editando el guardado.

## Arco de defensa y alley-oop (v0.7)
- **Sin probar en un móvil ni con personas.** El arco se ve en capturas a 1280×592; su grosor y sus colores
  pueden quedar distintos en una pantalla de teléfono.
- El arco cambia un poco el equilibrio: con 60 partidos IA contra IA salen 26,4 puntos y 41 % de acierto; sin
  arco ni alley-oop (30 partidos), 25,5 y 38 %. Los tiros tras regate entran al 40 % (sin arco, 37 %): tras un
  buen regate el defensor queda fuera del arco. Con más peso en el tiro (k 0,3) subían al 45–48 %.
- La presión del alley-oop es una aproximación: cuenta lo que un defensor puede acercarse durante el vuelo
  (3 m/s tras 0,4 s), no cómo se mueve de verdad.
- Antes de coger el balón, el receptor del alley-oop salta con los brazos arriba. Si el pase se escapa, termina
  el gesto del mate sin balón (no hay animación de fallo propia).
- Solo GHOST, BRICK y ROCCO rematan alley-oops (mate ≥ 60). KAI y NOVA pueden pasarlos, no recibirlos.
- Los compañeros de la IA solo cortan de vez en cuando: en partido, el alley-oop sale algo más de una vez
  por partido (69 en 60 partidos simulados; 44 terminan en mate).
- **Cifras de antes de la v0.7:** el arreglo del generador aleatorio cambia todas las tiradas. Las cifras de
  simulación de las versiones anteriores no se pueden comparar una a una con las nuevas.

## Cuerpos y amago (v0.6)
- El esqueleto tiene 40 huesos; los de apoyo se animan al exportar (`bake_helpers`), no en el juego. Si una
  animación se cambia en el juego sin pasar por Blender, los codos y rodillas se aplastarían como antes.
- El amago de crossover se ha probado con pruebas automáticas, medida del balón, capturas y vídeo. **No** se ha
  hecho con toques en la web ni en un móvil.
- El amago cambia los sectores: el giro ocupa ahora 205°–250° (antes 205°–330°). Quien se hubiera acostumbrado
  al giro hacia el lado del balón sacará el amago.
- En la secuencia de capturas el defensor «muerde» porque la herramienta lo hace correr hacia la mano libre:
  no es una jugada espontánea de la IA.

## Regates (v0.5)
- **Sin probar en un móvil real.** Rueda e indicador revisados en capturas a 1280×592. El tamaño del texto
  bajo REGATE (unos 17 px) puede quedar pequeño en un teléfono.
- **Un caso supera el criterio de velocidad del balón** (1 de 72 en v0.5; 1 de 86 en v0.6): KAI «por detrás →
  giro» encadenado, 0,221 m en un fotograma en v0.5 y 0,218 m en v0.6 (criterio 0,21). Es continuo (sin salto), pero rápido: el cuerpo ya corre a 5 m/s mientras gira.
- La medida del balón es contra el **eje** del tronco, no contra la malla. Las manos y los muslos no se miden
  en el juego (en Blender quedaban solapes de 2-3 cm en «por detrás» y «entre piernas», v0.5).
- **Equilibrio sin ajustar con personas:**
  - Los tiros tras un regate entran al 48 % (27 de 56) frente al 35 % del resto, en 12 partidos IA contra IA.
    Puede ser porque se tira desde más cerca tras penetrar: no se ha medido la distancia.
  - Los umbrales de desequilibrio (2,4 − 0,9 × calidad m/s) y los retrasos de lectura son decisiones propias.
- **Procedencia del control:** no he podido verificar cómo elige regates el juego de referencia (las páginas no
  cargan desde este entorno y las búsquedas no lo aclaran). El esquema de sectores es propio.
- **El catálogo objetivo es de 14 movimientos:** hay 7 completos (el amago desde la v0.6); los otros 7 están pendientes (ver
  `DUNK_NATION_PARITY.md`).
- Las habilidades de la v0.2 que afectaban al crossover («Cambio relámpago») siguen funcionando, solo con el
  crossover.

## Controles (v0.3)
- Verificado de extremo a extremo en **Chromium de escritorio con pantalla táctil emulada** (toques reales por
  CDP con su hora, ~6 FPS por el render por software): pedir→recibir→tirar 6/6, PEDIR mantenido mientras llega
  el balón sin tiros no pedidos, fintas de 60 ms 10/10, finta y tiro moviendo el joystick 2/2; 28 pulsaciones,
  0 perdidas, 0 duplicadas (`tools/web_controls_test.js`). **No probado en Safari de iPhone ni con un dedo real.**
- En la web, la duración de cada toque la mide el navegador (hora del evento táctil). Si en algún navegador el
  identificador del toque no coincide con el de Godot, se empareja por posición; si tampoco, se usa la hora del
  motor (con pocos FPS, una finta podría salir como tiro).
- La situación de una pulsación (con balón, sin balón…) se toma cuando el motor procesa el toque, que con pocos
  FPS puede ser un fotograma después del toque real.
- `Emulation.setCPUThrottlingRate` apenas bajó los FPS (6,6 → 6,1): el render por software no se ralentiza con
  esa opción. La prueba «lenta» no es mucho más lenta que la normal; ambas van ya a ~6 FPS.

## Técnica
- El aviso «Nodes with non-equal opposite anchors…» sale al construir la interfaz por código; no tiene efecto.
- En el contenedor de desarrollo no hay tarjeta de sonido: Godot usa el controlador de audio vacío.
