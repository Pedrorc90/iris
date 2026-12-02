# Fase 2 · Prueba de estilo

Objetivo: que el juego en movimiento se vea como el lienzo de arte, a 60 fps estables a 1080p.
La lógica de la Fase 1 no se toca: solo cambia cómo se ve.

## Material de partida

| Qué | Dónde |
| --- | --- |
| Piezas de Iris · C, la soñadora (75 SVG + remiendos) y su rig | `assets/art/iris/` (`iris_rig.json` y `LEEME.md`) |
| Sala de muestra en 8 capas, colisiones y posiciones | `assets/art/bosque/sala_muestra/` |
| Sprite de la Zarza | `assets/art/pesadillas/zarza.png` |
| Cómo debe verse la sala terminada | `docs/referencias/sala_objetivo.png` |
| Iris montada desde las piezas: vigilia, sueño y sin capucha | `docs/referencias/iris_piezas.png` |
| Tablero del diseño: poses, expresiones y silueta | `docs/referencias/iris_c_tablero.png` |
| La copa en tinta y en vidrio | `docs/referencias/copa_tinta_y_vidrio.png` |
| Lienzo de arte completo | https://claude.ai/artifact/AYRwtsMXwLLAGgJJyHdizN |

## Tareas, en este orden

Una cada vez, jugable y revisada por Pedro antes de pasar a la siguiente, con un commit por tarea.

- [ ] **1. Rig de Iris.** Montar un `Skeleton2D` con `Bone2D` desde `iris_rig.json`, escalado a 0,5, y sustituir la
      silueta provisional del nodo `Body`. Brazos, piernas y camisón como `Polygon2D` con pesos a sus dos huesos (sin
      juntas visibles); el resto, `Sprite2D`. La colisión y `iris.gd` no cambian.
- [ ] **2. Animaciones.** Con `AnimationPlayer` (y `AnimationTree` si hace falta): reposo (respira, 6 fotogramas
      a 8 fps; si se queda quieta un rato, bosteza), correr, subida y caída del salto, los tres golpes de horquilla, la nota (desvío), arroparse y
      recibir golpe. Conectarlas a los estados que ya existen.
- [ ] **3. Vigilia, sueño y capucha.** Cambiar las piezas de vigilia por las de sueño (manta, camisón, capucha, ojos)
      con la paleta de la nota activa. Al sacar el diapasón: cae la capucha (fuera `hood_back`, `hood_rim` y `brooch`;
      dentro `hair_long`, `hood_fallen`, `ear`, `lock` y `fork`), y vuelve al guardarlo. Ojos pesados solo en reposo
      largo. La vida se ve en la manta, que se deshilacha con cada golpe.
- [ ] **4. Shader de tinta.** `canvas_item` con temblor del borde por ruido, animado a saltos (unos 10 fps,
      como dibujo hecho a mano), aplicado a Iris y a las pesadillas.
- [ ] **5. Shader de vidrio y transición.** El color que se sale un poco del plomo y la transición de tinta a vidrio
      con una máscara de ruido que avanza. Probarla en la copa del árbol (`05` → `06`) y en la capa y el camisón de Iris.
- [ ] **6. Sala de muestra.** `scenes/levels/sala_muestra.tscn` con un `Parallax2D` por capa (factores en
      `sala_muestra.json`), colisiones y plataformas atravesables, la luz en multiplicar, partículas
      (`GPUParticles2D`) para esporas y hojas de vidrio que caen, el viñeteado fijo y las dos Zarzas.
- [ ] **7. Rendimiento.** 60 fps estables a 1080p en la sala; medir con el monitor de Godot y anotar el resultado.
- [ ] **8. Revisión con Pedro.** Comparar el juego con `docs/referencias/sala_objetivo.png` y ajustar.

## Criterio para cerrar la fase

Al ver la sala en movimiento se reconoce el lienzo, Iris se lee bien sobre el fondo, el paso de tinta a vidrio
se entiende sin explicarlo y el juego va fluido.

## Reglas de estilo que no se rompen

- Tinta: contorno constante, sombras planas, nada de degradados salvo la tinta que se diluye hacia el suelo.
- El color vivo solo aparece donde algo sueña. Las pesadillas son vidrio negro, todo aristas, con un ojo en rendija.
- Curvas para lo dormido y lo amable; aristas solo para las pesadillas.
