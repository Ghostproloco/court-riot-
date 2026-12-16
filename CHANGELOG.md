# Cambios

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
