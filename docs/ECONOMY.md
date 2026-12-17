# Economía (v0.13)

Datos: `game/data/economy.json`. Lógica: `game/scripts/core/save_game.gd` (sección «v0.13») y, para las gemas de
misiones y logros, `game/scripts/progress/quests.gd`. Interfaz: FICHAR, TIENDA y PROGRESIÓN en
`game/scripts/ui/menu.gd`. Pruebas: `game/tests/tests_v13.gd` (`-- --solo-v13`).

**Todo es local**: vive en el guardado del dispositivo y se puede manipular. **No hay compras con dinero real ni
servicios de pago.** Las gemas solo se ganan jugando.

## Qué se ha tomado de Dunk Nation 3X3 (estructura) y qué es propio (números)

Investigado el 2026-12-17 con el buscador. Las páginas (dn3x3.com, levelwinner.com, touchtapplay.com,
gamezebo.com) **no se pueden abrir** desde este entorno (el DNS está bloqueado). Por eso solo se usan los resúmenes
del buscador, y las guías son de 2017–2019.

| De la referencia (resumen de buscador) | En COURT RIOT |
|---|---|
| Dos monedas: **gemas** (de logros, o comprándolas) y **oro** (de eventos diarios, o cambiando gemas) | Gemas y monedas. Las gemas salen **solo jugando**: logros, misiones, carrera, premio diario y subir de nivel. Sin compras |
| Menú **Sign**: eliges posición (PF, C, SF, PG, SG) y fichas con oro o gemas; «cuestan mucho» | **FICHAR**: KAI de inicio; NOVA 2.000 monedas u 80 gemas; GHOST, BRICK y ROCCO 3.500 monedas o 120 gemas |
| Cofres o regalos al fichar | Regalo al fichar: 1 bebida pequeña y 1 balón de entrenamiento |
| El nivel de un personaje no puede pasar del **nivel de equipo** | El nivel de personaje no pasa del **nivel de cuenta**; la XP de más se guarda |
| **Bebida** que sube de nivel al momento; pociones de XP pequeñas y medianas | Bebida pequeña (+150 XP) y grande (+500 XP) |
| En el nivel 10, **entrenar** sube la letra (grado) y los atributos base | **Grado** C→B→A→S con balones de entrenamiento y monedas. Necesita los niveles 4, 7 y 10. Suma +1, +2 y +4 a todos los atributos (máx. 99) |
| «Training Balls» como premio de eventos | Balones de entrenamiento: tienda, premio diario y regalo al fichar |
| Habilidades en la tienda con oro o gemas | Sin cambios: las habilidades se compran con monedas (ya existía) |
| Premios por entrar y eventos | Premio diario en un ciclo de 7 días; no se pierde el paso si un día no entras |
| Tarjeta mensual, gastar gemas, VIP | **No**: son pagos con dinero real |
| Clasificatoria con premios | **No**: necesita servidor (no se finge con bots) |

## Números

| Qué | Valor |
|---|---|
| Inicio (partida nueva) | 500 monedas, 100 gemas, 2 bebidas pequeñas, 1 balón, solo KAI |
| Partida de antes (esquema 3) | Conserva a los 5 personajes, las monedas y todo lo demás, y recibe lo de inicio (100 gemas, bebidas y balón) |
| Gemas | Nivel de cuenta: +10 · misión del día: +3 · logro: +5, +10 o +20 según el nivel · desafío de carrera la primera vez: +15 · premio diario: +10 (día 3) y +30 (día 7) |
| Tienda | Bebida pequeña: 400 monedas u 8 gemas · bebida grande: 1.200 monedas o 22 gemas · balón: 600 monedas o 12 gemas |
| Cambio | 10 gemas → 500 monedas (no hay cambio al revés) |
| Grado B / A / S | Nivel 4 / 7 / 10 · 3 / 6 / 10 balones · 1.000 / 2.500 / 5.000 monedas · +1 / +2 / +4 a todo |

Ritmo aproximado (sin probar con personas): con 3 misiones al día y el premio diario salen unas 25–35 gemas al día,
más 15 por cada desafío de carrera. Un fichaje de 120 gemas lleva unos 3–5 días; con monedas, unos 15–25 partidos.

## Equilibrio
- El grado y los talentos se suman y nunca dejan un atributo por encima de 99. La IA no tiene ni grado ni talentos.
- Un jugador de grado S tiene +4 en todo: es una ventaja real en el partido contra la IA. No hay partidas contra
  personas, así que no afecta a nadie más.
