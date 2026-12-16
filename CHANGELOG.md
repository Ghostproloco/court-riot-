# Cambios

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
