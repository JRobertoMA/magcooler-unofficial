# Protocolo BLE — Black Shark MagCooler 6Pro (BR62)

Documentado de forma independiente, con fines de interoperabilidad, observando el tráfico BLE entre la app oficial (Shark Arsenal 5.6.3) y el cooler mediante el registro HCI de Android, y probando cada comando contra el dispositivo.

Para decodificar un registro propio: `python3 -I tools/parse_btsnoop.py bugreport.zip [--hb]` (acepta un bugreport de Android o un archivo `btsnoop_hci.log`).

Marcas: 🟢 confirmado en el tráfico capturado · ✅ documentado, sin confirmar en captura · ⚠️ inferido / sin verificar.

## GATT

| Rol | UUID |
|---|---|
| Servicio principal 🟢 | `0000F530-1212-EFDE-1523-785FEABCD123` |
| Notificación (respuestas) 🟢 | `0000F531-1212-EFDE-1523-785FEABCD123` |
| Escritura (comandos, *write without response*) 🟢 | `0000F532-1212-EFDE-1523-785FEABCD123` |
| Tercera característica (sin uso visto) | `0000F534-1212-EFDE-1523-785FEABCD123` |
| Device Information / PnP ID | servicio `180a`, característica `2a50` |
| OTA (JieLi) | servicio `ae00`, `ae01` (in), `ae02` (out) |

Nombre anunciado: `Black Shark MagCooler 6Pro` (también `…6pro`, y variantes “Skirk Heat Dissipator”).
La app hace `createBond()` tras leer la versión de firmware.

## Trama

```
A5 LEN CMD [payload…] CS
```
- `A5` cabecera fija (también en las respuestas) 🟢
- `LEN` = longitud total de la trama **incluido** el checksum 🟢
- `CS` = suma de todos los bytes anteriores `& 0xFF` 🟢

Ej.: leer luz → `A5 04 11 BA`.

## Comandos (app → cooler)

| Cmd | Trama (sin CS) | Significado |
|---|---|---|
| `01` | `A5 04 01` | Leer versión firmware 🟢 |
| `02` | `A5 04 02` | Leer modelo/variante (estándar / Genshin / Fanren); el del usuario responde `"01"` 🟢 |
| `05` | `A5 04 05` | Heartbeat: temperaturas, RPM, potencia, voltaje 🟢 |
| `06` | `A5 05 06 m` | Modo escritorio (TEC apagado, luz+ventilador): `1`=on, `0`=off 🟢 |
| `07` | `A5 04 07` | Leer modo escritorio 🟢 |
| `08` | `A5 05 08 n` | Apagado programado en pasos de **30 min**: `1`=30 min, `2`=1 h, `4`=2 h, `6`=3 h, `0`=desactivar 🟢. `25` (12 h 30, el tope «Custom» de la app) es **rechazado**; máx. aceptado ≤ 24 ⚠️ |
| `09` | `A5 04 09` | Leer apagado programado 🟢 |
| `10` | `A5 05 10 m` | Modo de luz: `0` estándar, `1` temperatura, `2` PixelCanvas, `3` apagado 🟢. Apagar = `10 03`; la app oficial enciende con `10 00` |
| `11` | `A5 04 11` | Leer modo de luz 🟢 |
| `12` | ver abajo | Parámetros de luz (estándar / temperatura / PixelCanvas). Estándar y temperatura **también cambian el modo de luz** 🟢 |
| `14` | `A5 05 14 m` | Leer parámetros de luz del modo `m` (`00`, `01`, `02`) 🟢 |
| `31` | `A5 04 31` | Leer estado TEC 🟢 |
| `40` | `A5 06 40 modo nivel` | Modo de trabajo 🟢 |
| `41` | `A5 04 41` | Leer modo de trabajo 🟢 |
| `42` | `A5 05 42 v` | Protección baja temperatura: `1` on / `0` off 🟢 |
| `43` | `A5 04 43` | Leer protección baja temperatura 🟢 |
| `44` | `A5 05 44 t` | Temperatura mínima del TEC («Min TEC Temp Control», int8 °C), rango UI **−25…0** 🟢. Al activar la protección la app envía `42 01` y luego `44` |
| `45` | `A5 04 45` | Leer umbral 🟢 |
| `C0…CA` | | Pantalla redonda del cooler: ver «Pantalla» más abajo 🟢 |

### Secuencia de conexión de la app oficial 🟢
`02` → `07` → `41` → `11` → `C1` → `CA` → `C3` → `C5` → `14 02` (respuesta PixelCanvas de 60 bytes) →
`14 01` → `14 00` → `43` → `45` → `09` → `31` → `01`; después, heartbeat `05` cada **2 s**.

### Modo de trabajo (`40`) 🟢
| modo | nombre | trama |
|---|---|---|
| 0 | Overclock | `A5 06 40 00 00 EB` |
| 1 | Smart | `A5 06 40 01 00 EC` |
| 2 | Silent | `A5 06 40 02 00 ED` |
| 3 | Custom → `nivel` 0…4 (la UI muestra 1…5) | `A5 06 40 03 00 EE` … `A5 06 40 03 04 F2` |

En los modos 0–2 la app envía `nivel = 0`. La respuesta a `41` conserva el último nivel Custom.

**Límite por cargador**: la app oficial no permite Custom 5 (`nivel 4`) si el byte de voltaje del heartbeat (`d[8]`) es menor que 15 («Max Power Mode: Requires minimum power threshold»).

**Comportamiento con cargadores (prueba del 2026-12-06)**:

| `d[8]` | Fuente | Potencia | Modos |
|---|---|---|---|
| 15 | USB-PD 15 V | hasta 34 W | todos (Custom 5 ≈ 34 W / 5900 rpm) |
| 12 | USB-PD 12 V (powerbank + cable bueno) | 25 W en Custom 4 | Custom 4 se mantiene |
| 0 | sin USB-PD (cargador sin PD o cable que no negocia) | 7 W | solo Silencioso |

- Con `0 V` el cooler arranca en el modo guardado y unos 8 s después se pasa solo a Silencioso, avisando con `A5 06 41 02 00` sin que se le pregunte. A partir de ahí rechaza OC, Smart y Custom con `A5 05 40 01` y solo acepta Silencioso.
- El modo guardado no cambia: al volver a un cargador PD, el cooler recupera el modo anterior él solo.
- Al desconectar la alimentación el cooler se apaga; la reconexión BLE tarda unos 35 s.
- Un mismo cargador puede dar 0 V o 12–15 V según el cable.

### Luz estándar (`12`, sub-tipo `00`) — 16 bytes 🟢
```
A5 10 12 00 efecto velLo velHi brillo modoColor R1 G1 B1 R2 G2 B2 CS
```
- `brillo` 20 / 40 / 60 / 80 / 100 (5 pasos de la UI).
- `velocidad` u16 LE en ms; la UI tiene 3 pasos (lenta / media / rápida).
- `modoColor` (byte 8):

| valor | UI | colores enviados |
|---|---|---|
| `00` | (paleta propia del efecto) | ninguno (todo a cero) |
| `01` | Solid | R1 G1 B1 |
| `02` | Duo-Tone | R1 G1 B1 R2 G2 B2 |
| `10` | Dynamic | ninguno |

Efectos (lista *Mode* de la app):

| id | nombre | velocidades lenta/media/rápida (ms) | modos de color |
|---|---|---|---|
| 1–5 | Rainbow Wave — un id por cada una de las 5 paletas «Color 1…5» | id 1: 1800/900/360 · ids 2-5: 1600/800/480 | `00` |
| 6 | Rotating Colors | 7200/3600/900 | `00` |
| 7 | Blink Pulse | 1280/650/400 | Solid / Duo-Tone / Dynamic |
| 8 | Steady Glow | estático, la app envía `vel = 255` | Solid |
| 9 | Breathe Sync | 3000/1500/500 | Solid / Duo-Tone / Dynamic |
| 10 | Chase | 750/500/250 | Duo-Tone (por defecto rojo/azul) |
| 11 | Refresh | 1500/1000/500 | `00` |
| 12 | Buffer | 2000/1500/1000 | `00` |

El id `0` es rechazado (ACK con estado `1`). Con color blanco puro (`FF FF FF`) Blink Pulse y Breathe Sync no encienden los LED; la barra Warm→Cool de la app oficial nunca produce blanco.

**Restore to Default**: `A5 10 12 00 01 A0 0F 50 00 00 00 00 00 00 00 C7`
(Rainbow Wave paleta 1, vel 4000, brillo 80).

### PixelCanvas (`12`, sub-tipo `02`) — 60 bytes por fotograma 🟢
```
A5 3C 12 02 total índice C8 00 00 00 28 R G B ×16 CS
```
- «Apply» envía `total` fotogramas (`0F` = 15 en la configuración por defecto), índice 0…14, cada uno con
  los 16 LED del anillo. La app oficial manda cada fotograma **dos veces**; el cooler confirma cada uno.
- Byte 10 = **brillo del fotograma** (20/40/60/80/100; la animación de fábrica usa 40) 🟢.
- LED: el **0 es el de abajo** y siguen **en sentido horario** (el 8 es el de arriba, el 9 el siguiente a la derecha) 🟢.
- `C8 00 00 00` iguales siempre (¿200 ms por fotograma?) ⚠️; el editor oficial no tiene control de velocidad.
- Tras el Apply la app oficial no envía `10 02` y el `11` siguiente responde modo `1`, aunque la animación se ve.
  `10 02` sí es aceptado (ACK 0) por el cooler.
- Ejemplo (editor oficial, 2 fotogramas): `A5 3C 12 02 02 00 C8 00 00 00 64 [LED 8 = FF 00 00] … 22`.
- `14 02` y el evento `13 02` devuelven el fotograma 0 con este mismo layout.

### Luz por temperatura (`12`, sub-tipo `01`) — 18 bytes 🟢
```
A5 12 12 01 02 tBaja tAlta 03 R1 G1 B1 R2 G2 B2 R3 G3 B3 CS
```
- `tBaja`/`tAlta` int8 con signo; la UI permite −25…10 °C. Color 1 por debajo de `tBaja`,
  color 2 entre ambos, color 3 por encima.
- Seleccionar la pestaña Temperature en la app solo envía esta trama (ningún `10`).
- Valores de fábrica: `A5 12 12 01 02 F6 00 03 35 6B FF FF 99 00 FF 00 1B 16` (−10 °C, 0 °C, azul/naranja/rojo).

## Respuestas (cooler → app, por notificación en F531)

Todas empiezan por `A5`; `data[2]` = comando.

**ACK de los comandos «set»** (`06 08 10 12 40 42 44`): `A5 05 CMD estado CS`, `estado` 0 = aceptado,
1 = rechazado 🟢.

| Cmd | Contenido |
|---|---|
| `05` | `A5 0A 05 frío caliente rpmLo rpmHi W V CS` 🟢 — `d[3]` lado frío (int8 °C), `d[4]` lado caliente, RPM u16 LE, `d[7]` potencia en W (25 W en OC), `d[8]` voltaje de la fuente (15). Ej.: `A5 0A 05 17 1E C4 0E 19 0F E3` = 23 °C / 30 °C / 3780 rpm / 25 W / 15 V |
| `07` | `d[3]`: `1` escritorio on 🟢 |
| `09` | `A5 05 09 n CS`: **un solo byte**, pasos de 30 min (`0` = desactivado) 🟢 |
| `11` | `d[3]` modo de luz. También llega **espontáneo** al apagar las luces con el botón (`A5 05 11 03`) 🟢 |
| `13` | Evento del botón físico: modo de luz nuevo **con sus parámetros completos** (layout de `12`: 16 B estándar, 18 B temperatura, 60 B PixelCanvas) 🟢 |
| `14` | parámetros de luz (mismo layout que `12` a partir de `d[3]`) 🟢 |
| `41` | `d[3]` modo · `d[4]` nivel. También llega **espontáneo** al cambiar el modo con el botón 🟢 |
| `43` | `d[3]` protección on/off 🟢 |
| `45` | `d[3]` temperatura mínima (int8; −25 = valor por defecto) 🟢 |

## Protección (pantalla «Protection» de la app oficial)

- **High Temp Protection**: «Locked Feature», no configurable. Texto: *Auto-shutdown: TEC >70 °C* (lo hace el firmware).
- **Low Temp Protection**: interruptor (`42`) + «Min TEC Temp Control» de −25° a 0° (`44`).
- **Auto-Shutdown**: `08`/`09`.

## Botón físico (captura parcial, 2026-12-06 20:57–21:02)

El cooler notifica sin que se le pregunte: `41` al cambiar el modo de trabajo y `13`/`11` al cambiar
la luz (p. ej. Temperatura → PixelCanvas → Apagado → Estándar). Asignación fija (Key Settings, sin opciones): **un toque** = OC → Smart → Silent → Custom; **doble toque** = Standard → Temperature → PixelCanvas → apagado.

## Heartbeat en reposo (bloque F)

Lado frío 3–6 °C, lado caliente 41–48 °C, 3060–3360 rpm, potencia 9–15 W, voltaje siempre 15.

## Pantalla (Lab Features › Saver) 🟢

| Cmd | Trama | Significado |
|---|---|---|
| `C0` | `A5 06 C0 pantalla ss` | `pantalla` 1/0 = encendida/apagada; `ss` = «Saver Settings», que muestra los datos activados en `C9` (siempre `01` visto) ⚠️ |
| `C1` | `A5 04 C1` → `A5 06 C1 pantalla ss` | Leer |
| `C2` | `A5 05 C2 id` | Fondo: `0…4` animaciones 1-5, `5…9` imágenes 1-5, `0A` imagen personalizada |
| `C3` | `A5 04 C3` → `A5 05 C3 id` | Leer fondo |
| `C4` | `A5 0A C4 id tamaño(u24 LE) id+3 00` | Cabecera antes de subir la imagen personalizada. `id` es el número que la app oficial da a cada imagen (vistos `0B` y `15`); tamaño `00 C8 00` = 51 200 B. No se sabe para qué sirve `id+3` ⚠️ |
| `C5` | `A5 04 C5` → `A5 0A C5 0B 00 C8 00 0E 01` | Leer info de la imagen personalizada (último byte 1 = hay imagen ⚠️) |
| `C6` | `A4 LEN C6 índice marca datos CS` | Subida de la imagen: 206 paquetes de ≤ 249 B, `índice` de 206 a 1, `marca` `80` solo en el primero; el cooler confirma cada uno con `A5 05 C6 00`. Imagen **160×160 RGB565 little-endian** (51 200 B) |
| `C9` | `A5 08 C9 n p1 p2 p3` | Datos que rota la pantalla, en orden: `1` Cooler, `2` Rotary, `3` Power (`n` = cuántos, huecos a `00`) |
| `CA` | `A5 04 CA` → `A5 08 CA n p1 p2 p3` | Leer |

La imagen personalizada de la app oficial es su logo recoloreado con la barra Warm→Cool; tras subirla envía `C2 0A`.
Los GIF los convierte en un PNG de 160×160 y envía un solo fotograma (comprobado el 2026-12-28); no se conoce ningún comando para subir animaciones.

## Pendiente

- Significado de `C8 00 00 00` en PixelCanvas.
- Tope real del apagado programado (¿24 = 12 h?). La ruleta Custom de la app oficial solo ofrece minutos 0 y 30.
- Byte 2 de `C0` (¿salvapantallas?) y el campo `id+3` de `C4`.

## Observado en la interfaz de Shark Arsenal

- Pantalla principal: *Cold Temp*, *Hot Temp*, *Fan RPM*, *Power* (W). Gráfica: eje Y −30…10 °C, eje X 0…60 s.
- Tarjetas: LED Settings, Power Config, Key Settings (*Performance & Led*), Lab Features (*Saver*).
- LED › PixelCanvas: lista de configuraciones guardadas con *Apply*, más *Create*.
