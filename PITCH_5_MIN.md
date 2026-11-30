# Pitch de 5 minutos — Subnetting: Misión /24

## 0:00–0:45 · El problema — Integrante 1

“Todos aprendimos la tabla de máscaras, pero el salto difícil llega cuando hay que diseñar: ¿qué tamaño elijo?, ¿dónde empieza la red?, ¿el gateway cabe?, ¿qué hago si el cliente pide algo imposible? El problema no es leer otra explicación; es practicar decisiones completas con retroalimentación inmediata.”

## 0:45–1:25 · La propuesta — Integrante 2

“Subnetting: Misión /24 es una ventanilla de arquitectura IP construida en Godot. Llegan clientes con un bloque y necesidades reales. El estudiante debe construir una propuesta y sellarla como aprobada o rechazada. El motor no compara con una respuesta única: valida alineación, capacidad, límites, solapamientos y gateways. Cada parte de la mesa conserva ayuda contextual con un ejemplo, aun después del tutorial.”

## 1:25–3:40 · Demostración — Todo el grupo

- Integrante 1 presenta el primer ticket y calcula el tamaño: cuatro partes iguales de un `/24` producen cuatro `/26`.
- Integrante 2 escribe dos redes y muestra cómo la regla visual ocupa el bloque.
- Integrante 3 introduce a propósito una red desalineada o un broadcast como gateway y entrega.
- Integrante 4 abre la observación, muestra el capítulo exacto del manual y corrige.
- Integrante 1 sella el caso correcto.
- Integrante 3 abre el caso imposible de 300 equipos en un `/24`, lo rechaza por capacidad y explica por qué aprobarlo sería un error.

## 3:40–4:30 · Progresión — Integrante 3

“Los casos avanzan desde FLSM hasta VLSM, un enlace punto a punto `/30` y VLANs. La aplicación deja explícito que VLAN y subnetting no compiten: cada VLAN tiene su propia subred y la comunicación entre ellas requiere capa 3.”

## 4:30–5:00 · Cierre — Integrante 4

“Al terminar, el estudiante no solo calcula una máscara: puede defender un diseño, encontrar un error y explicar su causa. Ese es el cambio que buscamos: pasar de memorizar a tomar decisiones de red que estén, literalmente, en regla.”
