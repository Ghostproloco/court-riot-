# Problemas conocidos

## Bloqueos
- **APK de Android:** el SDK de Android se descarga de `dl.google.com`, que está bloqueado por la red de este
  entorno. Sin el SDK, Godot no puede exportar el APK. Solución: exportar desde un ordenador con Android Studio
  (gratis) o permitir ese dominio.
- **Probado solo en Linux con render por software** (lavapipe). No se ha probado en ningún móvil ni con GPU real.
  No hay datos de FPS.

- **Versión web en el visor de Claude:** no se pudo comprobar que arranque dentro del visor (el navegador de
  comprobación no tiene WebGL). En Chromium normal sí arranca y se juega. Si en el iPhone no carga, el motivo más
  probable es la política de seguridad del visor con WebAssembly o la memoria de Safari (~40 MB de descarga).
- Al cargar la web no hay barra de progreso real mientras baja el motor (solo una barra indeterminada).

## Arte
- Los personajes tienen unos 27 000 triángulos cada uno. Con 6 en pantalla es mucho para un móvil de gama baja;
  hay que reducirlos (Hito 3).
- El borde del pelo parece un gorro en algunas vistas; las sisas de las camisetas tienen picos.
- En `run` algunos ángulos de brazo pueden verse raros.
- En la postura de defensa los brazos quedan muy abiertos.
- Las animaciones están generadas por código, no capturadas: correctas pero rígidas en algunos momentos.

## Juego
- Equilibrio: en simulaciones IA contra IA hay ~60 % de acierto; quizá alto. Falta ajustarlo jugando de verdad.
- Sin música (solo efectos y público).

## Técnica
- El aviso «Nodes with non-equal opposite anchors…» sale al construir la interfaz por código; no tiene efecto.
- En el contenedor de desarrollo no hay tarjeta de sonido: Godot usa el controlador de audio vacío.
