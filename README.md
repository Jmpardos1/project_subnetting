# Subnetting: Misión /24

Juego educativo desarrollado en **Godot 4.3 y GDScript** para practicar direccionamiento IPv4, FLSM/VLSM, gateways, enlaces `/30` y la relación entre VLANs y subredes.

La experiencia usa una oficina burocrática inspirada en juegos de inspección: un personaje de TI presenta cada proyecto, el estudiante consulta documentos, calcula y distribuye subredes, emite un dictamen y corrige citaciones explicadas. Cada parte de la mesa conserva ayuda después del tutorial.

## Campaña

- **Misión tutorial — Apertura Alborada:** FLSM desde cero y cuatro redes `/26`.
- **Misión 1 — Horizonte VLSM:** tamaños distintos dentro de un `/24`.
- **Misión 2 — Límite de capacidad:** justificar el rechazo de 300 terminales.
- **Misión 3 — Puente Colibrí:** dos LAN y un enlace punto a punto `/30`.
- **Misión 4 — Segmentación Prisma:** VLAN, trunk y comunicación de capa 3.

Cada misión comienza con una cinemática de levantamiento de requerimientos. Cliente y analista alternan intervenciones para registrar contexto, capacidad, restricciones y confirmación técnica antes de abrir el expediente.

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

El smoke test de la experiencia completa se ejecuta con:

```powershell
godot --headless --path . res://tests/ui_smoke.tscn
```

Las pruebas cubren parseo IPv4 estricto, red/broadcast, alineación, solapamiento, capacidad, gateways, decisiones, VLANs, los cinco casos de campaña, sonidos procedurales y 1.500 tickets generados con semilla fija.

## Exportar

```powershell
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Windows Desktop" build/win/SubnettingMision24.exe
```

Los datos didácticos viven en `data/`; la lógica pura está en `engine/`; la interfaz no realiza cálculos de red directamente.

## Controles

- Calcula y escribe dirección de red, prefijo, gateway y broadcast para cada área.
- Usa las fichas únicamente como apoyo visual: muestran hosts, no revelan la máscara ni modifican las respuestas.
- `C`: abre la carpeta del proyecto.
- `K`: abre la calculadora de subredes.
- Pulsa cualquier botón `[i]` para consultar la función de esa sección.
- Pulsa `M` para abrir el manual.
- `S`: activa o silencia los efectos.
- `F11`: alterna pantalla completa en escritorio.
- `Esc`: cierra las herramientas de oficina.
- Usa **Aprobado** o **Rechazado** y entrega el dictamen.
- Las pistas son graduales y reducen el puntaje, pero nunca bloquean.
