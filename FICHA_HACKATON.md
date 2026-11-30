# Subnetting: Misión /24 — ficha de la solución

## Problema

Subnetting suele enseñarse como una lista de fórmulas. El estudiante puede memorizar máscaras sin comprender por qué una red debe estar alineada, por qué no puede usar red o broadcast, cómo dimensionar para equipos y gateway, o cómo conviven subnetting y VLANs. El error aparece cuando debe tomar una decisión completa de diseño, no cuando repite una operación aislada.

## Solución y resultado de aprendizaje

**Subnetting: Misión /24**, desarrollado en Godot 4.3, convierte al estudiante en analista de una ventanilla de arquitectura IP. Cada cliente entrega un bloque y una necesidad real; el jugador distribuye subredes, configura gateways y decide si el expediente se aprueba o se rechaza. Una regla visual muestra cómo se ocupa el bloque y el motor acepta cualquier diseño válido, no una única respuesta memorizada. Las observaciones explican el error con los números del caso y enlazan al capítulo pertinente del manual. Cada sección conserva un botón `[i]` con su función y un ejemplo, incluso después del tutorial.

Después de completar los cinco expedientes, el estudiante podrá dimensionar y alinear subredes FLSM/VLSM, evitar solapamientos, elegir gateways válidos, justificar cuándo una solicitud no cabe, reservar una red `/30` para un enlace entre routers y explicar por qué cada VLAN necesita su propia subred y capa 3 para comunicación inter-VLAN.

## Instrucciones de uso

1. Abrir el juego en un navegador moderno y pulsar **Abrir ventanilla**.
2. Leer el bloque y las necesidades del cliente.
3. Escribir para cada área la dirección de red, el prefijo y el gateway. La regla superior muestra la ocupación del bloque en tiempo real. Si una parte del panel no está clara, pulsar su botón `[i]`.
4. Marcar **Aprobado** si el diseño es realizable o **Rechazado** y seleccionar el motivo cuando no lo sea.
5. Entregar el dictamen. Si aparecen observaciones, abrir el manual desde cada una, corregir y volver a intentar. Las pistas son graduales y reducen el puntaje, pero nunca bloquean.

No requiere cuenta ni instalación. El progreso queda guardado únicamente en el navegador del estudiante.
