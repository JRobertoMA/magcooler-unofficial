# MagCooler

**[Read in English](README.md)**

App no oficial para Android, pensada para tablets, que controla el **Black Shark MagCooler 6Pro** (modelo BR62) por Bluetooth LE. Sustituye a la app oficial *Shark Arsenal*.

![Vista horizontal: panel de monitor y controles de enfriamiento](docs/es/landscape-cooling.png)

> **Aviso.** Este proyecto no está afiliado, respaldado ni relacionado con Black Shark. «Black Shark», «MagCooler» y «Shark Arsenal» son marcas de sus respectivos dueños. El protocolo BLE se documentó de forma independiente con fines de interoperabilidad. Úsala bajo tu propia responsabilidad.

## Funciones

- **Enfriamiento:** modos OC, Smart, Silencioso y Personalizado (niveles 1–5).
  - El nivel 5 se bloquea si la alimentación no lo soporta.
  - Sin carga rápida USB-PD el cooler solo acepta Silencioso; la app explica por qué en lugar de fallar sin avisar.
- **Iluminación:**
  - Efectos estándar con paletas, modos de color, brillo y velocidad.
  - Luz según la temperatura.
  - Editor **PixelCanvas** para el anillo de 16 LED (hasta 15 fotogramas), con perfiles guardados.
- **Pantalla:** encender o apagar la pantalla del cooler, salvapantallas con los datos en el orden elegido, animaciones e imágenes de fábrica, y tu propia imagen (recórtala o elige un fotograma de un GIF).
- **Opciones:** modo escritorio, protección por baja temperatura (−25…0 °C) y apagado programado (pasos de 30 min, hasta 12 h).
- **Monitorización:**
  - Lado frío y caliente, rpm del ventilador, potencia y voltaje de la alimentación.
  - Un gráfico único que combina el cooler con los sensores del propio dispositivo: trasera, batería, CPU, GPU, frontal y pantalla. Rangos de 5 min, 30 min o toda la sesión.
  - Estadísticas de la sesión: cambio desde el inicio, mínimo, máximo y tiempo estable.
- **Segundo plano:**
  - Notificación con acciones rápidas, burbuja flotante y widget de inicio.
  - Reconexión automática. Si el cooler no aparece en un minuto, todo se cierra para ahorrar batería.
- **Distribución:** tablet en horizontal (panel de monitorización + pestañas de control), tablet en vertical y teléfono.
- **Actualizaciones:** busca versiones nuevas en GitHub Releases desde la app (Opciones → Actualizaciones de la app, o Acerca de → Actualizaciones). Antes de que Android pida confirmar la instalación, la app comprueba la descarga con el SHA-256 que publica GitHub, el nombre del paquete y la clave de firma. La comprobación automática viene desactivada; el permiso de internet solo se usa para esto.
- **Idiomas:** español e inglés. La app sigue el idioma del sistema; en Android 13+ también puedes elegirlo solo para la app (Ajustes → Aplicaciones → MagCooler → Idioma).

## Capturas

| Iluminación | Pantalla |
|---|---|
| ![Pestaña Iluminación](docs/es/landscape-lighting.png) | ![Pestaña Pantalla](docs/es/landscape-screen.png) |

| Vertical | Notificación y burbuja flotante |
|---|---|
| ![Vista vertical](docs/es/portrait.png) | ![Notificación y burbuja](docs/es/notification-bubble.png) |

## Requisitos

- Android 8.0 (API 26) o superior con Bluetooth LE.
- Un Black Shark MagCooler 6Pro (BR62).
- Una alimentación (y un cable) con USB-PD para usar todos los modos. El cooler informa del voltaje negociado:

| Voltaje | Potencia | Modos |
|---|---|---|
| 15 V | hasta 34 W | todos, incluido Personalizado 5 |
| 12 V | 25 W | hasta Personalizado 4 |
| 0 V (sin USB-PD) | 7 W | solo Silencioso |

- Cierra *Shark Arsenal* antes: el cooler solo acepta una conexión.

## Compilar

Necesitas Flutter (estable), JDK 21 y el SDK de Android.

```bash
cd app
flutter pub get
flutter test
flutter build apk --release
```

Sin clave de firma, la versión release se firma con la clave de depuración (vale para pruebas locales). Para firmar con tu propia clave, copia `app/android/key.properties.example` como `app/android/key.properties` y rellénalo. Ese archivo está excluido de git.

## Estructura

| Ruta | Contenido |
|---|---|
| `app/` | App Flutter (Dart + Android nativo: servicio en primer plano, burbuja, widget, sensores térmicos) |
| `app/lib/protocol.dart` | Construcción y lectura de tramas BR62 |
| `app/lib/ble_link.dart` | Capa fina de Bluetooth: el único archivo que habla con la librería BLE |
| `app/test/` | Tests del protocolo con tramas capturadas y tests de conexión con un cooler simulado |
| `PROTOCOL.md` | El protocolo BLE, documentado con fines de interoperabilidad |
| `tools/parse_btsnoop.py` | Decodifica registros HCI / bugreports de Android en tramas BR62 |

## Apoya el proyecto

MagCooler es gratuita y lo seguirá siendo. Si te resulta útil, puedes apoyar su desarrollo con un donativo por [PayPal](https://paypal.me/jrobertoma). ¡Gracias!

## Licencia

El código de este repositorio está bajo la [Mozilla Public License 2.0](LICENSE).

Las dependencias conservan sus propias licencias: el Bluetooth LE lo gestiona [universal_ble](https://pub.dev/packages/universal_ble) (BSD-3-Clause). La app muestra todas las licencias de terceros en *Acerca de → Licencias de terceros*.
