# COURT RIOT · modo online: requisitos y costes (SOLO DOCUMENTO)

**Estado: PENDIENTE. No hay nada online activado.** No existe servidor, cuentas, emparejamiento, ranking global,
clubes ni chat. El juego no finge ninguna de esas cosas: todos los modos son contra la IA y se guardan en el
dispositivo. Este documento explica qué haría falta y cuánto podría costar, para decidir antes de gastar nada.

Los precios son **orientativos** (de memoria, no consultados hoy) y hay que comprobarlos en la web de cada
proveedor antes de contratar. No se ha contratado ni activado ningún servicio.

## 1. Qué haría falta

| Pieza | Para qué | Opción propuesta |
|---|---|---|
| Servidor de partidas | Simular el partido en un sitio de confianza (anti-trampas) y repartir el estado | Godot 4 sin pantalla (`--headless`) con el mismo `Match` que ya usan las pruebas, una sala por partido |
| Transporte | Mandar entradas y estado | WebSocket (funciona en la web y en móvil); más adelante WebRTC para menos latencia |
| Cuentas | Saber quién es quién | Invitado con identificador anónimo y, opcional, correo con enlace mágico; nada de contraseñas propias |
| Base de datos | Perfiles, inventario, historial, ranking | PostgreSQL en el mismo servidor al principio |
| Emparejamiento | Juntar jugadores de nivel parecido | Cola simple por nivel y región; con poca gente, rellenar con IA y decirlo claramente |
| Economía en el servidor | Que monedas y gemas no se puedan editar | Mover `Save.sign_char`, `claim_*` y premios al servidor; el dispositivo solo muestra |
| Moderación | Nombres ofensivos, abusos | Sin chat de texto libre: solo mensajes rápidos predefinidos; filtro de nombres |
| Legal | Datos personales, menores | Política de privacidad, RGPD (UE), edad mínima, borrar la cuenta desde el juego |

## 2. Cómo encaja con el código actual

- El partido ya es **determinista con semilla** y corre sin pantalla (`headless: true`): es lo que usan las
  pruebas, el soak y `tools/balance.tscn`. Eso es la base de un servidor autoritativo.
- Faltaría separar la **entrada** (`VInput` / `intent`) de la simulación para recibirla por red, mandar
  instantáneas del estado unas 20 veces por segundo y predecir el movimiento propio en el cliente.
- Medida de este entorno (no de un servidor real): 40 partidos de unos 229 s simulados tardan 51 s en un núcleo,
  unas **180 veces más rápido que el tiempo real**. Con red y reparto de estado, una estimación prudente sería de
  **decenas de partidos a la vez por núcleo**. **No está medido con red.**

## 3. Costes orientativos (al mes, sin IVA, comprobar antes)

| Escala | Qué | Coste aproximado |
|---|---|---|
| Pruebas con amigos (≤ 50 personas) | 1 VPS pequeño (2 vCPU, 4 GB) en Europa, con la base de datos dentro | 4-8 € |
| Pequeña comunidad (cientos) | 1 VPS mediano (4 vCPU, 8 GB) + copias de seguridad | 10-20 € |
| Crecimiento (miles a la vez) | Varios servidores de partidas + base de datos aparte + balanceo | 50-200 € o más |
| Dominio | Nombre propio para la web y la API | 10-15 € al año |
| Certificados TLS | HTTPS / WSS | 0 € (Let's Encrypt) |
| Correo para enlaces de acceso | Envío de correos | 0 € con los niveles gratuitos de varios proveedores, hasta cierto volumen |

- El tráfico suele ir incluido en los VPS europeos (varios TB al mes). Un partido de 3x3 a 20 instantáneas por
  segundo gasta del orden de pocos MB por jugador y partido (estimación, no medida).
- Si ya existe un VPS propio para otro proyecto, se podría alojar ahí al principio, compartiendo recursos.
- **Nada de esto es gratis para siempre**: cualquier servidor cuesta dinero cada mes y necesita mantenimiento
  (actualizaciones, copias, vigilancia).

## 4. Riesgos

- Trampas: sin servidor autoritativo no se puede tener ranking fiable. Por eso **no hay ranking global**.
- Latencia: el juego depende de tiempos (tiro, robo, tapón). Con más de unos 120 ms habría que ajustar ventanas.
- Comunidad vacía: con poca gente, la cola tarda; hay que decir siempre cuándo el rival es la IA.
- Tiendas: no se publica en Google Play (decisión del encargo). En iPhone, la web es la vía actual.

## 5. Orden propuesto si algún día se decide

1. Separar entrada y simulación en el código (sin servidor todavía) y probar dos clientes en la misma máquina.
2. Servidor de pruebas en un VPS pequeño, solo con salas privadas por código (sin emparejamiento).
3. Cuentas de invitado y economía en el servidor.
4. Emparejamiento simple y, solo con servidor autoritativo, clasificación.

Cada paso con su coste explicado antes y **con el visto bueno de la persona dueña del proyecto**.
