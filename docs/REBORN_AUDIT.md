# PROJECT REBORN · Fases A y B: auditoría visual y técnica, y nuevo estándar de personajes

Fecha: 2026-12-18. Afecta a los 9 personajes (KAI, NOVA, GHOST, BRICK, ROCCO, VEX, MIRA, ZURI y OMEN).

## 1. Herramienta: laboratorio de personajes (`game/tools/char_lab.tscn`)

No forma parte del juego. Usa la misma luz que los partidos (`CourtWorld`), el mismo material
(`PlayerVisual.make_material`) y la misma regla para llevar el balón en la palma.

- **Interactivo**: teclas ←/→ para cambiar de personaje y ↑/↓ para cambiar de animación.
  - ESPACIO pausa; `,` y `.` avanzan fotograma a fotograma; `[` y `]` cambian la velocidad.
  - Arrastrar gira la cámara y la rueda acerca. Las teclas 1-6 cambian de vista.
  - K muestra el esqueleto. C muestra los contactos (palmas y pies; en verde si tocan el suelo).
  - E muestra los eventos, O cambia la ropa, L cambia de cancha y P guarda una captura.
- **Auditoría**: `--audit --out=DIR [--cids=a,b] [--tag=antes]`.
  - Hace 12 vistas por personaje: frente, 3/4, perfil, espalda, cara, manos con balón, esqueleto,
    defensa, tiro, carrera, regate y salto.
  - Guarda la tabla de proporciones (`<tag>_medidas.json`).
- **Fotogramas**: `--frames --cid --anim --out [--yaw] [--view=feet] [--skel] [--contacts]`. Saca todos los
  fotogramas de una animación.
- **Validación anatómica**: mide en la pose de reposo, en fracción de la estatura H, y avisa con «!» si algo
  se sale del rango.
  - Las referencias (`REF`) salen de Drillis y Contini (1966), adaptadas a los centros articulares del esqueleto.
  - Brazo, antebrazo y mano se ajustaron para que cuadren con una envergadura humana de 0,97 a 1,08 H.
  - La cabeza se mide desde la articulación Head de VRoid, que está por encima de la barbilla.

Ejemplo:
```
VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 720x900x24" \
  godot --path game --resolution 720x900 res://tools/char_lab.tscn -- --audit --out=/tmp/audit --tag=antes
```

## 2. Hallazgos de la auditoría («antes»)

| # | Problema | Dónde | Gravedad |
|---|---|---|---|
| 1 | **Brazo (húmero) muy corto**: 0,126-0,139 H, cuando lo humano es ~0,165-0,175. El antebrazo era **más largo que el brazo** (relación 1,13; lo humano es ~0,8). Era el «antebrazo desproporcionado». | los 9 | alta |
| 2 | **Muslo corto y pierna larga**: muslo 0,218-0,226 y pierna (rodilla-tobillo) 0,257-0,266. Las rodillas quedaban demasiado bajas. | los 9 | alta |
| 3 | **Envergadura baja**: 0,90-0,985 H; un jugador de baloncesto ronda 1,0-1,07. | los 9 | media |
| 4 | **Las zapatillas se estiraban de un pie al otro** al separar las piernas (defensa, regates). La parte interior cogía los pesos del otro pie. | los 9 | alta |
| 5 | **Mismo cuerpo delgado para todos**: ROCCO (pívot) y BRICK (ala-pívot) no parecían fuertes. | los 9 | alta |
| 6 | **Defensa rígida**: pose casi en T, base estrecha y rodillas casi rectas. | animación | alta |
| 7 | **Animaciones «de muñeco»**: cada tramo entre claves era un smoothstep independiente, así que todas las partes paraban a la vez en cada clave. | `anims.py` | alta |
| 8 | Camiseta y pantalón del mismo color con franja negra en la cintura: de lejos parecen un vestido. | ropa | media (pendiente) |
| 9 | Caras genéricas de VRoid y pocas diferencias de rasgos entre personajes; el pelo de ZURI parece un casco. | caras | media (pendiente) |
| 10 | El regate de reposo va bastante erguido. | animación | baja (pendiente) |

Imágenes: `media/reborn/hoja_antes_kai.png` y `hoja_antes_rocco.png` (12 vistas cada una), y la fila «ANTES»
de `los9_*_antes_despues.png`.

## 3. Qué se cambió

### Cuerpo (Blender, `blender/build_vroid.py` y `vroid_cast.py`)
- **`_retarget_limbs(prop)`**: alarga o acorta cada hueso a lo largo de su eje y mueve la malla con él.
  - Objetivo por defecto: brazo 0,165, antebrazo 0,137 y muslo 0,243.
  - El tobillo queda fijo, así que la pierna conserva su longitud total y sube la rodilla.
  - GHOST y ZURI tienen brazos y muslos algo más largos (aleros); ROCCO tiene los brazos algo más cortos para
    no pasarse de envergadura.
- **Complexión por posición**: grosor por segmento (`girth`), anchura y fondo del tronco (`torso_w`, `torso_d`),
  hombros (`shoulder_dx`) y manos (`hand_k`).
  - Pívot (ROCCO) y ala-pívot (BRICK): espalda ancha, cuello y brazos fuertes y manos grandes.
  - Bases y escoltas: fibrosos.
  - Aleras (MIRA, ZURI): esbeltas con piernas de deportista.
- **Zapatillas**: cada pieza se marca con su lado al crearla (`cr_side`) y solo coge pesos de los huesos de
  ese lado. Si cerca solo hay piel del otro pie, se pega al pie propio.
- **Pantalón**: menos vuelo hacia dentro (no choca entre los muslos), bajo un poco más corto y remate del bajo
  con el color secundario.

### Animación (`blender/anims.py`)
- **`keys_anim` nuevo**: cada canal usa una cúbica monótona (Fritsch-Carlson).
  - La velocidad es continua entre claves y la curva no se pasa de los valores de las claves, así que un pie
    no atraviesa el suelo y una mano no atraviesa el balón.
  - El tronco y la cabeza llegan 1-2 fotogramas después (`LAG`): solape y seguimiento.
  - Afecta a las 41 animaciones hechas con claves: tiros, bandejas, mates, regates, pases, robos, tapones…
- **Defensa nueva**: base ancha, cadera baja, espalda inclinada y cabeza arriba. Una mano alta delante y la
  otra baja y abierta, con los codos doblados. El peso pasa de un pie al otro.

## 4. Resultado («después»)

| Personaje | hombros | brazo | antebrazo | mano | envergadura | muslo | pierna | antebrazo/brazo |
|---|---|---|---|---|---|---|---|---|
| KAI | 0.195 → 0.204 | 0.126 → 0.165 | 0.143 → 0.137 | 0.100 → 0.100 | 0.973 → 1.049 | 0.223 → 0.243 | 0.262 → 0.243 | 1.133 → 0.830 |
| NOVA | 0.154 → 0.163 | 0.139 → 0.165 | 0.136 → 0.137 | 0.097 → 0.097 | 0.929 → 0.994 | 0.224 → 0.243 | 0.263 → 0.244 | 0.977 → 0.830 |
| GHOST | 0.197 → 0.206 | 0.127 → 0.170 | 0.144 → 0.140 | 0.101 → 0.101 | 0.981 → 1.069 | 0.225 → 0.250 | 0.265 → 0.240 | 1.133 → 0.824 |
| BRICK | 0.195 → 0.218 | 0.128 → 0.165 | 0.145 → 0.137 | 0.100 → 0.103 | 0.979 → 1.072 | 0.226 → 0.243 | 0.266 → 0.248 | 1.133 → 0.830 |
| ROCCO | 0.198 → 0.221 | 0.128 → 0.162 | 0.145 → 0.132 | 0.101 → 0.105 | 0.985 → 1.063 | 0.226 → 0.245 | 0.266 → 0.247 | 1.133 → 0.815 |
| VEX | 0.196 → 0.201 | 0.127 → 0.165 | 0.144 → 0.137 | 0.100 → 0.100 | 0.977 → 1.046 | 0.224 → 0.243 | 0.264 → 0.245 | 1.133 → 0.830 |
| MIRA | 0.148 → 0.159 | 0.136 → 0.161 | 0.133 → 0.134 | 0.094 → 0.094 | 0.902 → 0.970 | 0.218 → 0.238 | 0.257 → 0.238 | 0.977 → 0.830 |
| ZURI | 0.159 → 0.168 | 0.139 → 0.168 | 0.136 → 0.138 | 0.098 → 0.098 | 0.936 → 1.010 | 0.224 → 0.250 | 0.263 → 0.237 | 0.977 → 0.821 |
| OMEN | 0.196 → 0.206 | 0.127 → 0.165 | 0.144 → 0.137 | 0.101 → 0.101 | 0.979 → 1.052 | 0.224 → 0.243 | 0.264 → 0.246 | 1.133 → 0.830 |

Datos completos en `media/reborn/antes_medidas.json` y `despues3_medidas.json`.

Notas:
- Las tres chicas (NOVA, MIRA y ZURI) quedan por debajo del rango de hombros de la tabla, pensado para hombres.
  Es deliberado: estilo anime y anchura femenina. MIRA conserva una cabeza grande (0,142) por estilo.
- Imágenes:
  - `media/reborn/los9_frente_antes_despues.png`, `los9_defensa_antes_despues.png` y
    `los9_regate_antes_despues.png`;
  - `media/reborn/hoja_despues_kai.png` y `hoja_despues_rocco.png`;
  - `media/reborn/zapatillas_defensa.png`;
  - `media/reborn/kai_tiro_secuencia.png` (12 fotogramas del tiro con la interpolación nueva).

## 5. Estado

| Elemento | Estado |
|---|---|
| Laboratorio de personajes y auditoría de 12 vistas | IMPLEMENTADO; probado en escritorio Linux (Vulkan por software, sin navegador) |
| Proporciones nuevas en los 9 | IMPLEMENTADO, VERIFICADO AUTOMÁTICAMENTE (tabla) y revisado a ojo en las hojas |
| Complexión por posición | IMPLEMENTADO, revisado a ojo (ROCCO, BRICK, KAI, MIRA) |
| Zapatillas que ya no se estiran | IMPLEMENTADO, revisado a ojo fotograma a fotograma (KAI y ROCCO) y en la hoja de los 9 |
| Defensa nueva | IMPLEMENTADO, revisado a ojo en los 9 |
| Interpolación con velocidad continua y solape | IMPLEMENTADO; tiro de KAI revisado fotograma a fotograma; resto sin revisar uno a uno |
| Batería de pruebas, soak, mono y equilibrio con los modelos nuevos | VERIFICADO AUTOMÁTICAMENTE (1381 bien, 0 fallos; 0 problemas) |
| En un iPhone o Android real | PENDIENTE DE IPHONE REAL / PENDIENTE DE ANDROID REAL |
| Caras, expresiones, pelo de ZURI, ropa que parece vestido, regate erguido | PENDIENTE |

## 6. Segunda tanda (v0.26): caras, pelo y estilos

- **Caras**: `C["face"]` en `vroid_cast.py` → `_sculpt_face`.
  - Parámetros: `eyes` (tamaño), `tilt` (grados del rabillo exterior), `jaw`, `cheek`, `chin` y `brow`. Los dos
    últimos se miden en fracción de la distancia ojos-boca.
  - Solo se mueve la parte delantera de la cara; la costura con el cuello queda fija.
  - Imagen: `media/reborn/los9_caras_antes_despues.png` (arriba, antes; abajo, después).
- **Estilos**:

  | Personaje | Estilo |
  |---|---|
  | KAI | TECHNICIAN |
  | NOVA | ACROBAT |
  | GHOST | SNIPER |
  | BRICK | POWER |
  | ROCCO | GUARDIAN |
  | VEX | SHOWMAN |
  | MIRA | FLOW |
  | ZURI | SNIPER |
  | OMEN | FLOW |

  - Los parámetros están en `STYLES` (`blender/anims.py`). Imagen: `media/reborn/los9_estilos_bote.png`.
- **Validación automática**: `tests/tests_reborn.gd`. Comprueba en los 9:
  - antebrazo/brazo entre 0,72 y 0,92;
  - brazo entre 0,155 y 0,19 H;
  - muslo entre 0,23 y 0,265 H;
  - muslo y pierna parecidos;
  - estilos válidos;
  - mismos tiempos de eventos.

## 7. Tercera tanda (v0.27): formas de tiro y caída

- **Formas de tiro** (`blender/anims.py`, tras `A["shoot"]`): `shoot_quick` y `shoot_high` usan los mismos
  fotogramas clave (0, 7, 10, 15, 17, 24, 27, 36) y los mismos eventos que `shoot` (despegue 10, suelta 16, caída
  27, de 30 por segundo). Cambian:
  - RÁPIDO: flexión casi nula (`drop` 0,04), balón en la frente (1,74 m) y brazo sin estirar del todo;
  - ALTO: flexión profunda (`drop` 0,31), balón por encima de la cabeza (2,12 m), brazo vertical y la otra mano
    arriba.
  - Imagen: `media/reborn/kai_formas_tiro.png` (fotogramas 0, 7, 10, 13, 16, 20 y 27).
- **Caída de grado 3** (`ankle_fall`, 28 fotogramas = 0,93 s; el desequilibrio de grado 3 dura 0,91 s): resbala el
  pie del lado al que iba, cae sobre la rodilla, apoya la mano y se levanta. Imagen: `media/reborn/kai_caida.png`.

## 8. Cuarta tanda (v0.28): RIOT POWER (fase D) y vida de los jugadores
- Un poder por personaje, cargado jugando y lanzado con la barra llena (`data/powers.json`,
  `scripts/match/riot_power.gd`). Lista y números en el CHANGELOG.
- Presentación: `docs/media/reborn/v28_poderes_A.jpg` y `v28_poderes_B.jpg` (los 9: corte de presentación y
  fotogramas siguientes), `v28_terremoto_eclipse.jpg` (onda del mate y reaparición), `v28_boton_listo.jpg`
  (botón PODER y anillo de «listo»).
- Vida: mirada al balón, `call_ball` y `power_up` (`v28_pedir_y_pose.jpg`, KAI en el laboratorio).
- Pendiente de esta fase: animación de cuerpo propia por poder; cámaras especiales por poder; poderes de pase
  y de rebote como tipos propios (hoy el rebote va dentro de MURALLA).
