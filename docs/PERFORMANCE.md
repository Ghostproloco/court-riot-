# Rendimiento: dónde está el coste y qué se cambió (v0.3)

## Cómo se mide

`game/tools/bench.gd` (escena `res://tools/bench.tscn`):

```
xvfb-run -a -s "-screen 0 1280x592x24" godot --path game --resolution 1280x592 res://tools/bench.tscn -- --out=bench.json --tag=x
```

Siempre la misma escena: partido 3 contra 3 con semilla 11, los cinco personajes, cámara del partido y HUD.

- **Lógica:** 600 pasos de simulación (10 s de juego) cronometrados uno a uno.
- **Dibujo de los jugadores:** coste de `PlayerVisual.update` (animación y balón en la mano).
- **Dibujo:** jugada congelada (mismas posiciones) medida 90 fotogramas con partes apagadas para repartir el coste:
  sombras, personajes, animaciones, público, cancha, efectos, HUD y detalle de malla.

**Entorno de las cifras de abajo:** contenedor Linux sin GPU, Godot 4.8 Compatibility (OpenGL 4.5) sobre
**llvmpipe** (render por software de Mesa), 1556×720 (relación 2,16, como un iPhone en horizontal), calidad
media. El render por software es lento y el coste de píxel pesa mucho más que en una GPU. **Estas cifras sirven
para comparar configuraciones entre sí, no para predecir los FPS en un móvil.** No se ha medido en ningún
iPhone ni Android. Repetir la misma medición varía ±5 %.

## Antes (v0.2)

| Parte | Coste medido | Cómo |
|---|---|---|
| Fotograma completo | 177 ms · 199 llamadas de dibujo · 147 340 primitivas | caso «completo» |
| Personajes (6) | ~60 ms (34 %) · 135 000 primitivas (90 %; la mitad en el mapa de sombras) | completo − sin personajes |
| Cancha y decorado | ~70 ms (40 %) · **150 de las 199 llamadas** (132 piezas sueltas) | completo − sin cancha |
| Sombras | ~21 ms (12 %) · 80 llamadas · 69 000 primitivas | completo − sin sombras |
| Animaciones (esqueleto) | ~6 ms (dentro del ruido) | completo − sin animaciones |
| Público | ~6 ms | completo − sin público |
| Efectos (brillo, niebla) | ~4 ms | completo − sin efectos |
| Lógica del partido | **0,11 ms por paso** (p95 0,16 ms) | cronometrado |
| Animación + balón en la mano (6 jugadores) | 0,12 ms por fotograma | cronometrado |

Conclusiones: la lógica no es el problema. El coste está en la geometría de los personajes (dibujada dos
veces por las sombras), en el número de piezas de la cancha (llamadas de dibujo, lo que más penaliza en
móviles con OpenGL ES) y en las sombras.

## Cambios (según esas mediciones)

1. **Cancha unida por material** (`blender/build_court.py`, `merge_static`): 132 piezas → 26. Mismos triángulos,
   mismo `court.json` de colisiones. El decorado lejano (edificios, depósito, carteles, focos) va en piezas
   `deco_*` que no proyectan sombra.
2. **Sombras:** los edificios dejan de proyectar sombra (además oscurecían toda la cancha, ver «Iluminación») y la
   distancia de sombra baja de 40 a 26 m (la cancha cabe entera; más resolución por metro).
3. **Detalle de malla por distancia:** los modelos ya traían LOD generado al importar; ahora el umbral de error es
   de 2 px en calidad media (3 px en baja, 1 px en alta). A la distancia del partido no hay diferencia visible
   (capturas comparadas con 1, 2 y 3 px); en primer plano, con 3 px se degrada un poco la cara de KAI, con 2 px
   no. Las siluetas, las caras y la deformación de los huesos se conservan: es la misma malla simplificada por
   el importador, no un modelo nuevo.

## Después (v0.3), misma escena y mismo entorno

| Caso | ms/fotograma antes | después | llamadas antes | después | primitivas antes | después |
|---|---|---|---|---|---|---|
| completo | 177 | **156** | 199 | **87** | 147 340 | **88 436** |
| sin sombras | 157 | 139 | 119 | 60 | 77 902 | 48 482 |
| sin personajes | 117 | 120 | 183 | 71 | 12 728 | 13 768 |
| sin cancha | 107 | 91 | 49 | 49 | 143 266 | 83 322 |
| sin público | 172 | 164 | 198 | 86 | 140 388 | 81 484 |
| sin efectos | 173 | 152 | 199 | 87 | 147 340 | 88 436 |
| detalle de malla 4 px | — | 154 | — | 87 | — | 51 474 |
| mapa de sombras 1024 | — | 164 | — | 87 | — | 88 436 |

- **Llamadas de dibujo −56 %** (199 → 87) y **primitivas −40 %** (147 340 → 88 436).
- Tiempo de fotograma −12 % en render por software. «Después» incluye una luz más para los jugadores y la
  corrección de color en su sombreador, que cuestan algo.
- Lógica: 0,13 ms por paso (sin cambio apreciable).
- Mapa de sombras de 1024: no mejora aquí (en software no pesa); queda como opción si una GPU móvil lo necesita.

Los JSON completos están en `docs/media/bench_antes.json` y `docs/media/bench_despues.json`.

## Qué falta

- **Medir en móviles reales** (iPhone y Android de gama media) con el monitor de Godot: FPS, tiempo de GPU y
  temperatura tras 5 minutos. Sin eso no se puede prometer nada.
- Si una GPU móvil va justa: bajar a 4 px de detalle de malla en calidad baja (−42 % de primitivas), quitar las
  sombras de los personajes en calidad baja o reducir la resolución de render (`scaling_3d_scale`).

## v0.4 · coste del vestuario modular

Cada prenda es ahora una malla aparte (cuerpo + camiseta + pantalón + zapatillas + accesorios), para poder
combinar base y alternativa. Misma escena, mismo entorno (`docs/media/bench_v04.json`):

| Caso | v0.3 | v0.4 |
|---|---|---|
| Llamadas de dibujo, completo | 87 | **134** (+47: 6 jugadores × 4 piezas más, × 2 por las sombras) |
| Primitivas, completo | 88 436 | **76 722** (−13 %: el detalle por distancia simplifica mejor las piezas sueltas) |
| Llamadas sin sombras | 60 | 83 |
| Coste de los 6 personajes (completo − sin personajes) | 35,8 ms | 45,3 ms (+26 %) |

Los milisegundos totales **no se pueden comparar entre sesiones**: el caso «sin personajes» (mismas llamadas y
primitivas en las dos versiones) pasó de 120 a 165 ms, así que la máquina iba más lenta en esta medición. Lo
comparable dentro de la misma sesión es el coste de los personajes (+26 %) y las cifras deterministas (llamadas
y primitivas).

Qué falta: en GPU de móvil 134 llamadas no deberían ser un problema, pero **no está medido en un iPhone**. Si lo
fuera, el siguiente paso es unir en una sola malla las piezas visibles de cada jugador al equiparlas (mismo
esqueleto y mismo material), conservando el detalle por distancia.


## v0.15 · coste de las canchas nuevas

Misma jugada (semilla 11, 3 contra 3, `tools/bench.tscn -- --court=<id>`), render por software, 1280×592, calidad
media. Datos en `docs/perf/v0.15_bench_*.json`.

| Cancha | Triángulos del decorado | Llamadas de dibujo | Primitivas | ms/fotograma (software) | completo ÷ sin cancha |
|---|---|---|---|---|---|
| Block 7 | 4 338 | 194 | 181 611 | 207,5 | 1,58 |
| Pier 9 | 8 294 | 218 | 189 361 | 227,3 | 1,48 |
| Skyline | 5 874 | 208 | 184 106 | 290,8 (258,1 en otra pasada) | 1,98 |

- Las llamadas y las primitivas son deterministas: Pier 9 añade 24 llamadas y Skyline 14.
- Los milisegundos dependen de lo cargada que esté la máquina: hay que compararlos dentro de la misma pasada.
- Skyline cuesta más de rellenar. `tools/court_cost.tscn` esconde cada pieza por turno: lo que más pesa es el
  suelo de la azotea (~18 ms de 213) y, entre todas, las torres de cristal (~15 ms).
- Las fachadas pasaron a dibujar solo la cara de fuera (antes, las dos). La mejora quedó dentro del ruido de la
  medición.
- **No es una predicción para el iPhone.** Si en un móvil Skyline va peor que las otras, el siguiente paso es
  recortar las torres lejanas (menos altura bajo la azotea, una sola cara visible) y bajar el tamaño de la
  textura del suelo.
