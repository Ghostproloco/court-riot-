# Biblia de arte


## Estilo desde la v0.8: anime
- Personajes con cara anime (bases CC0 de VRoid), sombreado de dos tonos con un poco de brillo y borde de luz,
  y contorno negro fino. Ropa y zapatillas en colores planos del equipo.
- Interfaz: paralelogramos con contorno de «tinta» (#15161a), sombra desplazada, degradado, textos con contorno
  grueso, iconos dibujados con formas simples. Naranja, amarillo y cian como colores de acción.

## Idea
Baloncesto de barrio al atardecer: asfalto oscuro, luz naranja baja, ventanas encendidas y grafitis propios.
Estilo estilizado y limpio (colores planos por vértice, sin texturas en los personajes), legible desde la
cámara alta del móvil. Nada copiado de otros juegos: formas, logos, nombres y paleta son propios.

## Paleta
| Nombre | Color | Uso |
|---|---|---|
| ASFALTO | `#1d1f24` | fondos de interfaz, equipación secundaria de RIOT |
| BLANCO CÁLIDO | `#f2ede4` | texto, equipación de BLOCK 7 |
| NARANJA RIOT | `#ff6a1a` | marca, equipo RIOT, botón principal, pintura de la zona |
| CIAN BLOCK | `#16c6d8` | equipo BLOCK 7, círculo central, avisos de defensa |
| Verde «perfecto» | `#4be37a` | solo para el tiro perfecto |
| Rojo aviso | `#ff3b3b` | reloj de posesión ≤ 3 s, tiro tarde |

Equipos: **RIOT** (naranja con asfalto) y **BLOCK 7** (blanco cálido con cian). Los colores de equipo se aplican
en el shader: el canal alfa del color de vértice marca qué es color propio (1), color principal del equipo (0)
o secundario (0,5). Un solo material por personaje.

## Personajes
Proporciones algo heroicas pero humanas (cabeza 1:7,5 aprox.), manos grandes (× 1,06–1,22) para que el balón se
lea bien. Todos tienen cara completa (ojos con iris, cejas, nariz, boca, orejas), pelo propio y ropa con volumen:
camiseta sin mangas con dorsal, pantalón de una pieza con franja lateral, calcetines y zapatillas originales
(suela, rayo lateral, cordones, collar).

| | KAI · Base · #3 | ROCCO · Pívot · #44 | NOVA · Escolta · #11 |
|---|---|---|---|
| Altura | 1,84 m | 2,06 m | 1,80 m |
| Complexión | ágil, hombros medios | ancho, extremidades largas | estilizada |
| Pelo | mechones de punta | rapado con barba | moño alto y cinta |
| Gesto | media sonrisa | serio | sonrisa |
| Zapatillas | bajas, blanco cálido con cian | altas, oscuras con naranja | medias, cian con blanco |
| Detalle | muñequera derecha | rodillera izquierda | cinta y pendientes |

Esqueleto común de 30 huesos (nombres del perfil humanoide: Hips, Spine, Chest… LeftHand, LeftFingers1…).
Las animaciones se generan en `blender/anims.py` y se comparten entre los tres.

## Vestuario (v0.4)
Cada personaje tiene dos conjuntos propios: el **base** (camiseta sin mangas, pantalón corto ancho) y el
**alternativo** de calentamiento: camiseta holgada de manga corta con mangas y bajo del color secundario y
dorsal solo en la espalda; pantalón largo por debajo de la rodilla del color secundario, con panel lateral y bajo
del color principal; zapatillas y accesorios distintos por personaje (cinta, muñequeras, manguitos, rodilleras).

| | Zapatilla alternativa | Accesorios alternativos |
|---|---|---|
| KAI | media, oscura con naranja | cinta y dos muñequeras |
| ROCCO | media, blanca con cian | dos manguitos |
| NOVA | baja, blanca con suela cian | dos muñequeras y rodillera derecha |
| GHOST | alta, blanca con naranja | dos rodilleras y muñequera izquierda |
| BRICK | media, negra con cian | cinta y manguito izquierdo |

Reglas: las prendas se pueden mezclar (base y alternativa por ranura); la camiseta alternativa va siempre por
fuera del pantalón y su bajo se sujeta a la cadera, para que la cintura no asome al levantar los brazos. Los
colores de equipo se aplican en el partido (principal y secundario), así que una misma prenda cambia de color
en el equipo rival. Solo estético: no hay prendas con ventajas.

## Cancha Block 7
Media pista con medidas reales de 3x3: aro a 3,05 m, arco de 6,75 m, zona pintada en naranja, círculo central
cian con «COURT RIOT». Alrededor: valla metálica, muro de ladrillo con grafiti «RIOT», edificios con ventanas,
depósito de agua, focos, bancos, papeleras, gradas con público (una sola malla que se balancea en el shader) y
carteles inventados («FIZZ BOMB», «BLOCK 7 liga de verano»).

## Luz
Sol bajo y cálido (`#ffb880` aprox.) con sombras, relleno frío desde el lado contrario, cielo procedural de azul
a naranja. En calidad media/alta, resplandor suave; en alta, niebla ligera.

## Interfaz
Fuentes Anton (títulos, números) y Barlow Condensed (texto). Botones con un ligero sesgo, esquinas de 6 px,
fondos de asfalto semitransparentes. En partido el marcador va arriba al centro; los controles respetan el área
segura del móvil.

## Presupuestos (objetivo para móvil)
- Personaje: ≤ 12 000 triángulos (ahora ~27 000: pendiente reducir).
- Cancha: ≤ 15 000 triángulos (ahora 11 290).
- Texturas: ≤ 1024 px, compresión ETC2/ASTC.
