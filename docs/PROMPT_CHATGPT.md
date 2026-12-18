Eres diseñador/a de videojuegos para móvil y programador/a con experiencia en juegos de baloncesto callejero 3x3. Te paso el estado REAL de mi juego (versión v0.24) para que lo revises y me ayudes a decidir los siguientes pasos. No des por hecho nada que no esté aquí; si algo no lo sabes, pregúntamelo.

## El proyecto: COURT RIOT
- Baloncesto callejero 3x3 en 3D para móvil (horizontal). Motor **Godot 4.8** (renderizador Compatibility, GDScript, unas 16 400 líneas de script). Modelos, animaciones y canchas generados con **Blender + Python** por script.
- Identidad propia: personajes, nombres, interfaz, música y sonidos originales. Inspirado en juegos 3x3 de móvil comerciales, pero sin copiar modelos, logos, interfaces ni animaciones. Sin jugadores reales ni marcas.
- Lo hace una sola persona con ayuda de una IA que programa. La persona prueba casi todo desde el iPhone.
- Código: repositorio público `Ghostproloco/court-riot-` en GitHub, rama `claude/court-riot-v0-1`. Documentos clave: `README.md`, `DESARROLLO.md` (estado por versión), `KNOWN_ISSUES.md`, `ROADMAP.md`, `docs/GAMEPLAY.md`, `docs/MODES.md`, `docs/ECONOMY.md`, `docs/DRIBBLES.md`, `docs/ONLINE.md`. La versión web está en la rama `claude/web`.
- **Economía completamente gratuita**: no hay pagos con dinero real, ni pase de pago, ni anuncios.
- **Sin online**: todo es contra la IA y se guarda en el dispositivo. No hay usuarios, rankings, clubes ni emparejamiento falsos.

## Lo que ya hay
**Partido**
- 1v1, 2v2 y 3v3 contra la IA, tres dificultades. Controlas a TU personaje (o al equipo); los compañeros son IA y aceptan ÓRDENES (pantalla, corte, abrir).
- Reglas de la casa configurables: canastas de 2 y 3 puntos (el valor de la de dentro se puede cambiar en CUSTOM MATCH), a 11/15/21, tiempo, posesión de 12 s, prórroga, sacar fuera del arco tras cambio de posesión, fueras al pisar la línea.
- Controles táctiles contextuales: joystick, TIRAR (mantener y soltar a tiempo; toque corto = finta), PASAR, REGATE, SPRINT, PEDIR, PANTALLA, CORTE, ROBAR, TAPÓN, BLOQUEO DE REBOTE. También teclado y mando.
- Modelo de tiro con probabilidad explicada (distancia, presión del defensor, momento de soltar, energía, habilidades). Arco de defensa visible.
- 10 regates con bote real y recarga propia: crossover, entre las piernas, por la espalda, hesitación, giro, retroceso, amago y 3 variantes que se desbloquean con habilidades (doble cruce, amago y cruce, tijera). La defensa los lee; desequilibrio en 3 grados hasta «tobillos rotos».
- Mates (varios tipos, se pueden salir del aro), bandejas, paso europeo, bombita, fade, gancho, juego de espaldas, alley-oop con 4 mates, pase picado, sin mirar y por la espalda.
- IA: marcas, ayudas, bloqueo y continuación (rueda / se abre), cortes, rebote con bloqueo, gestión de energía y final de partido.
- Estadísticas completas, valoración y MVP. Repetición a cámara lenta de los mates, 3 celebraciones, música propia.

**Personajes (9, estilo anime, bases CC0 de VRoid retocadas en Blender)**
- STREET: KAI (base), NOVA (escolta). PRO: GHOST (alero), BRICK (ala-pívot), ROCCO (pívot). ELITE: VEX (base), MIRA (alera). ICON: ZURI (alera, 750 gemas, exclusiva «Sangre fría»). SECRET: OMEN (escolta, no se compra: 4 retos; exclusiva «Manos de sombra»).
- 43 habilidades (activas, contextuales, pasivas, estéticas y exclusivas) con 3 ranuras y niveles. Talentos por posición. Estrellas 1-5.
- 72 prendas en el VESTUARIO con probador.

**Modos (todos offline)**
- PARTIDO RÁPIDO y CUSTOM MATCH (reglas a medida). 6 canchas: BLOCK 7, PIER 9, SKYLINE, UNDERPASS, GREEN PARK, SUNSET BEACH.
- STORY MODE: 8 capítulos × 5 desafíos (40) con tipos distintos (partidos con reglas, concursos, finales ajustados).
- KING OF THE COURT, RIOT CUP (torneo), STREET LEAGUE (liga), LAST SHOT (20 escenarios de final), eventos semanales, TRIPLE CONTEST, DUNK BATTLE, SURVIVAL COURT, DRAFT CHALLENGE, STREET LAB (laboratorio para probar habilidades).
- ENTRENAMIENTO con 11 ejercicios guiados que explican por qué fallaste.
- 20 misiones diarias posibles (3 al día), 20 logros de 3 niveles, premio diario de 7 días, RIOT PASS gratuito de 30 niveles, PERFIL con récords e historial.

**Economía (local)**
- Monedas y gemas ganadas solo jugando. STREET RECRUITMENT: fichaje directo con precio por categoría (150 / 300 / 500 / 750 gemas; STREET y PRO también con monedas), «probar gratis», fichaje sorpresa opcional (100 gemas, probabilidades a la vista, nunca repite). Objetos: bebidas de XP y balones de entrenamiento.

**Calidad y pruebas**
- 1381 pruebas automáticas (0 fallos), partidos de IA contra IA sin errores (soak), «mono» que pulsa al azar sin errores, herramienta de equilibrio: 28,8 puntos por partido, tiro en suspensión 36 %, gancho 59 %, bandeja 53 %.
- Versión web probada en Chromium de escritorio con toques emulados (pantalla de 844×390). Barra de carga con porcentaje. Descarga de 73,6 MB.

## Lo que NO está hecho o NO se ha probado (honesto)
- **Nunca se ha probado en un iPhone ni en un Android real**: no sé el rendimiento, si carga en Safari, ni cómo responden los controles con el dedo.
- No hay APK: el entorno donde se programa no puede descargar el SDK de Android.
- No hay online. `docs/ONLINE.md` explica lo que haría falta (servidor Godot sin pantalla, WebSocket, cuentas, base de datos) y costes orientativos; no se ha contratado nada.
- Las animaciones salen de código: a veces quedan rígidas. Los regates nuevos no se han revisado en movimiento.
- El equilibrio solo se ha medido con IA contra IA, nunca con personas. Los retos y metas están puestos a ojo.
- La música no la ha escuchado nadie (se comprobó por números).
- `match.gd` (~1900 líneas) y `player.gd` (~1340) son demasiado grandes.
- La descarga web (73,6 MB) es pesada para datos móviles.

## Lo que te pido
1. **Revisión crítica**: según lo que hay, ¿qué 10 cosas impiden más que se sienta como un juego 3x3 de móvil comercial? Ordénalas por impacto y di el coste (bajo / medio / alto) de cada una.
2. **Plan para probarlo en el iPhone**: una lista corta de comprobaciones que pueda hacer yo con el móvil (rendimiento, controles, carga en Safari, memoria), qué anotar y qué datos devolver a quien programa.
3. **Online sin arruinarme**: ¿merece la pena ya? Si sí, la opción más barata y segura para empezar (1v1 o 3v3 asíncrono, ranking, amigos), con costes mensuales aproximados y qué hay que comprobar antes de pagar. Si no, qué hacer antes.
4. **Contenido siguiente**: ideas para 4 personajes ORIGINALES nuevos (nombre, posición, categoría, aspecto, estilo de juego, habilidad exclusiva) que no se parezcan a personajes de otros juegos ni a jugadores reales, y 3 canchas nuevas con identidad propia.
5. **Economía**: revisa si es justa sin dinero real (ritmo de monedas y gemas, precios, retos SECRET) y propón ajustes con números.
6. **Qué evitar**: cosas típicas de estos juegos que una persona sola no debería intentar todavía.

Responde en español, con listas claras, sin relleno, y separa lo que sabes de lo que supones.
