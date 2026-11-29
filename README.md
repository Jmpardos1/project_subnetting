# Subnetting: Misión /24

Juego web educativo para practicar subnetting, gateways, enlaces `/30` y la relación entre VLANs y subredes resolviendo expedientes de clientes.

## Ejecutar

No requiere instalación ni backend. Sirve `dist/` con cualquier servidor estático:

```powershell
python -m http.server 4173 --directory dist
```

Luego abre la URL local indicada. Para verificar el motor:

```powershell
node tests/network-engine.test.mjs
```

El progreso y el puntaje se guardan en `localStorage` del navegador.

## Estructura

- `dist/network-engine.js`: lógica pura de IPv4, solver VLSM y validador.
- `dist/app.js`: contenido de los casos y control de la experiencia.
- `dist/styles.css`: interfaz responsive.
- `tests/network-engine.test.mjs`: pruebas del motor sin dependencias.
- `FICHA_HACKATON.md`: ficha de entrega de una página.
- `PITCH_5_MIN.md`: guion sugerido para el pitch del equipo.
