# Piezas de Iris · C, la soñadora

Piezas en SVG para animar a Iris con `Skeleton2D` (Fase 2). Sustituyen a las del diseño anterior: copia esta
carpeta entera a `assets/art/iris/` y borra lo que hubiera antes. Godot las importa solo.

## Tamaño y origen

- Dibujadas al **doble** del tamaño de juego: Iris mide unos 330 px aquí y 160 px en pantalla.
  Escala el `Skeleton2D` (o el nodo que lo contenga) a **0.5**.
- El origen (0, 0) del rig es el **suelo entre los pies**; la y negativa va hacia arriba.

## `iris_rig.json`

- `bones`: cada hueso con su posición de reposo (`rest`) y su padre. La cabeza gira sobre el cuello.
- `pieces`: archivo, hueso (`parent`), orden de dibujo (`z`, menor = más atrás), `offset` y `pivot`.
  Para una pieza rígida: `Sprite2D` hijo del hueso, `centered = false`, `offset = offset`.
- `patch_slots`: los cuatro huecos de la manta donde van los remiendos (`patch_*.svg`), con posición, giro y escala.
- `states`: qué piezas se ven en cada estado. `rules`: lo que no se puede romper.

## Nada de marioneta

Brazos (`arm_back`, `arm_front`) y piernas (`leg_back`, `leg_front`) son **una sola pieza** cada uno.
Móntalos como `Polygon2D` con pesos a sus dos huesos (brazo y antebrazo, muslo y espinilla) para que doblen
sin juntas. El camisón, igual, con pesos a `torso` y `hips`. Las manos son piezas sueltas para cambiar entre
abierta y puño.

## Estados

| | Con capucha | Sin capucha (al sacar el arma) |
| --- | --- | --- |
| Cabeza | `hood_back`, `hood_rim`, `brooch` | `hair_long`, `hood_fallen`, `ear`, `lock` |
| Mano delante | `hand_front_open` | `hand_front_fist` + `fork` |

Vigilia usa `cloak_ink`, `gown_ink`, `hood_back_ink`, `hood_rim_ink`, `hood_fallen_ink` y `expr_<expresión>`.
Sueño usa las versiones `_glass_<paleta>` o `_<paleta>`, y para los ojos `expr_tierna|decidida|asombro|curiosa_<paleta>`
(el iris toma el color de la nota). Paletas: `piedra`, `semilla`, `rocio`, `pluma` y `mix`.

El broche de la capucha **es** la horquilla: al sacar el arma desaparece `brooch`, cae la capucha y aparece `fork`.

## Expresiones

`expr_*` lleva ojos, cejas, nariz y boca, encima de `face`: tierna (reposo), contenta, curiosa, asombro, asustada,
decidida (combate), triste, somnolienta (con zetas) y bostezo (solo en reposo largo; si no, parece aburrida) y
tararea (con notas).

## Lo que no está en las piezas

El temblor del trazo, la textura de papel, el color que se sale del plomo y la transición de tinta a vidrio
**no** van dibujados: las piezas son formas limpias para que los shaders de la Fase 2 los añadan encima.
El diapasón está en reposo apuntando abajo y adelante; en las animaciones gira con el hueso `fork`.
