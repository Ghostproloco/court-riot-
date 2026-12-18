# Economía (v0.13, revisada en la v0.17)

Datos: `game/data/economy.json`. Lógica: `game/scripts/core/save_game.gd` (secciones «v0.13» y «v0.17») y, para
las gemas de misiones y logros, `game/scripts/progress/quests.gd`. Interfaz: FICHAR (STREET RECRUITMENT),
INVENTARIO, TIENDA, PROGRESIÓN y VESTUARIO en `game/scripts/ui/menu.gd`; premios del partido en
`game/scripts/ui/hud.gd` → `show_results`. Pruebas: `game/tests/tests_v13.gd` y `game/tests/tests_v17.gd`
(`-- --solo-v17`).

**Es completamente gratuita y local.** Vive en el guardado del dispositivo. **No hay compras con dinero real, ni
pagos, ni servicios de pago.** Monedas y gemas solo se ganan jugando. **No es imposible de manipular:** el guardado
es un JSON en el dispositivo y quien lo edite puede cambiar lo que quiera. Como no hay partidas contra personas ni
clasificaciones, eso no afecta a nadie más.

## Números (v0.17)

| Qué | Valor |
|---|---|
| Inicio (partida nueva) | **2.000 monedas, 100 gemas**, 2 bebidas pequeñas, 1 balón de entrenamiento, solo KAI |
| Partida de antes | Conserva todo. Los grados pasan a estrellas: C → 1, B → 2, A → 3, S → 4 (esquema 5 → 6) |
| Premio por partido (monedas / gemas / XP) | 1x1: victoria 100 / 2 / 80, derrota 50 / 1 / 40 · 2x2: 150 / 3 / 120 y 75 / 1 / 60 · 3x3: 200 / 4 / 160 y 100 / 2 / 80 |
| MVP | +40 monedas, +1 gema, +30 XP |
| Primera victoria del día | +300 monedas, +15 gemas, +200 XP (una vez por día del dispositivo) |
| Bonificación de cuenta | +5 % de monedas por nivel desde el 2 (máx. +25 %). Solo monedas |
| XP del personaje usado | La misma XP que la cuenta |
| Otras gemas | Nivel de cuenta +10 · misión del día +3 · logro +5 / +10 / +20 · desafío de carrera la 1.ª vez +15 · premio diario +10 (día 3) y +30 (día 7) |
| Cambio | 10 gemas → 500 monedas (no hay cambio al revés) |

Cada partido se liquida **una sola vez** con su identificador (`Save.grant(match_id, …)`): volver a ver los
resultados no paga dos veces.

## STREET RECRUITMENT (fichajes)

| Categoría | Precio directo | Personajes |
|---|---|---|
| STREET | 150 gemas o 4.000 monedas | KAI (de inicio), NOVA |
| PRO | 300 gemas o 8.000 monedas | GHOST, BRICK, ROCCO |
| ELITE | 500 gemas | VEX, MIRA |
| ICON | 750 gemas | ninguno todavía |
| SECRET | solo con desafíos | ninguno todavía |

- Los precios en gemas son los del encargo. La opción en monedas para STREET y PRO es propia, para que se pueda
  fichar sin depender solo de las gemas.
- Fichaje directo: **confirmación** antes de cobrar y **regalo de bienvenida** (1 bebida pequeña y 1 balón).
- **PROBAR GRATIS:** entrenamiento libre con el personaje, sin ficharlo y sin premios. Al salir vuelves a FICHAR.
- **Presentación del fichaje** (se puede SALTAR):
  1. la posición;
  2. silueta negra con la luz del color de la categoría;
  3. el nombre letra a letra;
  4. la pose de celebración y el sonido;
  5. «¡FICHADO!» y CONTINUAR.

### Fichaje sorpresa
- 100 gemas. Nunca dinero real.
- Solo puede dar personajes **STREET o PRO que no tienes**: nunca un duplicado.
- **Probabilidades a la vista** antes de pagar. Cada categoría pesa (STREET 60, PRO 40) y se reparte entre los
  personajes que quedan. Con todos sin fichar sale: NOVA 33,3 %, y GHOST, BRICK y ROCCO 22,2 % cada uno.
- Confirmación antes de cobrar. Sin animaciones de «casi»: se paga, sale uno y se presenta igual que un fichaje
  directo.
- **No penaliza al que ficha directo:** el directo deja elegir y trae el regalo de bienvenida. La sorpresa es más
  barata a cambio de no elegir y sin regalo.
- Se desactiva sola si no queda nadie elegible, y por configuración con `recruit.surprise.enabled = false`.

### ICON y SECRET (v0.24)
- **ICON**: 750 gemas, sin opción de monedas. Primer ICON: **ZURI** (alero, «Sangre fría»).
- **SECRET**: **no se compra**. Se consigue al cumplir todos sus retos (`economy.json → recruit.secret`). Los
  contadores son de toda la partida guardada (`Save.data.stats`) o desafíos del STORY MODE superados. Cuando
  están todos, el botón CONSEGUIR lo desbloquea gratis y da el regalo de bienvenida
  (`Save.claim_secret`). Primer SECRET: **OMEN** (escolta, «Manos de sombra»), con 4 retos: 30 robos, 5 rivales
  con los tobillos rotos (grado 3), 3 victorias ajustadas en el último momento y 16 desafíos de la historia.
- Se puede **PROBAR GRATIS** a los dos antes de tenerlos.

## Estrellas (sustituyen a los grados)

| Estrellas | Nivel máximo | Ascender a la siguiente | Suma a todos los atributos |
|---|---|---|---|
| ★ | 10 | 1.500 monedas (con nivel 10) | +0 |
| ★★ | 15 | 3.500 monedas (con nivel 15) | +2 |
| ★★★ | 20 | 7.000 monedas (con nivel 20) | +4 |
| ★★★★ | 25 | 12.000 monedas (con nivel 25) | +6 |
| ★★★★★ | 30 | — | +8 |

- El nivel del personaje tampoco pasa del **nivel de cuenta**. La XP de más se guarda y sube en cuanto se abre el
  tope (al subir la cuenta o al ascender).
- **Límite de progresión:** estrellas y talentos juntos suman como mucho el **12 % del atributo base**, redondeado
  hacia abajo, y nunca por encima de 99. Ejemplos: base 50 → +6; base 90 → +9. Así la ventaja máxima queda entre el
  10 y el 12 % que pide el encargo. La IA no tiene ni estrellas ni talentos.
- XP por nivel de personaje: 300 + 100·(n−1). Del 1 al 30 hacen falta unos 49.000 XP.

## Objetos (INVENTARIO)

| Objeto | Rareza | Efecto | Tienda |
|---|---|---|---|
| Bebida pequeña | común | +250 XP de personaje | 200 monedas o 4 gemas |
| Bebida grande | rara | +1.000 XP de personaje | 750 monedas o 15 gemas |
| Balón de entrenamiento | común | +500 XP para una habilidad equipada | 400 monedas o 8 gemas |
| Manual táctico | rara | +1.000 XP para una habilidad equipada | 800 monedas o 16 gemas |

- XP de habilidad: 1.000 para el nivel 2 y 2.000 para el 3 (máximo). Sigue existiendo la mejora con monedas (150 y
  300).
- INVENTARIO: cantidad, rareza, descripción e icono de cada objeto.
  - Se elige el personaje y, para balones y manuales, la habilidad equipada.
  - USAR 1, o USAR N («lo que sirve»: solo los necesarios para llegar al tope).
  - Siempre pide confirmación. El progreso se ve al momento.
- **Nunca se gasta un objeto que no sirve:** al llegar al tope se para. Las cantidades no pueden ser negativas
  (el guardado lo corrige al cargar).
- Los precios en gemas son propios; el encargo solo daba los de monedas.

## VESTUARIO (probador)
- El personaje lleva puesta la prenda elegida **antes de comprarla**; aparece «PROBANDO: … aún no es tuya».
- El modelo gira solo, o se gira arrastrando el dedo o con ‹ GIRAR / GIRAR ›.
- ACERCAR enseña el torso y la cabeza de cerca.
- Desde la v0.17 VEX y MIRA también tienen sus 8 prendas.

## RIOT PASS gratuito (v0.22)
- Datos en `game/data/economy.json` → `riot_pass`: temporada 1 «ASFALTO», 30 niveles de 350 XP (10.500 XP en total).
- La XP del pase es la **misma XP de cuenta** de los partidos, desafíos, ejercicios y misiones (`Save.add_xp` suma
  a las dos). No hay XP propia que comprar ni misiones exclusivas.
- Premios: monedas (200-2.000), gemas (5-40), objetos de la bolsa y 3 celebraciones (nivel 5 Bíceps, 15
  Silencio, 25 Corazón; también se pueden comprar con monedas en HABILIDADES: 1.200, 1.500 y 1.800).
- Cada nivel se entrega con la clave `pass:1:N` (`Save.grant`): una sola vez aunque se borre la lista de recogidos.
- **No hay pase de pago, ni gemas por dinero, ni temporada en línea.** Es local, como todo lo demás.

## Ritmo aproximado (sin probar con personas)
- Una victoria 3x3 da 200 monedas y 4 gemas; la primera del día suma 300 monedas y 15 gemas.
- Con 3 misiones y el premio diario, unas 40–60 gemas al día jugando 5–6 partidos.
- Una STREET (150 gemas) lleva unos 3 días.
- Una ELITE (500 gemas) lleva una o dos semanas.
- Con monedas, una PRO (8.000) son unos 30–40 partidos.

Son números propios y se pueden cambiar en `economy.json`; no se han probado con jugadores reales.

## Qué se tomó de Dunk Nation 3X3 (v0.13)
Solo la estructura, sacada de los resúmenes del buscador; ver el historial de este archivo en la v0.13:
- fichar por posición con monedas o gemas;
- el nivel de personaje limitado por el nivel de equipo;
- bebidas de XP;
- premio por entrar.

Los nombres, números, pantallas y presentaciones son propios. No hay nada de pago: tarjeta mensual, VIP y compras de
gemas **no** existen. Tampoco hay clasificatorias, clubes ni emparejamiento, porque necesitarían servidor.
