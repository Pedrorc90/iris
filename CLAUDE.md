# Iris · contexto para Claude Code

Metroidvania de acción en 2D hecho en **Godot 4.7.1** con GDScript. Una niña sonámbula, Iris, recorre un
sueño compartido con un diapasón: desvía pesadillas y recupera las notas de una canción de cuna rota.
Pedro dirige y decide; Claude programa, propone y prueba.

## Documentos de diseño (fuente de verdad)

- Diseño en una página (mecánicas, controles, alcance): https://claude.ai/artifact/FLJ1c5pxiAMGicxAMnXiVZ
- Lore: https://claude.ai/artifact/FzsqKJLdxAkxfydChV1Gsu
- Roadmap: https://claude.ai/artifact/9XRQearQ1zXtiqS27EkHSF
- Lienzo de arte (estilo tinta y vidrio, Iris, escenas): https://claude.ai/artifact/AYRwtsMXwLLAGgJJyHdizN

Si algo de aquí contradice esos documentos, pregunta a Pedro antes de elegir.

## Fase actual: 1 · Prototipo de sensaciones

Objetivo: que pelear con cajas ya divierta. **Sin arte**: formas planas, como la Iris provisional de
`scenes/player/iris.tscn`. El arte, los shaders y la animación son la Fase 2.

Orden de trabajo, una pieza cada vez, jugable y probada antes de pasar a la siguiente:

- [x] Correr y saltar (salto variable, coyote time, buffer)
- [x] Golpe de horquilla: combo de 3, de arriba abajo, con hitbox por golpe
- [x] La nota (desvío): ventana perfecta de 6 fotogramas; fuera de ella, bloqueo
- [x] Resonancia (postura) de Iris y de la pesadilla; llena = Desvelada
- [x] Remate: dormir a la pesadilla Desvelada
- [x] Pesadilla de prueba: un ataque telegrafiado y otro rápido, para practicar el desvío
- [x] Vida de Iris (5 golpes) y arroparse (quieta 1 s, recupera 1 golpe)
- [x] HUD de depuración provisional: vida, Resonancias y fotogramas de la ventana de desvío
- [x] Sesión de ajuste con Pedro

## Valores de partida (se ajustan jugando)

| Mecánica | Valor |
| --- | --- |
| Carrera | 420 px/s |
| Salto | 210 px de alto, 0,38 s subida, 0,30 s caída |
| Golpe | 1 fotograma de anticipación, 1 activo, 3 de recuperación, a 12 fps de animación (0,42 s) |
| Desvío perfecto | 6 fotogramas a 60 fps (100 ms) |
| Vida | 5 golpes |

Física a 60 ticks por segundo. Resolución base 1920 × 1080; Iris mide unos 160 px.

## Convenciones

- Archivos y carpetas en `snake_case`; nodos en `PascalCase`; acciones de entrada en inglés (`attack`, `note`…).
- Identificadores en inglés, comentarios y textos en español.
- Todo valor de juego va en `@export` con un comentario `##`, agrupado con `@export_group`, para ajustarlo desde el Inspector.
- Tipado estático en GDScript (`var x := 1.0`, funciones con tipos de retorno).
- Capas de física: 1 `mundo`, 2 `iris`, 3 `pesadillas`.
- Las acciones de entrada ya existen en `project.godot`: `move_left`, `move_right`, `move_down`, `jump`, `attack`, `note`,
  `element`, `switch_note`, `wrap`, `interact`. No las renombres.

## Cómo probar

`GODOT` es la ruta al ejecutable de Godot 4.7.1 en el PC de Pedro.

```bash
"$GODOT" --headless --path . --import                                # reimporta y muestra errores de scripts
"$GODOT" --headless --path . --script res://tests/test_movimiento.gd # prueba de movimiento; sale con 0 si pasa
```

- Cada mecánica nueva lleva su prueba en `tests/` con el mismo estilo: escena cargada, entradas simuladas con
  `Input.action_press`, comprobaciones con `_check` y `quit(1)` si algo falla.
- Ejecuta todas las pruebas después de cada cambio.
- Las pruebas comprueban números; la sensación la juzga Pedro jugando. Al terminar una pieza, dile qué probar.

## Documentación y propuestas

Todo en `docs/`, como HTML local con `docs/estilo.css`. Nunca como artifact publicado.
`docs/referencia.html` es el doc de estado del proyecto: léelo para `/next` y actualízalo en `/wrap`.

1. **Antes de cada pieza:** copia `docs/propuestas/_plantilla.html` a `docs/propuestas/NN_pieza.html`
   (NN = número de la pieza en la lista de la fase) y rellénala: funcional, técnico, archivos, valores, pruebas,
   riesgos y decisiones, y enlázala en el grupo «Propuestas» del menú lateral de `docs/referencia.html`.
   En terminal, solo la ruta y `Decides tú`. No toques código hasta el OK de Pedro.
   En este proyecto la propuesta sustituye al brief de terminal.
2. **Si algo cambia a mitad** respecto a lo aprobado: para, pregunta y anótalo en «Cambios tras aprobar».
3. **Al cerrar la pieza:** marca la propuesta como «Hecha» y añade o actualiza su sección en
   `docs/referencia.html` como `<section data-view>` con su enlace en el grupo «Piezas» del menú lateral
   (cómo se siente, valores, implementación, pruebas y trampas), el estado de la fase y una fila en el historial. La referencia refleja los valores actuales; esta tabla, los de partida.

## /wrap en este proyecto

El doc de estado es `docs/referencia.html` (no markdown). Pedro lo abre él mismo en vez de usar `/next`.

1. Reescribe `<section id="retomar">` (primera vista del archivo): fecha, siguiente paso concreto, lo que quedó
   a medias y archivos en juego. Una línea cada uno.
2. `#pendiente` es solo para decisiones abiertas, una por `<li>`; quita las que se hayan resuelto.
3. Si hubo commit, fila en `#historial`; si cambió la fase, actualiza `#estado`.

## Reglas de trabajo

- Cambios pequeños, con un commit por pieza terminada.
- Si Pedro tiene una escena abierta en el editor, Godot puede sobrescribir los cambios hechos al `.tscn` desde
  fuera: avísale para que la recargue o la cierre.
- No añadas arte, audio ni addons sin preguntar.
