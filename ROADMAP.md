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
- ⬜ Tutorial corto en Entrenamiento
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
- ⬜ Siguiente fase (tras P4): vestuario, carrera y entrenamiento.
- ⬜ P5 Vestuario modular, talentos, capítulo 1 de carrera, entrenamiento con ejercicios
- ⬜ P7 Online y social (servidor autoritativo; antes se explicarán costes)

## Hito 4 · Contenido
- ✅ BRICK y GHOST · ⬜ VEX
- ⬜ Personalización: equipaciones, zapatillas y celebraciones desbloqueables (solo cosméticos, sin pagos)
- ⬜ Más canchas

## Hito 5 · Multijugador
- ⬜ Servidor autoritativo (la lógica ya está separada del dibujo y es determinista por semilla)
- ⬜ Antes de usar cualquier servicio externo se explicarán los requisitos de alojamiento y su coste
