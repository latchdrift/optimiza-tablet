# Optimiza Tablet 😎

Script para Termux que hace más ágil una **Lenovo Idea Tab Plus (TB361FU)**, sin root, sin PC y sin cambiar la ROM. Guarda tu configuración y la restaura con una sola palabra si una actualización de Android la borra.

*Termux script that speeds up a Lenovo Idea Tab Plus (TB361FU) with no root, no PC and no custom ROM. It saves your settings and restores them after an Android update.*

**Por latchdrift.** La idea, la necesidad, el diseño y las pruebas en la tablet son mías, con IA como copiloto de programación en algunas secciones.

## El problema

La tablet se sentía lenta aunque la CPU estaba más del 90 % libre y quedaban 4 GB de RAM. Lo pesado era dibujar la pantalla: 2560x1600 con una GPU modesta (Mali-G57 MC2), más las ventanas del modo PC.

| Memoria de los procesos gráficos | Antes | Después |
|---|---|---|
| Resolución | 2560x1600 | 1920x1200 |
| surfaceflinger | 465 MB | 299 MB |
| composer | 241 MB | 111 MB |
| systemui | 376 MB | 373 MB |
| **Total** | **1082 MB** | **783 MB (-28 %)** |

Son dos capturas en reposo de una sola tablet, no un benchmark. La GPU dibuja 44 % menos píxeles por cuadro.

## Archivos

| Archivo | Qué es |
|---|---|
| `optimiza-tablet.sh` | El script |
| `optimiza-perfil.txt` | Mi configuración guardada |
| `HISTORIA.md` | Qué se probó, qué falló y por qué quedó así |
| `LICENSE` | Licencia GPL-3.0 |

## Instalación

1. Instala [Termux desde F-Droid](https://f-droid.org/packages/com.termux/).
2. Activa las opciones de desarrollador: Ajustes > Acerca de la tablet > toca 7 veces el número de compilación.
3. En Termux:

```
pkg update
pkg upgrade -y
pkg install android-tools
termux-setup-storage
curl -fsSLO https://raw.githubusercontent.com/latchdrift/optimiza-tablet/main/optimiza-tablet.sh
bash optimiza-tablet.sh
```

4. La primera vez, enciende la **Depuración inalámbrica**. El script intentará conectarse, y al no lograrlo te ofrecerá vincular: usa el puerto y el código de "Vincular dispositivo con código", con Ajustes y Termux en pantalla dividida.
5. Elige **11) Comando optimiza**. Desde ahí basta con escribir `optimiza`.

Para partir de mi configuración, copia `optimiza-perfil.txt` a Descargas antes de abrir el script; te ofrecerá usarla.

`pkg upgrade` no es opcional: sin él, `adb` puede fallar con `CANNOT LINK EXECUTABLE`.

## Uso

| Comando | Qué hace |
|---|---|
| `optimiza` | Restaura lo guardado si algo cambió y abre el menú |
| `optimiza consejo` | Analiza el rendimiento y aplica lo recomendado con una sola confirmación |
| `optimiza actualizar` | Descarga la última versión de este repositorio |

| Opción | Qué hace |
|---|---|
| **Optimización automática** | |
| 1 | Consejo de rendimiento: analiza y aplica lo recomendado |
| 2 | Restaura la configuración guardada |
| 3 | Guarda la configuración actual |
| **Mejoras manuales** | |
| 4 | Animaciones a 0.5x, sin desenfoques, sin ahorro de energía |
| 5 | Baja la resolución a 3/4, conservando el tamaño de lo que se ve |
| 6 | Tamaño de textos y botones |
| 7 | Tamaño de los iconos del escritorio del modo PC |
| 8 | Recompila las apps |
| **Información** | |
| 9 | Diagnóstico: RAM, disco, CPU, procesos y apps |
| 10 | Mide la ganancia real: compara la resolución original con la optimizada |
| **Sistema** | |
| 11 | Instala o actualiza el comando `optimiza` y el recordatorio de Termux |
| 12 | Reinicia la tablet |
| 13 | Deshace todo |
| 14 | Busca una versión nueva del script en este repositorio y la instala |

Arriba del menú aparece cuánto se puede mejorar o cuánto se ganó. La opción 10 desplaza la pantalla de Ajustes con cada resolución y compara el tiempo por cuadro, el tiempo de GPU, el uso de CPU y la memoria gráfica. En la primera medición, el tiempo por cuadro bajó 13 % (de 7.0 a 6.0 ms), con los mismos tirones (0.1 %). Mide solo el efecto de la resolución, no el de las animaciones ni el de las apps.

Los cambios de pantalla se revierten solos si no los confirmas en 55 segundos.

## Después de una actualización de Android

Al abrir Termux aparece `Android se actualizo. Escribe: optimiza`. Escríbelo y confirma si se ve bien.

## Seguridad

- La actualización se descarga por HTTPS de este repositorio, muestra la versión y pide confirmación. La versión anterior queda en `~/.optimiza-anterior.sh`.
- La opción 11 ofrece dar a Termux el permiso `WRITE_SECURE_SETTINGS`, para encender y apagar la depuración inalámbrica. Con él, cualquier script que corras en Termux puede cambiar ajustes del sistema. Es opcional.
- `diagnostico-tablet.txt` incluye la lista de tus apps instaladas. No lo publiques.

## Límites

- Usado solo en una TB361FU con Android 16 (ZUI 17.5.10.502). En otro modelo pide confirmación antes de seguir.
- La opción 7 depende del escritorio de Lenovo (`com.zui.desktoplauncher`).
- Al 80 %, el escritorio del modo PC se dibuja con 56 % más píxeles. Al 60 %, con 178 % más.
- Los umbrales del consejo de rendimiento son criterio propio, no valores de Lenovo ni de Android.
- Úsalo bajo tu responsabilidad.

## Licencia

[GPL-3.0](LICENSE) o posterior. Puedes usarlo, modificarlo y compartirlo; si distribuyes una versión modificada, debe seguir siendo libre y con su código. Se ofrece sin garantía.
