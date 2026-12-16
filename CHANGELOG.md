# Cambios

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
