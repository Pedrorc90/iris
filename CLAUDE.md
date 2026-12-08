# Iris · contexto para Claude Code

Metroidvania de acción en 2.5D hecho en **Godot 4.7.1** con GDScript: juego y física en 2D, Iris como modelo 3D
visto de lado (decidido el 8 de diciembre de 2026). Una niña sonámbula, Iris, recorre un
sueño compartido con un diapasón: desvía pesadillas y recupera las notas de una canción de cuna rota.
Pedro dirige y decide; Claude programa, propone y prueba.

## Documentos de diseño (fuente de verdad)

- Diseño en una página (mecánicas, controles, alcance): https://claude.ai/artifact/FLJ1c5pxiAMGicxAMnXiVZ
- Lore: https://claude.ai/artifact/FzsqKJLdxAkxfydChV1Gsu
- Roadmap: https://claude.ai/artifact/9XRQearQ1zXtiqS27EkHSF
- Lienzo de arte (estilo tinta y vidrio, Iris, escenas): https://claude.ai/artifact/AYRwtsMXwLLAGgJJyHdizN

Si algo de aquí contradice esos documentos, pregunta a Pedro antes de elegir.

## Fase actual: 2 · Prueba de estilo

Objetivo: que el juego en movimiento se vea como el lienzo de arte, a 60 fps estables a 1080p.
**La lógica de la Fase 1 no se toca**: solo cambia cómo se ve. Plan completo y material de partida en
`docs/fase2.md`; referencias en `docs/referencias/`; piezas y capas en `assets/art/` (lee sus `LEEME.md`).

**2.5D:** la física, las salas y la lógica siguen en 2D. Iris es un modelo de Blender (`blender/iris.blend`,
exportado a `assets/models/iris/`) renderizado en un `SubViewport` con cámara ortográfica lateral y mostrado en el
nodo `Body`. No pases nada a `CharacterBody3D`.

Orden de trabajo, una tarea cada vez, con un commit por tarea y sin pasar a la siguiente hasta que Pedro la pruebe
(detalle y criterios en `docs/fase2.md`):

- [x] 0. Rig 2D de Iris (`Skeleton2D` desde `iris_rig.json`): queda como respaldo si la prueba de 2.5D no pasa
- [ ] 1. Modelo y rig de Iris en Blender, con huesos para manta, gorro y borla; exportar a glTF
- [ ] 2. Iris 3D en el juego: `SubViewport` con cámara ortográfica lateral en `Body`, 160 px, gira con `facing`
- [ ] 3. Shader de tinta en 3D: contorno constante, sombras planas en bandas, temblor del borde a unos 10 fps
- [ ] 4. Primeras animaciones: reposo, correr y primer golpe, conectadas a los estados
- [ ] 5. Puerta de la prueba 2.5D con Pedro (criterios en `docs/fase2.md`); si no pasa, se vuelve al rig 2D
- [ ] 6. Resto de animaciones: salto, golpes 2 y 3, golpe abajo, nota, arroparse y recibir golpe
- [ ] 7. Vigilia y sueño: materiales de sueño, paleta de la nota, capucha y vida en la manta que se deshilacha
- [ ] 8. Shader de vidrio y transición de tinta a vidrio con máscara de ruido
- [ ] 9. Sala de muestra: `scenes/levels/sala_muestra.tscn` con paralaje, colisiones, luz, partículas, viñeteado y dos Zarzas
- [ ] 10. Rendimiento: 60 fps estables a 1080p en la sala, con el `SubViewport` incluido
- [ ] 11. Revisión con Pedro frente a `docs/referencias/sala_objetivo.png`

Reglas de estilo: tinta con contorno constante y sombras planas; color vivo solo donde algo sueña; curvas para lo
dormido, aristas solo para las pesadillas.

## Fase 1 · Prototipo de sensaciones (cerrada)

Correr y saltar, golpe de horquilla (combo de 3), nota (desvío), Resonancia, remate, pesadilla de prueba, vida y
arroparse, HUD de depuración, sesión de ajuste y golpe hacia abajo con rebote. Detalle en `docs/referencia.html`.

## Valores ajustados en la Fase 1

| Mecánica | Valor |
| --- | --- |
| Carrera | 480 px/s (aceleración 2400, frenada 3000) |
| Salto | 300 px de alto, 0,45 s subida, 0,38 s caída; corte 0,55; coyote 0,11 s |
| Golpe | 1 fotograma de anticipación, 1 activo, 3 de recuperación, a 12 fps de animación (0,42 s) |
| Golpe hacia abajo | 1 · 2 · 3 fotogramas; rebote de 180 px |
| Desvío perfecto | 9 fotogramas a 60 fps (150 ms); señal verde 0,3 s antes del golpe |
| Resonancia | desvíos 25 (picotazo) y 20 (zarpazo); Desvelada 3 s; bloqueo 25 con vaciado 2 s + 15/s |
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
- Los cambios al modelo 3D se hacen en `blender/iris.blend` y se reexportan; no edites el glTF importado a mano.
