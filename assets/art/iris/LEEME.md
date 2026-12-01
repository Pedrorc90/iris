# Piezas de Iris

Piezas en SVG para animar a Iris por partes con `Skeleton2D` (Fase 2). Copia esta carpeta a
`assets/art/iris/` del proyecto; Godot las importa solo.

## Tamaño y origen

- Dibujadas al **doble** del tamaño de juego: Iris mide unos 330 px aquí y 160 px en pantalla.
  Escala el `Skeleton2D` (o el nodo que lo contenga) a **0.5**.
- El origen (0, 0) del rig es el **suelo entre los pies**; la y negativa va hacia arriba.

## `iris_rig.json`

- `bones`: cada hueso con su posición de reposo (`rest`, en coordenadas del rig) y su padre.
- `pieces`: cada pieza con su archivo, el hueso al que va (`parent`), su orden de dibujo (`z`, menor = más atrás)
  y su `offset`. Para colocar una pieza: `Sprite2D` hijo del hueso, `centered = false`, `offset = offset`.
  El `pivot` es el punto de giro de la pieza en coordenadas del rig (hombro, codo, rodilla, mano que agarra el diapasón…).
- `patch_slots`: los cuatro huecos de la capa donde van los remiendos (`patch_*.svg`), con posición y giro.
- `states`: qué piezas se ven en vigilia y en sueño.

## Variantes

| Parte | Vigilia | Sueño |
| --- | --- | --- |
| Capa | `cape_ink` | `cape_glass_<paleta>` |
| Camisón | `gown_ink` | `gown_glass_<paleta>` |
| Ojos | `eyes_closed` | `eyes_open` |
| Boca | `mouth_sleep` | `mouth_smile` |
| Horquilla | — | `hair_clip` |

Paletas de vidrio: `mix` (varios colores), `piedra`, `semilla`, `rocio` y `pluma`, una por nota.
Remiendos: `patch_piedra`, `patch_semilla`, `patch_rocio`, `patch_pluma` y `patch_vacio` (gastado, solo la costura).

## Lo que no está en las piezas

El temblor del trazo, la textura de papel, el color que se sale del plomo y la transición de tinta a vidrio
**no** van dibujados: las piezas son formas limpias para que los shaders de la Fase 2 los añadan encima.
Si un vidrio se ve sin recortar en Godot, avisa: el importador de SVG podría no admitir el recorte (`clipPath`).
