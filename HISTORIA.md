# Cómo se llegó hasta aquí

Trabajo del 28 de diciembre de 2026 en una Lenovo Idea Tab Plus (TB361FU, Dimensity 6400, 8 GB de RAM, Android 16).

1. **Cambiar la ROM: descartado.** No apareció ninguna ROM ligera para la TB361FU. Las de la TB351FU son de otra tablet, la Tab Plus.
2. **Root: descartado.** Borra los datos, puede afectar apps bancarias y streaming, y por sí solo no da velocidad.
3. **ADB desde la misma tablet.** Con Termux y la depuración inalámbrica no hace falta un PC. `adb` falló al principio por librerías viejas de Termux; se arregló con `pkg upgrade`.
4. **Diagnóstico.** CPU, RAM, disco y temperatura estaban bien. El peso estaba en la parte gráfica.
5. **Resolución a 1920x1200.** Los procesos gráficos bajaron de 1082 a 783 MB.
6. **Iconos gigantes en el modo PC.** Cambiar la densidad achicaba todo menos los iconos del escritorio, y reiniciar no ayudó.
7. **La solución.** Android puede escalar una sola app con sus cambios de compatibilidad: `DOWNSCALED_INVERSE` (273564678) junto a un factor como `DOWNSCALE_80` (176926753). Aplicado solo a `com.zui.desktoplauncher`, los iconos quedaron en su tamaño sin tocar la resolución.
8. **Conexión automática.** El script enciende la depuración inalámbrica, busca el puerto y la apaga al salir.
9. **Perfil y recordatorio.** Guarda la configuración, detecta si cambió la versión de Android y la restaura.
10. **Consejo de rendimiento.** Revisa los ajustes y mide los cuadros con tirones de cada app.
11. **Ganancia medida.** Una prueba repetible compara ambas resoluciones y el porcentaje se muestra arriba del menú.
12. **Menú por secciones.** Automático, manual, información y sistema.

## Configuración final

| Ajuste | Valor |
|---|---|
| Resolución | 1200x1920 |
| Densidad | 182 |
| Iconos del escritorio PC | 80 % |
| Animaciones | 0.5x |
| Desenfoques | Apagados |

## Volver a mano, sin el script

```
adb shell wm size reset
adb shell wm density reset
adb shell am compat reset-all com.zui.desktoplauncher
adb shell settings delete global window_animation_scale
adb shell settings delete global transition_animation_scale
adb shell settings delete global animator_duration_scale
adb shell settings delete global disable_window_blurs
```
