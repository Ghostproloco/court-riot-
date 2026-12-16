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
- Al cargar la web no hay barra de progreso real mientras baja el motor (solo una barra indeterminada).

## Arte
- Los modelos base tienen unos 26 000–27 000 triángulos cada uno. En el partido se dibuja el detalle reducido del
  importador (umbral de 2 px: ~88 000 primitivas en total con sombras, antes 147 000). Sin medir en un móvil real
  (`docs/PERFORMANCE.md`).
- El borde del pelo parece un gorro en algunas vistas; las sisas de las camisetas tienen picos.
- En `run` algunos ángulos de brazo pueden verse raros.
- En la postura de defensa los brazos quedan muy abiertos.
- Las animaciones están generadas por código, no capturadas: correctas pero rígidas en algunos momentos.

## Juego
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
- La IA del pívot juega de espaldas y lanza ganchos (45 y 39 en 12 partidos simulados; 26 ganchos dentro). El
  alero de la IA casi nunca usa el giro (3 en 12 partidos).
- Equilibrio tras v0.3: ~24 puntos por partido y 44 % de acierto en simulaciones IA contra IA (antes ~27 y 49 %);
  el pívot juega más de espaldas y menos bandejas.
- Sin música (solo efectos y público).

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
