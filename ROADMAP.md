# Hoja de ruta

Leyenda: ✅ hecho y probado · 🟡 hecho sin probar del todo · ⬜ pendiente · ⛔ bloqueado

## Hito 1 · Base jugable
- ✅ Proyecto de Godot 4.8 (renderizador Compatibility, horizontal, 1280×720 adaptable)
- ✅ Cancha Block 7 generada en Blender, con colisiones separadas (`data/court.json`)
- ✅ KAI, ROCCO y NOVA con esqueleto compartido de 30 huesos y 20 animaciones
- ✅ Balón con estados y física (aro, tablero, red, suelo); canasta contada una sola vez
- ✅ Moverse, botar, tirar (mantener y soltar), pasar, bandeja, mate, cambio de mano
- 🟡 Controles táctiles (dibujados y conectados; **sin probar en un móvil real**)
- 🟡 Teclado y mando (mapa hecho; sin probar a mano)

## Hito 2 · Partido completo
- ✅ Reglas: 2 y 3 puntos, a 21, tiempo, prórroga, posesión de 12 s, sacar el balón
- ✅ IA 3x3 (marcas, ayudas, cortes, rebote; tres dificultades)
- ✅ Robo, tapón e intercepción con ventanas de tiempo
- ✅ HUD, pausa, resultados con estadísticas y XP
- ✅ Menú: Jugar, Entrenamiento, Personajes, Perfil, Ajustes (Personalización marcada como pendiente)
- ✅ Guardado local con versión de esquema
- ✅ Pruebas automáticas (reglas, guardado, física, partidos simulados, determinismo)
- 🟡 Exportación web (funciona en Chromium; sin probar en Safari de iPhone)
- ⛔ APK de Android: falta el SDK de Android (descarga bloqueada en este entorno)

## Hito 3 · Pulido
- 🟡 Geometría de personajes: se usa el detalle por distancia del importador (umbral 2 px; ~11 000 triángulos por
  jugador a la distancia del partido). Falta medirlo en un móvil antes de recortar los modelos base.
- ⬜ Medir FPS en un móvil real (no se afirma ningún dato de rendimiento hasta medirlo)
- ⬜ Repetición del mate tras una interrupción (que se pueda saltar)
- ⬜ Mejor transición entre animaciones; recepción y pase en movimiento
- ⬜ Pelo y sisas de las camisetas (ver `KNOWN_ISSUES.md`)
- ✅ Ejercicios guiados en Entrenamiento (v0.4)
- ⬜ Música propia

## v0.2 · Cambio de dirección (prioridades del encargo)
- ✅ P1 Auditoría (`DUNK_NATION_PARITY.md`)
- ✅ P2 Control de un personaje, juego sin balón (pedir, pantalla, corte), controles contextuales, finta
- ✅ P3 Cinco posiciones (GHOST y BRICK nuevos) con 2+ habilidades por posición y página de habilidades
- ✅ P6 1v1 y 2v2 contra la IA
- ✅ P4 (v0.3) Controles verificados de extremo a extremo en Chromium (pedir→recibir→tirar, PEDIR mantenido, fintas
  a ~6 FPS, moverse mientras se pulsa); animaciones propias de giro, pantalla, espaldas y gancho; cámara con
  encuadre de mi personaje + balón + aro; iluminación corregida; −56 % llamadas de dibujo y −40 % primitivas.
  🟡 Sin probar en un móvil real. ⬜ Arco defensivo.
- ✅ P5 (v0.4) Pantalla revisada (posición y contacto, IA que rodea y usa pantallas) · cámara en el saque ·
  vestuario modular con conjunto alternativo para los 5 · carrera capítulo 1 (5 desafíos) · entrenamiento
  guiado (6 ejercicios con detección y explicación del fallo) · progresión de cuenta, personaje (talentos) y
  habilidad · recompensas y compras sin duplicados. 🟡 Sin probar en un móvil real.
- ⬜ Siguiente: capítulo 2 de la carrera, más prendas (otras ranuras y celebraciones), arco defensivo.
- ⬜ P7 Online y social (servidor autoritativo; antes se explicarán costes)
- ✅ Encargo «streetball completo» · Entrega 1 (v0.5): seis regates completos (animación L/R, balón, salida,
  coste, enlaces, defensa sin azar, IA, ejercicios REGATES y ENLACES, rueda e indicador). 🟡 Sin probar en un
  móvil real.
- 🟡 Entrega 2 (v0.6, primera parte): cuerpos anatómicos con codos, rodillas, manos de tres falanges y
  trapecio; esqueleto de 40 huesos con huesos de apoyo; camisetas con sisas recortadas; postura de bote nueva;
  regate 10 (amago de crossover) completo. Aplicado a los 5. Falta: cara y pelo de más calidad, perfiles de
  movimiento por posición en las animaciones, animaciones de paso atrás y frenada. 🟡 Sin probar en un móvil.
- ✅ v0.7: arco de defensa y alley-oop.
- ✅ v0.8: personajes anime (bases CC0 de VRoid, adaptadas con `blender/build_vroid.py`; resuelve «cara y pelo de
  más calidad» de la Entrega 2) y portada con la organización de la captura de la persona. 🟡 Sin probar en un móvil.
- ✅ Entrega 3 (v0.9 + v0.10): v0.10 añadió alley-oop por tipo (una mano, molino, hachazo), pase por la espalda,
  gancho en carrera, ejercicio MOVIMIENTOS y sonidos propios. Pendiente menor: tiro a una pierna. 🟡 Sin probar en un móvil.
- (v0.9, primera parte): mates a una mano / hachazo / molino, paso europeo, bombita, fade, pase picado
  y sin mirar (animación + lógica + IA + pruebas); 31 habilidades en 4 tipos con 3 ranuras y botón de habilidad
  activa. Falta: más tiros (gancho en carrera, tiro a una pierna), mates en el alley-oop por tipo, pase por
  detrás de la espalda, ejercicios de entrenamiento para cada movimiento nuevo y sonidos propios. 🟡 Sin probar en un móvil.
- 🟡 Entrega 4 (v0.11): ✅ misiones del día (3 de 15), ✅ 15 logros de 3 niveles, ✅ capítulo 2 de la carrera (5 desafíos
  con alley-oop, habilidades prestadas, robos, activa y final en difícil). ⬜ Vestuario con más ranuras. Talentos ya
  existían (v0.4). 🟡 Sin probar en un móvil.
- ⬜ Entrega 5: diez personajes, desafíos y canchas (azotea, pabellón).
- ⬜ Entrega 6: multijugador local (servidor local, varios clientes, validación en servidor).
- ✅ v0.7: arco de defensa (sistema confirmado en la referencia) y alley-oop, con ejercicios. 🟡 Sin probar
  en un móvil.
- ⬜ Regates 7-9 y 11-14 del catálogo (el 10, amago de crossover, hecho en v0.6).

## Hito 4 · Contenido
- ✅ BRICK y GHOST · ⬜ VEX
- 🟡 Personalización: conjunto alternativo por personaje (v0.4). ⬜ Celebraciones y más prendas (solo cosméticos, sin pagos)
- ⬜ Más canchas

## v0.12 · Realismo y errores (petición de la persona)
- ✅ Bote de verdad (palma abajo, empuje, bote, vuelta a la palma) y regates que botan pegados al cuerpo
- ✅ Enfriamiento por regate visible en el botón REGATE (y la IA lo respeta)
- ✅ Cinco dedos por mano (62 huesos), cuerpos más atléticos, camiseta metida
- ✅ Caza de errores con partidos simulados (`tools/soak.tscn`): 2 errores de juego arreglados
- ⬜ Revisar de cerca tiro, mates y celebraciones con los dedos · ⬜ regenerar los retratos de la portada
- ⬜ Ajustar los enfriamientos jugando con las manos (en un móvil)

## v0.13 · Economía y personajes más anime (petición de la persona)
- ✅ FICHAR por posición con monedas o gemas (se empieza con KAI), gemas solo jugando, TIENDA, premio diario
- ✅ Grado C→B→A→S con balones de entrenamiento; bebidas de XP; nivel de personaje limitado por el de cuenta
- ✅ ROCCO con pelo propio, GHOST con ojos visibles, ojos con contorno oscuro, piel sin quemar
- ⬜ Más personajes para fichar · ⬜ ajustar precios jugando · ⬜ probar en un móvil

## v0.14 · Fase 1 del encargo integral (gameplay)
- ✅ Herramienta de equilibrio IA contra IA · ✅ tapón con una tirada por salto · ✅ soltar a tiempo importa
- ✅ tiros buenos que entran e interferencia · ✅ bloqueo de rebote · ✅ estadísticas, valoración y MVP
- ✅ veredicto del tiro y barra de presión · ✅ zurdo, sensibilidad, vibración y restaurar controles
- ⬜ IA que gestione la energía · ⬜ órdenes a compañeros · ⬜ más regates (7 → 24) · ⬜ partir `match.gd`
- Fases siguientes (ver `DESARROLLO.md`): v0.15 visual · v0.16 fichajes y progresión · v0.17 modos · v0.18 extras · v0.20 beta móvil

## v0.15 · Fase 2 del encargo integral (visual)
- ✅ Canchas reutilizables (medidas comunes, decorado y luz por cancha) · ✅ PIER 9 (noche) · ✅ SKYLINE (azotea)
- ✅ Efectos de jugada con intensidad · ✅ cámara CERCA/NORMAL/LEJOS · ✅ selector de cancha en PARTIDO
- 🟡 Rendimiento de las canchas nuevas: medido solo con render por software
- ⬜ Caras, pelo y materiales de los 5 personajes · ⬜ animaciones · ⬜ más canchas (el encargo habla de 6)

## v0.16 · Ritmo, rebote y bloqueo (petición de la persona)
- ✅ Aviso de canasta por equipo · ✅ bloqueo de rebote (humano e IA, empujón por fuerza, estadística) · ✅ ritmo
  más pausado con frenada rápida · ✅ ejercicio REBOTE con bloqueo
- 🟡 El tacto del ritmo y del bloqueo: probado con toques emulados, no en un móvil
- ⬜ Fase 3 del encargo (fichajes con modelo 3D, inventario, probador) pasa a la v0.17

## Hito 5 · Multijugador
- ⬜ Servidor autoritativo (la lógica ya está separada del dibujo y es determinista por semilla)
- ⬜ Antes de usar cualquier servicio externo se explicarán los requisitos de alojamiento y su coste

## v0.21 · STORY MODE
- ✅ 8 capítulos × 5 desafíos de tipos distintos, con reglas propias y finales con premio
- ⬜ Jugar la historia a mano para ajustar metas y niveles de la IA

## v0.20 · Fase 4 (3): STREET LAB, CUSTOM MATCH y misiones de modos
- ✅ STREET LAB: cualquier personaje y habilidad a nivel 1-3, defensor, situación, energía, panel con números
- ✅ CUSTOM MATCH: valor de canastas y mate, objetivo, tiempo, posesión, IA, estilo, habilidades, talentos, energía
- ✅ 5 misiones diarias y 5 logros de los modos
- ⬜ STORY MODE (8 × 5 desafíos) → v0.21
- ⬜ Probar en un iPhone real

## v0.19 · Fase 4 (2): concursos, supervivencia y draft
- ✅ TRIPLE CONTEST: 5 posiciones, balones RIOT y ESTRELLA, fuego, tiempo, récord y 3 dificultades
- ✅ DUNK BATTLE: elegir mate y alley-oop, 5 jueces, sin repetir sin fin el mismo mate, clasificación y final
- ✅ SURVIVAL COURT: cansancio arrastrado sin energía de pago, hitos
- ✅ DRAFT CHALLENGE: cartas al azar con personajes prestados, 3 partidos
- ⬜ STREET LAB, CUSTOM MATCH ampliado, STORY MODE (8 × 5 desafíos), misiones y logros de los modos
- ⬜ Jugar los concursos a mano para ajustar tiempos y notas; probar en un iPhone real

## v0.18 · Fase 4: modos offline
- ✅ MODOS en la portada; IA de nivel continuo y 7 estilos de equipo
- ✅ STREET LEAGUE (13 divisiones), RIOT CUP (8 equipos), KING OF THE COURT, LAST SHOT (20), RIVAL NIGHT
- ✅ Eventos semanales con tema y modificadores de reglas; canasta sobre la bocina
- ⬜ TRIPLE CONTEST, DUNK BATTLE, SURVIVAL COURT, DRAFT CHALLENGE, STREET LAB, CUSTOM MATCH ampliado, STORY MODE (8 capítulos)
- ⬜ Misiones y logros de los modos
- ⬜ Jugar LAST SHOT y los eventos a mano para ajustar la dificultad; probar en un iPhone real

## v0.17 · Fase 3: STREET RECRUITMENT, estrellas, inventario y probador
- ✅ VEX y MIRA (ELITE) con habilidades exclusivas
- ✅ STREET RECRUITMENT con modelo 3D, ficha completa, prueba gratis, presentación y fichaje sorpresa
- ✅ Estrellas 1-5 con límite de progresión del 12 %
- ✅ Inventario (bebidas, balones, manuales) y probador en el vestuario
- ✅ Premios por partido según formato y primera victoria del día
- ✅ Personajes ICON y SECRET (y los desafíos que desbloquean SECRET) (v0.24)
- ⬜ Probar en un iPhone real

## v0.24 · Contenido
- ✅ ZURI (ICON) y OMEN (SECRET, con 4 retos) con habilidades exclusivas
- ✅ 3 canchas nuevas: UNDERPASS, PARK y SUNSET BEACH (6 en total)
- ✅ 3 regates variantes y 3 habilidades pasivas que los desbloquean
- ✅ 16 prendas nuevas (72 en total) y retratos
- ✅ `menu.gd` partido en tres archivos
- 🟡 Barra de carga web real (probada en Chromium de escritorio, no en Safari)
- ⬜ Online: solo documentado (`docs/ONLINE.md`), necesita servidor
- ⬜ Partir `match.gd` y `player.gd`
- ⬜ Probar todo en un iPhone real

## v0.23 · IA y juego
- ✅ ÓRDENES a los compañeros (pantalla, corte, abrir)
- ✅ Bloqueo y continuación de la IA
- ✅ Energía de la IA (reserva y final de partido)
- ✅ Con balón dentro de la pista; fueras al coger o recibir pisando fuera
- ✅ Mates que se salen; desequilibrio por grados
- 🟡 Energía que se note en IA contra IA; PF como MVP
- ⬜ Probar las órdenes con el dedo en un móvil real

## v0.22 · Repeticiones, celebraciones, música, RIOT PASS gratis y perfil
- ✅ Repetición a cámara lenta de los mates (se salta tocando; se apaga en AJUSTES)
- ✅ 3 celebraciones nuevas en los 7 personajes
- ✅ Música propia para menú y partido, con volumen
- ✅ RIOT PASS gratuito de 30 niveles (sin pase de pago)
- ✅ PERFIL con récords e historial de 30 partidos
- ⬜ Escuchar la música y ver la repetición en un iPhone real

