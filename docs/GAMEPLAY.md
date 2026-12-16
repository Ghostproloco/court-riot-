# Jugabilidad de COURT RIOT: reglas, tiro, defensa e IA

Todo esto está en el código (`game/scripts/match/match.gd`, `rules.gd`, `player/player.gd`, `ai/team_ai.gd`).
Si cambias un número allí, actualízalo aquí.

## Reglas de la casa (no son el reglamento oficial de 3x3)

- Canasta desde dentro del arco: **2 puntos**. Desde fuera (más de 6,75 m del aro, o en la esquina a 6,6 m
  o más del centro): **3 puntos**.
- Gana quien llega a **21** (configurable: 11, 15 o 21). Si se acaba el tiempo (**3 min**, configurable:
  2, 3 o 5), gana quien vaya por delante. Con empate hay **prórroga**: gana la siguiente canasta.
- El reloj de partido solo corre con el balón vivo.
- **Reloj de posesión de 12 s.** Se para con el balón en el aire tras un tiro. Si el balón toca el aro, se
  reinicia para quien lo recupere. Al llegar a 0, el balón pasa al rival.
- **Sacar el balón:** tras un robo o un rebote defensivo, el equipo debe llevar el balón fuera del arco antes
  de anotar. Una canasta sin sacar **no vale** y la posesión cambia. El rebote ofensivo no obliga a sacar.
- Tras cada canasta el rival hace **check ball** en lo alto de la zona (8,3 m del aro).
- **Fuera de banda:** posesión para el equipo que no tocó el balón el último.
- **Interferencia:** tocar un tiro que ya baja hacia el aro, encima del aro, concede la canasta.

## El balón: una sola autoridad

`Ball` (`scripts/ball/ball.gd`) tiene un estado explícito: `HELD` (alguien lo tiene), `PASS`, `SHOT`, `LOOSE`
o `DEAD`. Solo `Ball.give()` asigna poseedor; los jugadores nunca se lo quedan por su cuenta. Las pruebas
comprueban en cada paso que nunca hay dos poseedores ni un `HELD` sin poseedor.

- Física a 60 Hz con 4 subpasos: gravedad, choque con el aro (como toro), con el tablero y el poste (cajas),
  frenado al pasar por la red y botes en el suelo.
- La **canasta** se cuenta cuando el centro del balón cruza el plano del aro **de arriba abajo**, dentro del
  aro, y solo **una vez por tiro**.
- Lo que se dibuja (el balón en la mano durante el bote) es solo visual: la lógica no depende de ello.

## Modelo de tiro

Al pulsar TIRAR empieza el salto; **el balón sale al soltar el botón**. El momento ideal es el evento de
soltar de la animación (`release`, fotograma 16 de 30 fps = 0,533 s).

`timing = momento de soltar − release` (negativo = pronto, positivo = tarde).

| Timing | Calificación | Multiplicador |
|---|---|---|
| \|t\| ≤ 0,035 s (NOVA: 0,050 s) | **PERFECTO** | × 1,35 |
| \|t\| ≤ 0,09 s | BIEN | × 1,0 |
| \|t\| ≤ 0,18 s | PRONTO / TARDE | × 0,6 |
| \|t\| > 0,18 s | PRONTO / TARDE | × 0,3 |

Si no sueltas, el tiro sale solo 0,24 s después de `release` (tarde).

**Probabilidad base** según la distancia `d` al aro y los atributos (0..1):

- Cerca (d < 2,2 m): `0,52 + 0,36·bandeja`
- Media distancia: `0,27 + 0,43·media − 0,018·(d − 2,2)`
- Triple: `0,16 + 0,42·triple − 0,06·max(0, d − 7,4)`
- Bandeja y mate no tienen timing: `0,58 + 0,34·bandeja`.

**Probabilidad final** = base × timing × (1 − 0,55·presión) × cansancio × equilibrio × especialidad.

- **Presión** (0..1): el defensor más molesto según distancia (empieza a 1,9 m), si está delante entre tú y
  el aro, si está saltando (×1,35) y si es más alto.
- **Cansancio:** `0,85 + 0,15·energía` (la energía baja al esprintar).
- **Equilibrio:** × 0,85 si tiras corriendo a más de 3 m/s.
- **Especialidad:** NOVA × 1,08 en triples con poca presión; ROCCO × 1,06 cerca del aro.
- **Reglas fijas:** PERFECTO con presión < 0,35 entra siempre. Con presión ≥ 0,85 el máximo es 35 %.
  El resultado se limita a 2 %–97 %.

**Aleatoriedad reproducible:** todas las tiradas usan un generador xorshift32 (`scripts/core/rng.gd`) con la
semilla del partido. Misma semilla y mismas entradas = mismo partido (lo comprueba una prueba).

Si el tiro falla, el balón se lanza **contra el hierro** (un punto del aro) para que rebote de verdad.

**Bandeja o mate:** si pulsas TIRAR a menos de 3,4 m y vas hacia el aro (o a menos de 2,2 m), es bandeja o mate.
Hay mate si `mate ≥ 0,6` (a menos de 3,3 m), o si `mate ≥ 0,45` yendo en sprint con el camino libre (a menos
de 2,6 m). El mate se cuelga del aro y puede taponarse si un defensor ya está en el aire al lado.

## Defensa: nada es automático

- **Robo** (botón de acción en defensa): ventana de la animación (fotogramas 4–9). Tienes que estar a menos de
  1,45 m y de cara. Probabilidad `0,16 + 0,32·robo − 0,24·manejo` (+0,12 si la mano del bote está a tu lado,
  −0,05 si no; +0,1 si el rival está tirando o pasando; −0,1 durante un cambio de mano), entre 3 % y 60 %.
  Si fallas, te quedas un momento sin poder hacer nada.
- **Tapón** (TIRAR en defensa): saltas; la ventana va de los fotogramas 8 a 16. Solo tapona si tu mano llega
  a menos de 0,6 m del balón en los 0,35 s después de soltar. Probabilidad
  `(0,12 + 0,38·tapón + 0,4·(tu altura − la suya)) × (0,4 + 0,6·cercanía)`, entre 3 % y 65 %.
  A una bandeja o un mate se le puede taponar antes de que suelte el balón (entre 3 % y 60 %).
- **Intercepción de pase:** se decide al lanzar el pase según la línea del pase y la posición de los
  defensores. KAI pasa con un 25 % menos de riesgo.
- **Cambio de mano** (acción con balón): un defensor pegado puede perder el paso (0,45 s).
- **Rebote:** gana quien llega con la mano al balón; el salto de rebote da más alcance según el atributo.

## IA

La IA usa exactamente las mismas entradas que el jugador humano (`Intent`): no se teletransporta, no sabe si un
tiro va a entrar y no tiene ventajas físicas.

- **Defensa:** asigna marcas buscando la permutación de menor coste (prefiere el mismo puesto), se coloca
  entre su par y el aro, se hunde según lo lejos que esté el balón y ayuda si un rival supera a su defensor.
  Antes de cada tiro decide una sola vez si salta a taponar y cuándo, con error.
- **Ataque:** el poseedor decide entre sacar el balón, penetrar, tirar, pasar, cambio de mano, amague o
  esperar. Los demás ocupan puestos según su rol (KAI arriba, NOVA en esquinas y alas, ROCCO en el poste),
  hacen cortes y piden el balón.
- **Rebote:** bloquea al rival, persigue el balón con una predicción sencilla y salta.

**Dificultad:**

| | Fácil | Normal | Difícil |
|---|---|---|---|
| Tiempo de reacción | 0,45 s | 0,28 s | 0,17 s |
| Error al soltar el tiro (desviación) | 0,10 s | 0,07 s | 0,045 s |
| Frecuencia de robos | baja | media | alta |
| Ayudas defensivas | no | sí | sí |
| Salta a taponar | 35 % | 55 % | 70 % |

Referencia de las simulaciones IA contra IA (6 partidos, v0.1): unos 28 puntos por partido entre los dos
equipos y alrededor de 60 % de acierto. Es una medida de equilibrio, no un objetivo cerrado.
