# Para la próxima sesión (continuar exactamente desde aquí)

## Regla de la persona: ahorro de GitHub Actions (2026-12-18, cuenta al 90 %)
- Compila y prueba **aquí** (Godot, Blender, Chromium); no lances workflows para probar.
- Agrupa los cambios en pocos pushes. `claude/court-riot-v0-1` no tiene workflows. **Cada push a `claude/web`
  lanza «pages build and deployment»** (~45 s; el repositorio es público, así que no gasta minutos facturables),
  pero empuja `claude/web` solo al cerrar una versión.
- Cancela las ejecuciones redundantes; no actives servicios de pago ni cambies la visibilidad de los repositorios.

## Estado
- Rama `claude/court-riot-v0-1` del repositorio `Ghostproloco/court-riot-`. Última versión: **v0.28**
  (PROJECT REBORN, fase D: RIOT POWER, y jugadores con más vida).
  - v0.28: `data/powers.json`, `scripts/match/riot_power.gd` (`RiotPower`: `add`, `on_event`, `tick`,
    `activate`, ganchos y la IA), `Player.power` / `power_on`, `cfg.powers` / `power_start` / `power_rate`,
    `hud.power_cutin`, `PlayerVisual._power_fx` / `_look` / `_calling`, `ball.set_power_trail`, botón PODER,
    pestaña PODER en MOVIMIENTOS; animaciones `call_ball` y `power_up`; la IA con forma de tiro; pruebas
    `tests/tests_v28.gd` (`--solo-v28`); capturas `tools/shots_v28.tscn` (`--cids=`, `--life`);
    `balance.tscn -- --no-powers`; en la web, `?debug=1&pow=1` llena las barras para probar.
    Las pruebas antiguas (`_hm`) van sin poderes salvo que pidan `powers: true`.
  - **Siguiente** (por orden sugerido): animación de cuerpo propia por poder y cámara de poder; poderes en
    misiones y logros; biblioteca de regates por nivel con EQUIPAR en MOVIMIENTOS; estilos en regates, mates
    y celebraciones; tiros firma; después fases E-H del encargo. Pedir opinión a la persona sobre la
    frecuencia de carga (hoy ~2 poderes por partido de 3 minutos para quien juega).
  - Anterior, v0.27 (fase C: formas de tiro por nivel, pantalla MOVIMIENTOS y caída de «tobillos rotos»).
  - v0.27: `data/moves.json` (`shots`, `dunks`), `Db.shot_forms` / `shot_form`, `Save.shot_form` /
    `shot_form_unlocked` / `set_shot_form`, `Player.shot_form` (en `begin_shot`), `cfg.shot_form` en
    `_equip_skills`; `PlayerVisual.SHOOTS` y caída `ankle_fall` en el grado 3; `menu._page_moves` y
    `_moves_rows`; animaciones `shoot_quick`, `shoot_high`, `ankle_fall(_L)` en `blender/anims.py`; pruebas en
    `tests_reborn.gd` (`--solo-reborn`); capturas `tools/shots_v27.tscn`.
  - v0.26: `_sculpt_face` + `face` en `vroid_cast.py`; `STYLES`/`styled` en `anims.py` (`definitions(rig, style)`
    lee `characters.json → style`); `data/styles.json`, `Db.style_of`.
  - Encargo vigente: el documento «PROJECT REBORN» de 72 puntos (fases A-H).
  **Lee primero `docs/REBORN_AUDIT.md`** y `DESARROLLO.md` §18.
  - Hecho:
    - laboratorio `tools/char_lab.tscn` (`--audit`, `--frames`);
    - proporciones (`_retarget_limbs`, `PROP`) y complexión por posición en `vroid_cast.py`;
    - zapatillas (`cr_side`), defensa nueva y `keys_anim` con cúbica monótona y `LAG` en `anims.py`;
    - los 9 reconstruidos con `build_vroid.py`, retratos regenerados.
  - **Siguiente (fase B pendiente y C)**:
    - caras propias por personaje (mandíbula, nariz, cejas con claves de forma o escultura en `build_vroid.py`)
      y expresiones;
    - pelo de ZURI;
    - ropa que no parezca vestido (franja de cintura y colores de pantalón);
    - regate de reposo más bajo;
    - bloquear el pie de apoyo en la locomoción;
    - estilos de animación por personaje (fase C), RIOT POWER (D)…
  - Lo que **no** se puede hacer aquí: probar en iPhone o Android reales y generar el APK (red bloqueada).
  - Web v0.28: rama `claude/web` 1705046; artefacto versión **1797606728-6a7f** (próxima `base_version`). Probada
    en Chromium con toques emulados (`scratchpad/webv28.js`, `?debug=1&pow=1`): PODER funciona, 0 errores.
  - Web v0.27: rama `claude/web` a58b3e6; artefacto versión **1797571432-a411** (próxima `base_version`); se suben
    `index.html`, `index.data.js` e `index.data2.js` desde `scratchpad/pages/`. Probada en Chromium con toques
    emulados (carga y partido): 0 errores.
  - (antes) Web v0.26: rama `claude/web` 7b32f81; artefacto versión 1797567034-740b. Probada en
    Chromium con toques emulados a 844x390 (carga, menú, partido en UNDERPASS, pausa): 0 errores.
- Versión anterior **v0.24** (contenido: ZURI ICON, OMEN SECRET con retos, canchas UNDERPASS / PARK / SUNSET
  BEACH, 3 regates variantes, 16 prendas, `menu.gd` partido, barra de carga web, `docs/ONLINE.md`).
  - v0.24: menú en 3 archivos (`scripts/ui/menu_core.gd` → `menu_modes.gd` → `menu.gd`, herencia en cadena);
    `Match.clutch_time`, exclusivas `ex_zuri` / `ex_omen`; `Save.secret_challenges` / `secret_ready` /
    `claim_secret`; `Player.drib_variant` y `dribbles.json → variants`; canchas con `blender/build_court.py
    underpass park beach` y `blender/textures.py`; pruebas `--solo-v24` (72); capturas `tools/shots_v24.tscn
    -- --solo=canchas|personajes`.
  - Web v0.24: rama `claude/web` 6eb37ac; artefacto versión **1797559695-9c50** (próxima `base_version`). El
    paquete va en **trozos de 20 MB** (`index.data.js`, `index.data2.js`…) porque el visor no acepta archivos de
    más de 32 MiB: al republicar, sube `index.html` y **todos** los `index.data*.js` (y `index.wasm` / `index.js`
    si cambia el motor). Pruebas web: `scratchpad/webv24a.js` … `webv24e.js` (carga, red lenta, fichajes,
    partido con toques y vuelta al `<script>` si XHR falla).
  - **Siguiente** (lo que queda y se puede hacer aquí): partir `match.gd` y `player.gd`; variantes de cara y pelo
    para ZURI y OMEN; más regates; ver los variantes en movimiento. Lo que **no** se puede hacer aquí: probar en
    iPhone o Android reales, generar el APK (red bloqueada) y el online (necesita servidor de pago; ver
    `docs/ONLINE.md`).
  - v0.23: `Court.clamp_in_court`, `Match._out_by`, `Match.dunk_miss_chance` / `_dunk_miss`, grados en
    `on_drib_cut` y `Player.lose_balance(dur, dir, grade)`, `PlayerVisual.blend_for`; IA: `TeamAI.give_order`,
    `reserve`, `clutch`, planes `screening`/`roll`/`pop`; mandos: botón «order» en `touch_controls.gd`;
    pruebas `--solo-v23` (50); capturas `tools/shots_v23.tscn`; diagnóstico `tools/diag_threes.tscn`.
  - v0.22: `scripts/fx/replay.gd` (`Replay`), `Sfx.music`, `tools/gen_music.py`, `Save.pass_*` y `add_history`,
    `menu._page_riotpass` y `_profile_history`; pruebas `--solo-v22` (137); capturas `tools/shots_v22.tscn`.
  - v0.20:
    - `scripts/modes/street_lab.gd` (`StreetLab`, `cfg.mode` = `streetlab`, cuenta como `training`);
      `Modes.lab_cfg(cid, skills, nivel, defensor, situación, infinita)`; `cfg.skill_lv` en `_equip_skills`;
    - `Modes.custom_cfg(c)` con `pts_two`, `shot_clock`, `energy_cap_all` (nuevos en el partido);
    - pantallas `menu._page_lab` y `menu._page_custommatch` (con `_opt_row`); 12 tarjetas en MODOS;
    - pruebas `-- --solo-v20` (56); capturas `tools/shots_v20.tscn -- --out=DIR`.
  - v0.21: `data/career.json` (8 capítulos), `Career.match_cfg` con `type` contest/dunk y reglas, `story` en
    `Contest`/`DunkBattle`; pruebas `--solo-v21` (35); capturas `tools/shots_v21.tscn`.

  Antes, **v0.19** (concursos, supervivencia y draft):
  - v0.19:
    - concursos como escenarios: `scripts/modes/contest.gd` (`Contest`) y `scripts/modes/dunk_battle.gd`
      (`DunkBattle`); el partido los crea con `cfg.mode` = `contest` / `dunk` (cuentan como `training`: sin rival
      ni posesiones); `Modes.contest_cfg(diff, posición_riot)` y `Modes.dunk_cfg(diff)`;
    - DUNK BATTLE: selector en `hud._dunk_chooser` (botones `Dunk_<id>`, `Alley_si/no`, `DunkGo`),
      `Player.force_dunk`, `cfg.dunk_open` (todos machacan, ventana de 3,9 m, sin pérdida en el pase);
    - SURVIVAL / DRAFT en `modes.gd` (`survival_*`, `draft_*`, `Modes.abandon(serie)`); `cfg.energy_cap` por
      personaje y `energy_used` en los resultados; pantallas `menu.gd` → `_page_contest`, `_page_dunk`,
      `_page_survival`, `_page_draft`;
    - pruebas `-- --solo-v19` (100); capturas `tools/shots_v19.tscn -- --out=DIR`;
    - web: rama `claude/web` a7eee5d, artefacto versión 1797551301-1003 (próxima `base_version`; se suben solo
      `index.html` e `index.data.js` si el motor no cambia); pruebas web `scratchpad/webv19.js` y `webv19b.js`
      (844x390, toques emulados).
  - (Lo que entonces quedaba del punto 28 se hizo en la v0.20, salvo STORY MODE.)

  Antes, **v0.18** (modos offline):
  - v0.18:
    - modos: `scripts/modes/modes.gd` (liga, copa, rey de la pista, Rival Night; `on_start` / `on_result`) y
      `scripts/modes/events.gd` (eventos, temas, LAST SHOT, `scenario_cfg`); datos en `data/modes.json`; estado en
      `Save.data["modes"]` (sin cambio de esquema);
    - IA: `TeamAI.set_level(0..1,15)` y `set_style(id)`; en el partido, `cfg.ai_level` y `cfg.rival_style`
      (solo el rival);
    - partido: `cfg.series`, `rival_name`, `pts_three`, `pts_dunk`, `score`, `no_overtime`; modos `lastshot` y
      `event` con `cfg.scenario_def`; canasta sobre la bocina en `MatchRules` (`shot_air`, `await_buzzer`,
      `shot_over`);
    - `Scenario`: final `clutch`, contadores `threes`, `oreb` y `dunks`, `grant_key`, `_store()`;
    - interfaz: `menu.gd` → `_page_modes`, `_page_kotc`, `_page_cup`, `_page_league`, `_page_lastshot`,
      `_page_events`, `_page_rival`; `hud.gd` → resultados con el modo y `menu_page()`;
    - pruebas `-- --solo-v18` (114); capturas `tools/shots_v18.tscn -- --out=DIR`;
    - web: rama `claude/web` b7c8d5e, artefacto versión 1797543972-2ec1 (próxima `base_version`); prueba web
      `scratchpad/webv18.js` (844x390, toques emulados: portada → MODOS → KOTC → partido → pausa → salir →
      aviso de abandono → LAST SHOT → EVENTOS → RIOT CUP), 0 errores de consola.
  - **Siguiente** (resto del punto 28 del encargo):
    - TRIPLE CONTEST (5 posiciones, balones especiales, tiempo, medidor, récord y dificultad): se puede hacer
      sobre el modo `training` o con un `Drill` nuevo;
    - DUNK BATTLE (puntuar ejecución, dificultad, variedad y tiempo, sin repetir el mismo mate);
    - SURVIVAL COURT (cansancio arrastrado), DRAFT CHALLENGE (equipo temporal con personajes no fichados);
    - STREET LAB, CUSTOM MATCH ampliado (los modificadores ya existen en el partido), STORY MODE de 8 capítulos;
    - misiones y logros de los modos;
    - o lo que pida la persona.

  Antes, **v0.17** (fase 3 del encargo: STREET RECRUITMENT, estrellas, inventario, probador, VEX y MIRA):
  - v0.17:
    - personajes nuevos: `blender/characters.py` + `blender/vroid_cast.py` → `build_vroid.py vex mira`;
      retratos con `tools/portraits.tscn -- --only=face_vex,face_mira`; prendas en `data/wardrobe.json`;
      exclusivas `ex_vex` / `ex_mira` (solo su personaje: `Db.skill_fits`);
    - fichajes: `menu.gd` → `_page_sign`, `_reveal`, `_confirm`, `_surprise_ask`; `save_game.gd` → `sign_price`
      por categoría, `surprise_pool` / `surprise_recruit`; datos `economy.json` → `recruit`;
    - estrellas: `save_game.gd` → `star`, `ascend`, `attr_bonus` con `progress_cap` (12 %); esquema 6;
    - objetos: `use_drink(item, cid, n)`, `use_skill_item(item, skill, n)`, `useful_count`; `_page_inventory`;
    - premios del partido: `Save.match_rewards` (usado en `hud.show_results`);
    - pruebas `-- --solo-v17` (106); capturas `tools/shots_v17.tscn -- --out=DIR`;
    - web: rama `claude/web` 21b3310, artefacto versión 1797529811-6d03 (próxima `base_version`).
  - **Siguiente:**
    - personajes ICON y SECRET (y desafíos que desbloqueen SECRET);
    - o la fase 4 del encargo según `DESARROLLO.md`;
    - o lo que pida la persona.
    - Para añadir un personaje:
      1. entrada en `characters.py` y `vroid_cast.py`;
      2. `build_vroid.py <id>`;
      3. `godot --import`;
      4. retrato;
      5. datos en `characters.json` (con `category` y `signature`);
      6. 8 prendas en `wardrobe.json`.

  Antes, **v0.16**:
  - v0.16:
    - aviso de canasta por equipo (`match.gd` → `_on_scored`, `TEAM_NAMES`);
    - bloqueo de rebote: `Intent.box_held`, `HumanInput` (botón 2 en contexto "air" = "box"),
      `Player._box_steer` (colocación), `Match._box_out` (empujón), `Match.box_pick`, `Player.boxed_t` (en
      `rebound_factor`), estadística `bo`, IA en `team_ai._loose`; datos en `rules.json` → `box_out`;
    - ritmo en `rules.json` → `pace` (`Db.pace(clave, defecto)`), con `brake_k` en `Player._move`;
    - pruebas `-- --solo-v16` (25); capturas `tools/shots_v16.tscn -- --out=DIR`.
  - **Siguiente:** la fase 3 del encargo pasa a ser la **v0.17** (STREET RECRUITMENT con modelo 3D, estrellas,
    inventario, probador, primeros personajes nuevos), o seguir con lo que pida la persona.

  Antes, **v0.15** (fase 2, visual):
    - canchas reutilizables: `blender/build_court.py <id>` + `data/courts.json` + `CourtWorld.new(id)`;
    - canchas PIER 9 (noche) y SKYLINE (azotea);
    - efectos de jugada (`scripts/fx/play_fx.gd`, ajuste EFECTOS) y ajuste CÁMARA;
    - selector de cancha en PARTIDO.
  - Pruebas: `-- --solo-v15` (64). Capturas: `tools/shots_v15.tscn -- --out=DIR [--what=courts,menu,camera,fx]`
    a 1280x592.
  - Rendimiento por cancha: `tools/bench.tscn -- --court=<id>` y `tools/court_cost.tscn -- --court=<id>`.
  - **Siguiente:**
    - resto de la fase 2: caras, pelo y materiales de los 5 personajes, animaciones y alguna cancha más;
    - o la fase 3 (v0.17: STREET RECRUITMENT con modelo 3D, estrellas, inventario, probador, primeros
      personajes nuevos).
    - Para añadir una cancha: escribe `decor_<id>` en `build_court.py`, añade su tema en `THEMES` (y sus
      texturas en `textures.py` → `make_theme`) y crea su entrada en `courts.json`.

  Antes, **v0.14** (fase 1, gameplay):
  - herramienta de equilibrio: `godot --headless --path game res://tools/balance.tscn -- --n=30 [--format=1v1]
    [--json=…]`;
  - tapón con una tirada por salto, soltar a tiempo importa, tiros buenos que entran, interferencia, bloqueo de
    rebote, estadísticas, valoración y MVP, veredicto y presión, zurdo, sensibilidad, vibración y restaurar
    controles;
  - guardado de esquema 5 (la v0.15 no cambia el esquema: los ajustes nuevos llegan por los valores por defecto).

  Antes, **v0.13**:
  - **economía al estilo de la referencia, con números propios** (`data/economy.json`, `docs/ECONOMY.md`):
    FICHAR (se empieza con KAI), gemas solo jugando, TIENDA, premio diario, grado C→B→A→S con balones, bebidas de
    XP y el nivel de personaje limitado por el de cuenta. Guardado de esquema 4;
  - **personajes más anime**: ROCCO con pelo generado (`make_spikes`), GHOST con los ojos visibles, ojos con
    contorno oscuro y piel sin quemar (`character.gdshader`: `diffuse_k`, `ambient_k` y `face_flat`).

  Antes, **v0.12**: bote de verdad
  (palma abajo, empuje, bote y vuelta a la palma), regates que botan pegados al cuerpo, **enfriamiento por regate**
  (`dribbles.json` → `cd`; botón REGATE con cuenta atrás), cinco dedos por mano (62 huesos), cuerpos más atléticos,
  camiseta metida, y arreglos encontrados con `tools/soak.tscn` (resultados, ejercicio de rebote). Antes, v0.11: misiones del día
  (3 de 15, `data/missions.json`, `scripts/progress/quests.gd` y `quest_tracker.gd`), 15 logros de 3 niveles, página
  MISIONES (botón verde con aviso) y **capítulo 2 de la carrera** (LA LIGA DEL PUENTE, 5 desafíos; `career.json` con
  `chapters`, habilidades prestadas `setup.skills`, ayuda `setup.alley_hint`). Antes, v0.10: alley-oop por tipo (una mano, molino, hachazo), pase por la espalda,
  gancho en carrera, ejercicio MOVIMIENTOS, sonidos propios (33 habilidades, 54 animaciones). Antes, v0.9: mates nuevos (una mano, hachazo, molino), paso europeo,
  bombita, fade, pase picado y sin mirar; 31 habilidades (contextual, pasiva, activa con botón y estética), 3 ranuras;
  pantalla de PERSONAJES nueva. Antes, v0.8: personajes anime a partir de las muestras CC0 de VRoid
  (`blender/fetch_vroid.sh` → `blender/build_vroid.py <id>`, reparto en `blender/vroid_cast.py`) y portada nueva
  con la organización de la captura de Dunk Nation (perfil, monedas, panel plegable, aura, modos con retrato,
  accesos abajo). La v0.7 trajo el arco de defensa y el alley-oop. La v0.6 trajo los cuerpos con codos y rodillas, el esqueleto de 40 huesos y el amago de
  crossover.
- Última petición: «más cosas como Dunk Nation» (tras «todo igual a Dunk Nation»).
- Última petición de la persona: «todo igual a Dunk Nation, el menú que te pasé, los regates… modelos bien,
  con codos, mejores regates y animaciones». Se acerca la jugabilidad con aspecto propio (no se copia su
  interfaz ni su arte). La captura del menú llegó y se usó en la v0.8. Última petición: «busca modelos gratis…
  los personajes están feos» → hecho en la v0.8.
- Última petición: «Sigue» (tras la v0.10) → v0.11.
- Última petición (v0.12): más realismo (codos, dedos), que el bote se vea, enfriamiento en el regate, arreglar
  errores, «como Dunk Nation». Hecho en la v0.12; ver WORKLOG. Pendiente de esa petición: más animaciones de cuerpo
  (tiro, mates) revisadas de cerca con dedos; que alguien juegue y ajuste los enfriamientos.
- Petición v0.13: «más anime, uno muy feo; investiga cómo se conseguían los jugadores y las gemas en Dunk Nation y
  hazlo igualito; personajes igual que los suyos». Hecho con estructura de economía y aspecto propio (no se copian
  sus personajes). También se entregó un prompt para ChatGPT (estado del juego y qué pedirle).
- **Siguiente propuesto (tras v0.13):** más personajes para fichar (hay 6 bases CC0 y el generador de pelo de
  ROCCO sirve para más peinados), ver la ventana del premio diario en una captura, ajustar precios jugando.
- **Siguiente propuesto (antes):** lo que queda de la Entrega 4 (vestuario con más ranuras: gorra/cinta, muñequeras, rodilleras,
  como cosméticos sin pagos), después Entrega 5 (más personajes y canchas). Más variedad de caras y peinados (hay 6
  bases CC0), retocar las axilas de la camiseta y el tiro a una pierna. Que alguien juegue el capítulo 2 con las manos
  para ajustar la dificultad.
- Encargo vigente:
  - entregas 1 a 6 (ver `ROADMAP.md`);
  - criterio de «completo»: control + lógica + animación + balón + defensa + sonido + prueba;
  - catálogo en `DUNK_NATION_PARITY.md`.
- Documentos que hay que mantener en cada entrega: `WORKLOG.md`, este archivo, `ROADMAP.md`,
  `DUNK_NATION_PARITY.md`, `ASSET_MANIFEST.md`, `KNOWN_ISSUES.md` y `CHANGELOG.md`.

## Cómo trabajar (comandos que funcionan en este entorno)

| Tarea | Comando |
|---|---|
| Godot | `/home/user/tools/godot` (4.8); proyecto en `game/` |
| Comprobar scripts | `godot --headless --path game res://tools/check.tscn` |
| Pruebas completas | `godot --headless --path game res://tests/tests.tscn -- --sims=12` |
| Pruebas de una versión | añadir `--solo-v04`, `--solo-v05`, `--solo-v07`, `--solo-v09`, `--solo-v10` o `--solo-v11` (`--verbose` imprime también las que pasan, con sus números) |
| Pruebas v0.11 | `--solo-v11` (misiones, logros y capítulo 2) |
| Pruebas v0.12 | `--solo-v12` (enfriamiento, balón dibujado de bote y regates, resultados, rebote) |
| Caza de errores | `godot --headless --path game res://tools/soak.tscn -- --n=120` · `-- --monkey --n=20 [--base=100]` · `-- --monkey --visual --n=12` |
| Primeros planos | `xvfb-run … godot --path game --resolution 960x540 res://tools/closeup.tscn -- --out=DIR [--only=bote_parado,cruce,recarga] [--every=3] [--frames=DIR]` |
| Sonda de regate | `godot --headless --path game res://tools/drib_probe.tscn -- --move=cross [--run] [--cid=kai]` (balón y palmas por fotograma) |
| Revisión de manos | `bpyenv/bin/python blender/render_review.py kai --manos` |
| Capturas v0.11 (desafío 2-1 en partido) | `xvfb-run … godot --path game --resolution 1280x592 res://tools/shots_v11.tscn -- --out=DIR` |
| Capturas de MISIONES y carrera 2 | `shots_v08.tscn -- --pages=main,missions,career2,news` (1557×720) |
| Capturas y vídeo v0.10 (alley-oop por tipo, espalda, gancho, ejercicio) | `xvfb-run … godot --path game --resolution 1280x592 res://tools/shots_v10.tscn -- --out=DIR [--video] [--only=nombre] [--echo]` |
| Sonidos | `python3 tools/gen_sfx.py` (los anteriores salen idénticos; añadir los nuevos al final) |
| Capturas y vídeo de los movimientos v0.9 | `xvfb-run … godot --path game --resolution 1280x592 res://tools/shots_v09.tscn -- --out=DIR [--video]` |
| Revisión de articulaciones | `blender/render_review.py <cid> --detalle [--tag=antes]` (codos, rodillas, manos en poses) |
| Medida del balón | `godot --headless --path game res://tools/ball_track.tscn -- --out=x.json [--detail=kai,cross,R]` |
| Personajes (v0.8, anime) | `blender/fetch_vroid.sh` una vez; luego `/home/user/tools/bpyenv/bin/python blender/build_vroid.py <cid>` (1–2 min cada uno), `godot --headless --path game --import` y poner `mipmaps/generate=true` en `assets/characters/*_atlas.png.import` |
| Retratos de la portada | `xvfb-run … godot --path game res://tools/portraits.tscn` (o `-- --probe=cid:anim:t:giro:dy:dist`) |
| Capturas de la portada | `xvfb-run … godot --path game --resolution 1557x720 res://tools/shots_v08.tscn -- --out=DIR [--pages=main,chars,skills,wardrobe,train,news]` |
| Personajes antiguos (hasta v0.7) | `/home/user/tools/bpyenv/bin/python blender/build_character.py <cid>` |
| Hoja de revisión de regates | `blender/render_review.py <cid> --regates` |
| Capturas | `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x592x24" godot --path game --resolution 1280x592 res://tools/shots_v07.tscn -- --out=DIR [--video] [--solo-menu]` |
| Web | `tools/export_web.sh /home/user/tools/godot` → `build/web` |

- Los personajes se generan **en serie**: varios procesos a la vez escriben el mismo `anim_events.json`.
  Después hay que ejecutar `godot --headless --path game --import`.
- Las capturas tardan: con render por software, un fotograma equivale a un paso de física.
- Si una herramienta de Godot «se cuelga» sin imprimir nada, casi siempre es un **error de análisis del
  script**: Godot abre la escena sin script y no sale.

## Siguiente trabajo (en orden)
0. Ideas «como Dunk Nation» que aún no están, por orden: habilidades con animación propia (entrega 3: tiros
   especiales, mates variados, pases), ladder/online (necesita servidor: explicar costes antes), más canchas.
1. **Menú:** cuando la persona reenvíe la captura, comparar el flujo (qué pantallas y en qué orden) y
   acercarlo con aspecto propio. No copiar su interfaz.
2. **Resto de la entrega 2:**
   - caras y pelo de más calidad (el pelo parece un gorro en algunas vistas);
   - perfiles de movimiento por posición en las animaciones (base ágil … pívot pesado);
   - animación propia del paso atrás y de la frenada (parada y tiro).
3. Regates 9, 11, 12 y 13 del catálogo (doble crossover, cambio de ritmo, media vuelta, euro-step).
4. Revisar el caso de velocidad «por detrás → giro» de KAI (0,218 m; criterio 0,21).
5. Equilibrio: medir la distancia de los tiros tras regate (el registro `shot` no la guarda).
6. Probar en un móvil real (no se ha hecho nunca): rueda, indicador, tamaños, modelos nuevos y rendimiento.
7. Entrega 3: tiros, mates, pases y habilidades.

## Entrega
- Web v0.6: ver «Publicación» abajo.
- Commit del juego: rama `claude/court-riot-v0-1`. Los `blender/out/*.blend1` (copias de seguridad de
  Blender) no se suben.

## Publicación
- **Artefacto privado actualizado a v0.18: versión 1797543972-2ec1** (rama `claude/web` en b7c8d5e).
- Antes, v0.13: versión 1797489487-b96c (rama `claude/web` en 38ac3e6). Desde la v0.8 en cada
  actualización solo cambian `index.html` e `index.data.js` (`index.wasm` e `index.js` tienen el mismo hash).
- Web v0.7 publicada como artefacto privado: versión **1797431315-2c4f** (https://claude.ai/artifact/6XsiUyESGnd3NmvYjky5GQ). En la próxima publicación solo cambian
  `index.html` e `index.data.js` si no cambia el motor (copiarlos a `scratchpad/pub/` y llamar antes a
  `list_files`).
- Rama `claude/web` del mismo repositorio (commit e2be759).
- Juego: commit 0b5a726 y siguientes en `claude/court-riot-v0-1`.
- Prueba web del alley-oop: `scratchpad/webv/step4.js` (espera el registro `alley_window` y pulsa PASAR).
