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
- ⬜ Bajar los personajes de ~27 000 a ≤ 12 000 triángulos (y un nivel de detalle lejano)
- ⬜ Medir FPS en un móvil real (no se afirma ningún dato de rendimiento hasta medirlo)
- ⬜ Repetición del mate tras una interrupción (que se pueda saltar)
- ⬜ Mejor transición entre animaciones; recepción y pase en movimiento
- ⬜ Pelo y sisas de las camisetas (ver `KNOWN_ISSUES.md`)
- ⬜ Tutorial corto en Entrenamiento
- ⬜ Música propia

## Hito 4 · Contenido
- ⬜ BRICK, GHOST y VEX
- ⬜ Personalización: equipaciones, zapatillas y celebraciones desbloqueables (solo cosméticos, sin pagos)
- ⬜ Más canchas

## Hito 5 · Multijugador
- ⬜ Servidor autoritativo (la lógica ya está separada del dibujo y es determinista por semilla)
- ⬜ Antes de usar cualquier servicio externo se explicarán los requisitos de alojamiento y su coste
