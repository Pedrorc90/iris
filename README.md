# Iris

Metroidvania de acción en 2.5D (juego en 2D, Iris en 3D vista de lado): una niña sonámbula recorre un sueño compartido con un diapasón.

- Motor: **Godot 4.7.1** (GDScript)
- Estado: **Fase 0** terminada (proyecto base). Siguiente: Fase 1, prototipo de sensaciones (ver `CLAUDE.md`).

## Abrir y probar

1. Abre Godot 4.7.1 → *Importar* → elige `project.godot`.
2. Pulsa **F5**. Se abre la sala de pruebas del bosque.

| Acción | Teclado | Mando |
| --- | --- | --- |
| Moverse | A / D o flechas | Stick izquierdo o cruceta |
| Saltar (mantén para saltar más) | Espacio | A (Cruz) |

El resto de acciones (golpe, nota, nota elemental, cambiar de nota, arroparse, interactuar) ya están en
*Proyecto → Configuración → Mapa de entrada*, pero aún no hacen nada.

## Estructura

```
assets/        arte, audio y fuentes (vacío por ahora)
docs/          enlaces a los documentos de diseño
scenes/
  levels/      salas y zonas (bosque_prueba.tscn es la sala de pruebas)
  player/      Iris
tests/         pruebas sin ventana (godot --headless --path . --script res://tests/...)
scripts/
  player/      lógica de Iris
shaders/       tinta y vidrio (Fase 2)
```

## Convenciones

- Archivos y carpetas en `snake_case`; nodos en `PascalCase`; acciones de entrada en `snake_case` en inglés.
- Código y comentarios: identificadores en inglés, comentarios en español.
- Los valores de juego se exponen con `@export` para ajustarlos desde el Inspector.
- Capas de física: 1 `mundo`, 2 `iris`, 3 `pesadillas`.
- Resolución base 1920 × 1080; la ventana abre a 1280 × 720 para trabajar.

## Ajustar el movimiento

Selecciona el nodo **Iris** en `scenes/player/iris.tscn` y cambia en el Inspector los grupos
*Carrera* y *Salto*. Valores de partida: 420 px/s de carrera y 210 px de salto, con caída más rápida
que la subida, margen al dejar el borde (coyote time) y margen al pulsar salto antes de aterrizar.
