# Subnetting: Misión /24

Juego educativo desarrollado en **Godot 4.3 y GDScript** para practicar direccionamiento IPv4, FLSM/VLSM, gateways, enlaces `/30` y la relación entre VLANs y subredes.

La experiencia usa una ventanilla burocrática inspirada en juegos de inspección: el estudiante recibe un expediente, distribuye el bloque, emite un dictamen y corrige citaciones explicadas. Cada parte de la mesa conserva un botón `[i]` con su propósito y un ejemplo, incluso después del tutorial.

## Ejecutar

Con Godot 4.3 o superior instalado:

```powershell
godot --path .
```

El repositorio incluye una copia portable ignorada por Git en `.tools/godot/`. En este equipo también se puede ejecutar con:

```powershell
& '.tools\godot\Godot_v4.3-stable_win64.exe' --path .
```

## Pruebas

```powershell
godot --headless --path . -s res://tests/run_tests.gd
```

Las pruebas cubren parseo IPv4 estricto, red/broadcast, alineación, solapamiento, capacidad, gateways, decisiones de aprobar/rechazar, VLANs, solver VLSM y 1.500 tickets generados con semilla fija.

## Exportar

```powershell
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Windows Desktop" build/win/SubnettingMision24.exe
```

Los datos didácticos viven en `data/`; la lógica pura está en `engine/`; la interfaz no realiza cálculos de red directamente.

## Controles

- Completa dirección de red, prefijo y gateway en la mesa de diseño.
- Pulsa cualquier botón `[i]` para consultar la función de esa sección.
- Pulsa `M` para abrir el manual.
- Usa **Aprobado** o **Rechazado** y entrega el dictamen.
- Las pistas son graduales y reducen el puntaje, pero nunca bloquean.
