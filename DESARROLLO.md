# COURT RIOT · archivo de desarrollo (encargo integral «AAA mobile street basketball»)

Este archivo sigue el encargo largo de 54 puntos. Se actualiza al final de cada bloque de trabajo y distingue
lo que está hecho de lo que solo está planeado. **Nada de lo marcado aquí se ha probado en un iPhone ni en un
Android real.**

Estados (los del encargo, punto 52):
**IMPLEMENTADO** · **VERIFICADO AUTOMÁTICAMENTE** (pruebas o simulaciones) · **VERIFICADO EN NAVEGADOR DE
ESCRITORIO** · **VERIFICADO CON TOQUES EMULADOS** · **PENDIENTE DE IPHONE REAL** · **PENDIENTE DE ANDROID REAL** ·
**BLOQUEADO** · **PENDIENTE**.

Versionado: el encargo llama «v0.13» a la fase 1, pero la v0.13 ya existía (economía y caras). **La fase 1 es la
v0.14.** El resto de fases se desplazan uno: fase 2 → v0.15, fase 3 → v0.16…

---

## 1. Estado inicial (auditoría del 2026-12-17, sobre la v0.13, commit 0cefb3d)

- **Motor:** Godot 4.8, renderizador Compatibility, GDScript. Unas 10 300 líneas de script.
  - Lo más grande: `menu.gd` (1690), `match.gd` (1650), `player.gd` (1250), `drill.gd` (890), `team_ai.gd` (750),
    `hud.gd` (670).
- **Datos en JSON (`game/data/`):** personajes, posiciones, reglas, regates (7), habilidades (33),
  talentos, vestuario (40 prendas), carrera (10 desafíos), ejercicios (11), misiones (15) y logros (15), economía.
- **Personajes:**
  - 5 jugables: KAI, NOVA, GHOST, BRICK y ROCCO. Son modelos de VRoid (CC0) retocados por script en Blender,
    con 62 huesos y 54 animaciones compartidas.
  - VEX está en los datos como «próximamente», pero no tiene modelo.
- **Formatos:** partidos 1v1, 2v2 y 3v3 contra IA, con tres dificultades. Además hay carrera, entrenamiento,
  laboratorio de pantallas, misiones, logros, tienda, fichajes, grado, premio diario y vestuario.
- **Herramientas de prueba:**
  - batería (`tests/`, 561 pruebas);
  - caza de errores (`tools/soak.tscn`, partidos de IA y «mono» que pulsa al azar);
  - medida de rendimiento con render por software (`tools/bench.tscn`);
  - capturas.
- **Web:** exportación con `tools/export_web.sh`. Probada en Chromium de escritorio con toques emulados.

## 2. Problemas encontrados (con datos)

Se escribió `tools/balance.tscn`, que simula partidos de IA contra IA y da estadísticas. Con 30 partidos sobre
la v0.13 salió esto:

| # | Problema | Dato | Causa |
|---|---|---|---|
| 1 | **El tapón era casi automático** | 5,8 tapones por partido con unos 28 tiros (~20 %). 30 tiros que iban a entrar acabaron taponados | `try_block` tiraba los dados **en cada fotograma** de la ventana, unas 30 veces por salto |
| 2 | **Soltar a tiempo no importaba** | Perfecto 39 % y bien 38 %. La IA nunca soltaba pronto ni tarde | Mantener pulsado soltaba solo a +0,06 s, que contaba como «bien» |
| 3 | **Tiros buenos que salían del aro** | De 77 triples que debían entrar, 19 rozaron el aro delantero y salieron | El error aleatorio del tiro bueno podía ir hacia delante y el arco era plano en tiros largos |
| 4 | **Interferencia tomada como rebote** | 23 de 77 triples buenos los atrapó alguien en el aire antes de llegar al aro (medido antes de arreglar el 3) | `try_grab` dejaba coger un tiro que bajaba aunque aún no hubiera tocado el aro |
| 5 | **El ataque cogía más rebotes que la defensa** | 6,6 de ataque frente a 7,2 de defensa | El tirador de tres iba a por su propio rebote (35 de 117) y la IA no hacía bloqueo de rebote |
| 6 | **El gancho era demasiado seguro** | 73 %, y 66 % tras los demás arreglos | Penalización base pequeña |
| 7 | **Faltaban estadísticas** | No se contaban pases, pérdidas, rebotes de ataque/defensa ni valoración | — |
| 8 | **La energía casi no se usa** | Energía media 0,98 en partidos de IA | La IA esprinta poco; sin arreglar (ver punto 5) |
| 9 | **Ejercicio «corte» con el balón suelto** | Con pulsaciones al azar, el balón se quedó 8 s en el suelo | El compañero y el rival del ejercicio no van a por él |

Otros hallazgos, sin cifra:

- `menu.gd` y `match.gd` son muy grandes. Hay que partirlos (pendiente; no se tocó para no romper nada).
- La lógica de tiro, pase, robo y tapón vive en `match.gd`. Si un día hay multijugador, habrá que separar la
  simulación de la presentación (ver el punto 43 del encargo).
- El HUD a veces deja textos de fondo por detrás de la pantalla de resultados, como «RIVAL · MATE POTENTE».

## 3. Prioridades (orden de trabajo)

1. Fase 1 (v0.14), **gameplay**: lo que cambia el resultado de los partidos (tiro, tapón, rebote, IA), medido
   con datos.
2. Estadísticas fiables, porque son la base de la valoración, el MVP, las misiones y el equilibrio.
3. Controles que faltaban (zurdo, sensibilidad, restaurar).
4. Las fases visuales y de contenido (personajes nuevos, canchas, modos) van después, y solo si el juego base
   aguanta.

## 4. Tareas pendientes (por fase)

**Fase 1 (resto):**
- IA que gestione la energía.
- Órdenes a compañeros.
- Pick and roll explícito.
- Más regates (de 7 a 24).
- Más tiros, mates y bandejas.
- Animaciones de desequilibrio por grados.
- Partir `match.gd`.
- Medir en móvil.

**Fase 2 (v0.15, visual):** hecho: canchas reutilizables, PIER 9 y SKYLINE, cámaras configurables y efectos
con intensidad (ver sección 8).
- Pendiente: rediseño de caras, pelo y materiales de los 5; animaciones; más canchas (el encargo habla de 6).

**Fase 3 (v0.16):**
- STREET RECRUITMENT con modelo 3D y prueba gratis.
- Estrellas 1–5 hasta nivel 30.
- Inventario.
- Probador de ropa.
- Primeros personajes nuevos.

**Fase 4 (hecha en la v0.18, ver sección 11):** Street League, Riot Cup, King of the Court, Last Shot, Rival
Night y eventos semanales. Quedan Triple Contest, Dunk Battle, Survival, Draft, Street Lab, Custom ampliado, Story
Mode y más misiones y logros ligados a los modos.

**Fase 5 (v0.18):**
- Resto de personajes.
- Repeticiones.
- Celebraciones.
- Música.
- RIOT PASS.
- Perfil completo e historial.

**Fase 6 (v0.20):** beta móvil.

## 5. En progreso

Nada a medias. La v0.18 está cerrada; lo siguiente está en `NEXT_SESSION.md`.

## 6. Terminado y verificado (v0.14)

| Qué | Estado |
|---|---|
| `tools/balance.tscn`: estadísticas de IA contra IA, con informe de texto y JSON | VERIFICADO AUTOMÁTICAMENTE (60 partidos, `docs/balance/`) |
| Tapón con una sola tirada por salto, en el punto más cercano | VERIFICADO AUTOMÁTICAMENTE: prueba con 40 saltos y equilibrio de 5,8 → 1,1 tapones por partido |
| Mantener TIRAR sale TARDE; ventanas en `rules.json → shot_timing`; la IA también falla el momento | VERIFICADO AUTOMÁTICAMENTE. En IA: perfecto 39 %, bien 30 %, tarde 30 %, pronto 24 %. PENDIENTE DE IPHONE REAL (cómo se siente) |
| Veredicto tras soltar: PERFECTO/BUEN TIRO/TEMPRANO/TARDE/MUY… + FUERA DE RANGO/TIRO FORZADO/BIEN DEFENDIDO/DESEQUILIBRADO + probabilidad | VERIFICADO AUTOMÁTICAMENTE y en capturas (`docs/media/v0.14/`) |
| Medidor con franja buena, franja perfecta y barra de PRESIÓN. Se enciende una vez al migrar | VERIFICADO en captura. PENDIENTE DE IPHONE REAL |
| Tiros buenos que entran: error hacia el fondo y arco mínimo de 50° | VERIFICADO AUTOMÁTICAMENTE: triples buenos que cuentan, 52/77 → 74/77; en la prueba, 35/35 |
| Interferencia: no se coge un tiro que va al aro | VERIFICADO AUTOMÁTICAMENTE |
| Rebote: bloqueo por IA y regla de alcance; el tirador exterior vuelve | VERIFICADO AUTOMÁTICAMENTE: rebote de ataque 48 % → 26 % del total |
| Gancho menos seguro | VERIFICADO AUTOMÁTICAMENTE: 73 % → 60 % |
| Estadísticas: pases, pérdidas, rebotes de ataque/defensa, pantallas y mates | VERIFICADO AUTOMÁTICAMENTE (cuadres: ataque + defensa = rebotes, robos ≤ pérdidas) |
| Valoración por posición, MVP (+40 monedas, +30 XP, +1 gema) y premios | VERIFICADO AUTOMÁTICAMENTE y en captura. Reparto de MVP en 60 partidos: C 17, SG 15, PG 14, SF 8, PF 6 |
| Controles: zurdo, sensibilidad del joystick, vibración y RESTAURAR CONTROLES | VERIFICADO AUTOMÁTICAMENTE (posiciones en espejo, límites, restaurar). PENDIENTE DE IPHONE REAL. La vibración no existe en Safari de iPhone |
| Ejercicios: un balón suelto más de 5 s reinicia la repetición | VERIFICADO AUTOMÁTICAMENTE (mono: 3 tandas, 0 problemas) |
| Peticiones de pase: los compañeros pasan el 46 % de las veces y, si no, dicen por qué | VERIFICADO AUTOMÁTICAMENTE (medido; no se cambió) |
| Guardado esquema 5 (medidor encendido una vez, perfil con MVP y pérdidas) | VERIFICADO AUTOMÁTICAMENTE |

Ya estaba antes y se comprobó en la auditoría: **la pulsación queda ligada a lo que el botón significaba al
tocarlo** (`HumanInput.semantic` y `valid_now`). Pedir el balón nunca se convierte en un tiro. VERIFICADO
AUTOMÁTICAMENTE desde la v0.4.

## 7. Problemas pendientes

- La IA casi no gestiona la energía (media 0,98).
- 3 de cada ~80 triples buenos aún los coge alguien por debajo del aro sin que hayan tocado el hierro. Es raro,
  pero falta entender por qué.
- MVP: el PF sale poco (6 de 60). Hay que revisar sus pesos cuando haya más datos.
- El tiro de dos entra un 65 %, por los mates (278 en 60 partidos) y los ganchos.
- `match.gd`, `menu.gd` y `player.gd` son demasiado grandes.
- Nada probado en un móvil real: controles, rendimiento, vibración, zonas seguras.

## 21. v0.28: RIOT POWER (Reborn, fase D) y jugadores con más vida

| Qué | Estado |
|---|---|
| Un poder por personaje (9), barra que se llena jugando, activación con botón / tecla / mando | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`--solo-v28`: datos, carga, activación, tope, aviso único) |
| Efecto de cada tipo: tiro (4), mate, regate, robo (2), muro | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (una prueba por tipo; SUPERNOVA punteado desde 6,4 m: ≥ 75 % dentro en 30 intentos) |
| La IA carga y lanza su poder | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (4 partidos 3c3: se lanzan, hacen efecto y se ven ≥ 3 tipos) |
| Presentación a pantalla, aura, anillo, chispas, estela del balón, onda del mate | IMPLEMENTADO · capturas en Linux (Godot, render por software) de los 9: `docs/media/reborn/v28_*.jpg` · revisado a ojo |
| Botón PODER táctil | IMPLEMENTADO · VERIFICADO CON TOQUES EMULADOS (Chromium de escritorio, ver CHANGELOG) |
| Barra del poder en el marcador y pestaña PODER en MOVIMIENTOS | IMPLEMENTADO · sin captura propia del menú |
| Cabeza que sigue el balón, pedir el balón (`call_ball`), pose de poder (`power_up`) | IMPLEMENTADO · animaciones revisadas a ojo en KAI (laboratorio) · la mirada, revisada en capturas de partido |
| La IA usa formas de tiro (RÁPIDO exteriores, ALTO interiores; fácil: de serie) | IMPLEMENTADO · cubierto por la batería y el equilibrio, sin prueba propia |
| Equilibrio con poderes | medido con `tools/balance.tscn` (ver CHANGELOG) |
| Poderes en concursos, entrenamientos y desafíos con guion | desactivados a propósito |
| Movimiento propio por poder (animación de cuerpo distinta para cada uno) | PENDIENTE (los 9 comparten la pose `power_up`; lo distinto es el efecto) |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 20. v0.27: formas de tiro por nivel, MOVIMIENTOS y caída de «tobillos rotos» (Reborn, fase C, segunda parte)

| Qué | Estado |
|---|---|
| 3 formas de tiro por nivel (CLÁSICO 1, RÁPIDO 3, ALTO 5): datos, animaciones en los 9, efecto en el tiro y guardado | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`--solo-reborn`: desbloqueo, guardado antiguo, ritmo ×1,12 / ×0,93, presión ×0,85, las tres sueltan) · revisado a ojo en KAI fotograma a fotograma |
| Pantalla MOVIMIENTOS (TIROS, REGATES, MATES; vista previa, EQUIPAR, PROBAR) | IMPLEMENTADO · capturas en Linux (Godot) · PROBAR comprobado con `tools/shots_v27.tscn` · la web carga en Chromium de escritorio; la pantalla no se recorrió con toques en la web |
| Caída de «tobillos rotos» (grado 3) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (existe en los 9, duración, solo en el grado 3) · revisado a ojo en KAI (lado y frente) |
| La IA usa formas de tiro | PENDIENTE (tira siempre con la de serie) |
| Biblioteca de regates por nivel, estilos en regates, mates y celebraciones, tiros firma por jugador | PENDIENTE |
| Pruebas | VERIFICADO AUTOMÁTICAMENTE: 1469 bien, 0 fallos; soak de 30 y mono sin problemas |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 19. v0.26: caras propias y estilos de movimiento (Reborn, fase C, primera parte)

| Qué | Estado |
|---|---|
| Caras propias por personaje (ojos, inclinación, mandíbula, barbilla, cejas, pómulos) | IMPLEMENTADO (`_sculpt_face`) · revisado a ojo en las caras de los 9 (`docs/media/reborn/los9_caras_antes_despues.png`) |
| Peinado nuevo de ZURI | IMPLEMENTADO · revisado a ojo · falta la opinión de la persona |
| Regate de reposo más bajo | IMPLEMENTADO · revisado a ojo |
| 7 estilos de movimiento (datos, Blender y pantalla PERSONAJES) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`--solo-reborn`: estilos válidos y mismos tiempos de eventos) · revisado a ojo en el bote de los 9 (diferencias sutiles) |
| Estilos en regates, mates, celebraciones; movimientos por nivel; menú MOVIMIENTOS | PENDIENTE |
| Pruebas | VERIFICADO AUTOMÁTICAMENTE: 1444 bien, 0 fallos; soak de 30 y mono sin problemas |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 18. v0.25: PROJECT REBORN, fases A y B (auditoría y nuevo estándar de personajes)

Detalle, tablas y capturas en `docs/REBORN_AUDIT.md`.

| Qué | Estado |
|---|---|
| Laboratorio de personajes (`tools/char_lab.tscn`): interactivo, auditoría de 12 vistas, fotogramas, validación anatómica | IMPLEMENTADO · probado en escritorio Linux (Vulkan por software) |
| Proporciones de los 9 (brazo/antebrazo 1,13 → 0,83; muslo 0,22 → 0,24; envergadura 0,90-0,98 → 0,97-1,07) | IMPLEMENTADO (`_retarget_limbs`) · VERIFICADO AUTOMÁTICAMENTE (tabla del laboratorio) · revisado a ojo en las hojas |
| Complexión por posición (`girth`, `torso_w`, `torso_d`, `shoulder_dx`, `hand_k` en `vroid_cast.py`) | IMPLEMENTADO · revisado a ojo |
| Zapatillas que no se estiran entre los pies (`cr_side` en `_transfer`) | IMPLEMENTADO · revisado a ojo fotograma a fotograma |
| Defensa nueva y peso que pasa de un pie al otro | IMPLEMENTADO · revisado a ojo en los 9 |
| `keys_anim` con cúbica monótona y solape de tronco y cabeza (41 animaciones) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (batería completa) · revisado a ojo solo el tiro de KAI |
| Pruebas con los modelos nuevos | VERIFICADO AUTOMÁTICAMENTE: 1381 bien, 0 fallos; soak de 30 y mono sin problemas; equilibrio de 40 partidos |
| Caras y expresiones propias, pelo de ZURI, ropa que parece vestido, regate erguido, pies que deslizan en defensa | PENDIENTE |
| Fases C-H del documento (animaciones por estilo, RIOT POWER, vestuario, canchas, tarjetas, presentación, optimización) | PENDIENTE |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 17. v0.24: contenido (ICON, SECRET, canchas, regates, prendas)

| Qué | Estado |
|---|---|
| 3 canchas nuevas: UNDERPASS (bajo el puente, focos), PARK (césped y árboles), SUNSET BEACH (arena, mar, palmeras); 6 en total | IMPLEMENTADO (Blender: `build_court.py`, `textures.py`; 11 814 / 19 030 / 16 276 triángulos) · VERIFICADO AUTOMÁTICAMENTE (`--solo-v24`: GLB, colisiones, datos) · revisado en capturas |
| ZURI (ICON, alero, 750 gemas) con exclusiva «Sangre fría» (mejor tiro y menos nervios en los finales ajustados) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`Match.clutch_time`, bonus en `shot_chance`) · revisado en capturas |
| OMEN (SECRET, escolta) que solo se consigue con 4 retos; exclusiva «Manos de sombra» (roba más y sale disparado) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`Save.secret_challenges` / `secret_ready` / `claim_secret`, contador `ankles3`, robo en `try_steal`) · revisado en capturas |
| 3 regates variantes (doble cruce, amago y cruce, tijera) que se desbloquean con habilidades pasivas | IMPLEMENTADO (Blender: `add_mirrored` en `anims.py`, 63 animaciones por modelo) · VERIFICADO AUTOMÁTICAMENTE (`Player.drib_variant`) · revisado en captura fija · **no revisado en movimiento a ojo** |
| 16 prendas nuevas (8 por personaje nuevo); 72 en total | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (datos y mallas) |
| Retratos de ZURI y OMEN | IMPLEMENTADO (`tools/portraits.tscn`) · revisado en captura |
| `menu.gd` partido en 3 archivos (`menu_core.gd` 408, `menu_modes.gd` 961, `menu.gd` 2143) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (batería completa y mono) |
| Barra de carga web con porcentaje y MB; paquete en trozos de 20 MB | IMPLEMENTADO (`tools/export_web.sh`) · VERIFICADO EN NAVEGADOR DE ESCRITORIO (Chromium, también con red lenta y sin XHR) · VERIFICADO CON TOQUES EMULADOS (fichajes y partido en UNDERPASS a 844x390) · **no en Safari** |
| Online (cuentas, emparejamiento, rankings) | **PENDIENTE: solo documentado** en `docs/ONLINE.md` (requisitos y costes orientativos; nada contratado ni activado) |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

Medidas (`tools/balance.tscn -- --n=40`): 28,8 puntos por partido, tiro en suspensión 36 % (modelo 37 %), gancho
59 %, bandeja 53 %, 132 mates metidos y 36 que se salen, bloqueo y continuación 4,0 por partido. OMEN: 42 % de
victorias en 12 partidos. ZURI no aparece en esa herramienta (las personas simuladas son los 5 originales).

## 16. v0.23: IA y juego

| Qué | Estado |
|---|---|
| Con balón dentro de la pista; coger o recibir pisando fuera es fuera | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`--solo-v23`) · los triples «bajo el aro» bajaron de 7 a 2 de ~150 en `tools/diag_threes.tscn` (los 2 que quedan son tapones legales) |
| Mates que se salen (1-45 % según defensa, mate y fuerza) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE · medido: 123 metidos y 34 fuera en 40 partidos · revisado en captura |
| Energía de la IA (reserva, final de partido, cansada pasa antes, esprint para recuperar) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE · **en IA contra IA la energía media sigue en 0,99**: la reserva casi nunca se toca porque la energía se recupera rápido |
| ÓRDENES (pantalla, corte, abrir) con botón y teclas 1-3 | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (la orden llega a la IA y cambia el plan) · revisado en capturas · **no probado con el dedo** |
| Bloqueo y continuación de la IA (rueda / se abre / pase al que sale) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE · 3,8 por partido |
| Compañero que pide el balón en verde | IMPLEMENTADO · revisado en captura |
| Desequilibrio por grados 1-3 | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (umbral, duración y aviso) · revisado en captura |
| Transiciones de animación por tipo | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (tiempos de `blend_for`) · no revisado a ojo en movimiento |
| Tiro de dos 54 %, triple 35 %, 28,4 puntos por partido | VERIFICADO AUTOMÁTICAMENTE (`tools/balance.tscn -- --n=40`) |
| MVP del PF (5 de 40; PG 13, C 9) | IMPLEMENTADO (pesos en `data/rating.json`) · sigue por debajo de las otras posiciones |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 15. v0.22: repeticiones, celebraciones, música, RIOT PASS gratis y perfil

| Qué | Estado |
|---|---|
| Repetición de mates: graba 4 s, empieza 0,9 s después del mate, ×0,5, cámara propia dentro de la valla, se salta, restaura cámara/HUD/pausa | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (con un partido falso: recorte a 4 s, sin grabar en pausa ni durante la repetición, duración, salto, sin repetición con el partido terminado) · VERIFICADO EN ESCRITORIO bajo xvfb (mate real en DUNK BATTLE, capturas) |
| 3 celebraciones nuevas en los 7 GLB (57 animaciones; las 54 anteriores sin cambios) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cada GLB las trae; al celebrar se usa la elegida) · pose revisada en render de Blender |
| Música propia (2 pistas en bucle, fundido, volumen 0 la para y al subir vuelve) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (carga, bucle, cambios de pista y volumen) · medida por números (RMS, sin recorte, costura). **Nadie la ha escuchado** |
| RIOT PASS gratis: 30 niveles, XP compartida, recoger una vez, RECOGER TODO, celebraciones | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (lógica y pantalla con botones pulsados) · revisado en capturas |
| PERFIL con récords e historial de 30 partidos | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE · revisado en capturas |
| Repetición, pase y música en la web y con toques | ver el informe final (exportación conjunta) |
| Todo en un iPhone o Android (incluido si la música suena bien y si la repetición va fluida) | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 14. v0.21: STORY MODE de 8 capítulos × 5 desafíos

| Qué | Estado |
|---|---|
| 8 capítulos, 40 desafíos con id único, sin dos iguales en tipo, reglas y objetivos; cada capítulo con 3 tipos o más | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (`--solo-v21`) · revisado en capturas |
| Reglas de cada desafío en el partido (marcador, energía, posesión, cancha, estilo, puntos) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (los 34 partidos se crean con sus reglas) |
| Concursos de triples y mates con meta, progreso y recompensa una vez | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE |
| Los 40 desafíos jugados por el «mono» (toques al azar) sin atascos | VERIFICADO AUTOMÁTICAMENTE (0 problemas) |
| Dificultad de cada desafío jugado por una persona | PENDIENTE (no jugado a mano; las metas están puestas a ojo) |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 13. v0.20 (fase 4 del encargo, tercera parte): STREET LAB, CUSTOM MATCH y misiones de modos

| Qué | Estado |
|---|---|
| STREET LAB: personaje prestado, habilidades bloqueadas a nivel 1-3, 4 defensores, 4 situaciones, energía infinita, repeticiones, panel con lecturas | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cfg, colocación, fin de repetición, panel con regate y tiro reales, habilidades a nivel 3, sin premios ni misiones) · revisado en capturas |
| CUSTOM MATCH: formato, cancha, canastas 2-3 / 1-2 / 2-4, mate, objetivo, tiempo, posesión, IA, estilo, habilidades, talentos, energía | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cada opción llega al partido y cambia los puntos, el reloj y la energía; contador una vez por partido) · revisado en capturas |
| Misiones y logros de los modos | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cada estadística sube con su evento) |
| Los dos modos en la web con toques | ver el informe de la entrega (VERIFICADO CON TOQUES EMULADOS si pasa) |
| STORY MODE (8 × 5) | PENDIENTE (v0.21) |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 12. v0.19 (fase 4 del encargo, segunda parte): concursos, supervivencia y draft

| Qué | Estado |
|---|---|
| TRIPLE CONTEST: posiciones, balones especiales, fuego, tiempo, medidor (el del tiro), récord, 3 dificultades, rivales simulados, premios | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (reglas, concurso completo con tiros reales de 25 balones en 27,5 s, tiempo agotado en DIFÍCIL) · revisado en capturas |
| DUNK BATTLE: selector de mate y alley, 5 jueces, nulos, variedad que castiga repetir, clasificación y final | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (jueces, un molino real y un alley real en el partido, nulos, rondas) · revisado en capturas |
| SURVIVAL COURT: cansancio arrastrado medido con la energía gastada, sin energía de pago, hitos, abandono = derrota | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cansancio aplicado al partido siguiente, fin de serie, hitos una vez) · revisado en capturas |
| DRAFT CHALLENGE: cartas al azar, personajes prestados, 3 partidos | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (cartas deterministas, prestados que no se desbloquean, XP a tu personaje, premio) · revisado en capturas |
| Los cuatro modos en la web con toques: concurso de triples completo, dos mates reales, empezar y abandonar un draft, pantalla de SURVIVAL | VERIFICADO CON TOQUES EMULADOS (Chromium 844x390, 0 errores de consola) |
| Tiempos del concurso de triples y notas de los mates con una persona jugando | PENDIENTE (no jugado a mano) |
| STREET LAB, CUSTOM MATCH ampliado, STORY MODE (8 × 5) | entonces PENDIENTE; los dos primeros, hechos en la v0.20 |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 11. v0.18 (fase 4 del encargo): modos offline

| Qué | Estado |
|---|---|
| Marco de modos (`scripts/modes/`, `data/modes.json`, `Save.data["modes"]`, resultados con SIGUIENTE) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE · revisado en capturas |
| IA de nivel continuo (0-1,15) y 7 estilos de equipo | VERIFICADO AUTOMÁTICAMENTE (los niveles 0, 0,5 y 1 coinciden con fácil, normal y difícil; partidos de 45 s sin errores). Equilibrio de la IA contra la IA: ver `docs/balance/v0.18_*` |
| STREET LEAGUE: 13 divisiones, PL, ascensos, retos, aviso offline | VERIFICADO AUTOMÁTICAMENTE y en captura |
| RIOT CUP: 8 equipos, cuadro coherente y guardado, 3 dificultades, premios y trofeos | VERIFICADO AUTOMÁTICAMENTE (incluye guardar y cargar a mitad de copa) y en captura |
| KING OF THE COURT: racha, récord, hitos una vez, abandonar = derrota | VERIFICADO AUTOMÁTICAMENTE y en captura |
| LAST SHOT: 20 situaciones, final «clutch», 5 abiertas | VERIFICADO AUTOMÁTICAMENTE (las 20 se configuran; 4 se juegan hasta el final sin mandos) y en captura. **No se han jugado a mano**: no se sabe si son demasiado fáciles o difíciles |
| Canasta sobre la bocina | VERIFICADO AUTOMÁTICAMENTE (reglas) |
| RIVAL NIGHT: 7 equipos temáticos | VERIFICADO AUTOMÁTICAMENTE y en captura |
| Eventos semanales con tema y modificadores; cambiar la fecha no bloquea | VERIFICADO AUTOMÁTICAMENTE (7 días, 12 temas aplicados al desafío del martes, premio una vez por fecha, sábado y domingo enlazados) y en captura |
| Menú de modos y partido de KOTC en la web (toques), salir a mitad, LAST SHOT, EVENTOS y RIOT CUP | VERIFICADO CON TOQUES EMULADOS (Chromium 844x390, 0 errores de consola) |
| TRIPLE CONTEST, DUNK BATTLE, SURVIVAL COURT, DRAFT CHALLENGE | hechos en la v0.19 (sección 12) |
| STREET LAB, CUSTOM MATCH ampliado, STORY MODE | PENDIENTE (no aparecen en el menú) |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 10. v0.17 (fase 3 del encargo): STREET RECRUITMENT, estrellas, inventario y probador

| Qué | Estado |
|---|---|
| VEX y MIRA (modelo, retrato, datos, exclusivas, prendas) | IMPLEMENTADO · VERIFICADO AUTOMÁTICAMENTE (juegan partidos, exclusivas medidas en `shot_chance`) · revisado en capturas |
| STREET RECRUITMENT: ficha completa con modelo 3D y presentación | VERIFICADO AUTOMÁTICAMENTE y en captura |
| Precios por categoría (Street 150, Pro 300, Elite 500, Icon 750, Secret por desafíos) | VERIFICADO AUTOMÁTICAMENTE (Icon y Secret sin personajes todavía: PENDIENTE de contenido) |
| PROBAR GRATIS (entrenamiento sin premios) | VERIFICADO AUTOMÁTICAMENTE y en captura |
| Fichaje sorpresa (100 gemas, sin duplicados, probabilidades, confirmación, desactivable) | VERIFICADO AUTOMÁTICAMENTE y en captura |
| Animación de fichaje que se puede saltar (posición, silueta con luz, nombre, pose, sonido, «¡FICHADO!») | VERIFICADO AUTOMÁTICAMENTE (SALTAR) y en captura. El sonido no se ha oído (entorno sin audio) |
| Estrellas 1-5, niveles 10-30, ascensos 1.500-12.000, límite del 12 % | VERIFICADO AUTOMÁTICAMENTE |
| Objetos (bebidas, balón, manual) e INVENTARIO con usar 1 / varios y confirmación | VERIFICADO AUTOMÁTICAMENTE y en captura |
| Probador (girar, arrastrar, acercar, vista previa) | VERIFICADO AUTOMÁTICAMENTE y en captura. PENDIENTE DE IPHONE REAL (arrastrar con el dedo) |
| Premios por partido del punto 20, MVP, primera victoria del día, una liquidación por partido | VERIFICADO AUTOMÁTICAMENTE |
| Todo en un iPhone o Android | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |

## 9. v0.16 (petición de la persona): ritmo, rebote y bloqueo

Petición: que el aviso de canasta diga el equipo y no el personaje; poder hacer *box out* (echar al rival hacia
atrás para que no coja el rebote); que todo vaya menos rápido.

| Qué | Estado |
|---|---|
| Aviso de canasta con el equipo («¡TRIPLE DE RIOT! +3») | VERIFICADO AUTOMÁTICAMENTE y en captura |
| BLOQUEAR (botón 2 con el balón en el aire, mantener): colocación, pose, empujón según fuerza, menos alcance al bloqueado | VERIFICADO AUTOMÁTICAMENTE (sin bloquear el rival llega a 0,7 m del aro; bloqueando acaba a 3,0 m; fuerte contra débil 3,3 m, débil contra fuerte 2,1 m) y en captura. PENDIENTE DE IPHONE REAL (tacto) |
| IA que bloquea a su par mientras el balón está alto | VERIFICADO AUTOMÁTICAMENTE (2 partidos 3x3: 56 contactos, 24 rebotes ganados con bloqueo) |
| Estadística «bo», valoración, aviso «¡BLOQUEO DE REBOTE!» | VERIFICADO AUTOMÁTICAMENTE |
| Ejercicio REBOTE con bloqueo | VERIFICADO AUTOMÁTICAMENTE (entrada táctil simulada: «Bloqueo y rebote») |
| Ritmo más pausado con frenada rápida (`rules.json` → `pace`) | VERIFICADO AUTOMÁTICAMENTE (equilibrio antes y después). PENDIENTE DE IPHONE REAL (si se siente bien) |

## 8. Fase 2 (v0.15, visual): terminado y verificado

Antes de empezarla se comprobó lo que la fase 1 exige: 12 partidos por formato (1v1, 2v2, 3v3), todos terminados.
Así apareció un fallo de la herramienta, que leía `--format=1v1` como 3x3; está arreglado.

| Qué | Estado |
|---|---|
| Canchas reutilizables: medidas, aro y colisiones comunes; decorado, pintura y luz por cancha (`courts.json`) | VERIFICADO AUTOMÁTICAMENTE (el script de Blender compara las medidas; pruebas de datos, modelos y focos) |
| PIER 9 (muelle de noche, 4 focos sin sombra, sin focos en calidad baja) | VERIFICADO AUTOMÁTICAMENTE y en capturas. PENDIENTE DE IPHONE REAL (rendimiento de los focos) |
| SKYLINE (azotea de día entre rascacielos) | VERIFICADO AUTOMÁTICAMENTE y en capturas. PENDIENTE DE IPHONE REAL (cuesta más de dibujar que Block 7 en software) |
| Selector CANCHA en PARTIDO; el fondo del menú cambia; EMPEZAR abajo a la derecha | VERIFICADO EN NAVEGADOR DE ESCRITORIO y CON TOQUES EMULADOS (ver informe de la web) |
| Efectos de jugada (mate, triple, perfecto, tapón, robo) con EFECTOS BAJOS/NORMALES/ALTOS | VERIFICADO AUTOMÁTICAMENTE (número de chispas, anillo, tope, borrado) y en captura. PENDIENTE DE IPHONE REAL (cómo se ven en pequeño) |
| CÁMARA CERCA/NORMAL/LEJOS | VERIFICADO AUTOMÁTICAMENTE (cerca < normal < lejos, ±15 %) y en capturas |
| Misma semilla en distinta cancha → mismo partido (la cancha no cambia el juego) | VERIFICADO AUTOMÁTICAMENTE |
| Caras, pelo, materiales y animaciones de los personajes | PENDIENTE |
| Rendimiento en móvil | PENDIENTE DE IPHONE REAL · PENDIENTE DE ANDROID REAL |
