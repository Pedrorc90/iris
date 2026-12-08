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

## Dimensión: 2.5D (decidido el 8 de diciembre de 2026)

Iris es un modelo 3D con sombreado de tinta, visto de lado; el juego sigue siendo 2D. La física, las salas, las
colisiones y toda la lógica de la Fase 1 se quedan en 2D (`CharacterBody2D`, valores en píxeles, pruebas de
`tests/`). Solo cambia cómo se dibuja Iris: su modelo se renderiza en un `SubViewport` con cámara ortográfica
lateral y esa imagen sustituye al rig 2D dentro del nodo `Body`. Los fondos siguen siendo capas pintadas con
`Parallax2D`. Comparativa y motivos: https://claude.ai/artifact/Ghn6unoYED1u3rpyXSMWMm

El rig 2D de la tarea 1 anterior (`Skeleton2D` desde `iris_rig.json`) se conserva como respaldo: si la prueba de
2.5D no pasa sus criterios, se vuelve a él.

## Tareas, en este orden

Una cada vez, jugable y revisada por Pedro antes de pasar a la siguiente, con un commit por tarea.

- [x] **0. Rig 2D de Iris** (respaldo). `Skeleton2D` con `Bone2D` desde `iris_rig.json`, escalado a 0,5. Queda en
      el proyecto sin usar mientras dure la prueba de 2.5D.
- [ ] **1. Modelo y rig en Blender.** Cerrar el bloque 0 de `blender/iris.blend` (gorro largo con borla, manta,
      almohada, diapasón), limpiar la malla y montar un esqueleto con huesos propios para la manta, el gorro y la
      borla. Exportar a glTF en `assets/models/iris/`. Capturas de cada paso en `blender/capturas/`.
- [ ] **2. Iris 3D en el juego.** Escena `scenes/player/iris_3d.tscn` con el modelo, una cámara ortográfica lateral y
      luz fija, dentro de un `SubViewport` con fondo transparente, mostrada en `Body` en lugar del rig 2D. Iris mide
      unos 160 px a 1080p y gira con `facing`. La colisión, las hitboxes e `iris.gd` no cambian; todas las pruebas
      siguen pasando.
- [ ] **3. Shader de tinta en 3D.** Contorno de grosor constante en pantalla, sombras planas en dos o tres bandas y
      nada de degradados; temblor del borde por ruido a unos 10 fps, como en el dibujo hecho a mano.
- [ ] **4. Primeras animaciones.** Reposo (respira; si se queda quieta un rato, bosteza), correr y el primer golpe de
      horquilla, con la manta y el gorro moviéndose solos. Conectadas a los estados que ya existen, respetando los
      fotogramas del golpe (1 de anticipación, 1 activo, 3 de recuperación a 12 fps).
- [ ] **5. Puerta de la prueba 2.5D.** Revisión con Pedro en la sala de pruebas. Pasa si: Iris se reconoce en negro a
      160 px; en una captura no se nota qué es 3D y qué es dibujo; se nota su personalidad sin mirar la cara; las
      pruebas siguen en verde y el desvío se siente igual; una animación nueva cuesta un día o menos (anotar horas).
      Si no pasa, se vuelve al rig 2D de la tarea 0.
- [ ] **6. Resto de animaciones.** Subida y caída del salto, segundo y tercer golpe, golpe hacia abajo, la nota
      (desvío), arroparse y recibir golpe.
- [ ] **7. Vigilia, sueño y capucha.** Cambiar materiales y piezas de vigilia por las de sueño (manta, camisón,
      capucha, ojos) con la paleta de la nota activa. Al sacar el diapasón cae la capucha, y vuelve al guardarlo. La
      vida se ve en la manta, que se deshilacha con cada golpe (variantes de malla o textura).
- [ ] **8. Shader de vidrio y transición.** El color que se sale un poco del plomo y la transición de tinta a vidrio
      con una máscara de ruido que avanza. Probarla en la copa del árbol (`05` → `06`) y en la capa y el camisón de
      Iris.
- [ ] **9. Sala de muestra.** `scenes/levels/sala_muestra.tscn` con un `Parallax2D` por capa (factores en
      `sala_muestra.json`), colisiones y plataformas atravesables, la luz en multiplicar, partículas
      (`GPUParticles2D`) para esporas y hojas de vidrio que caen, el viñeteado fijo y las dos Zarzas.
- [ ] **10. Rendimiento.** 60 fps estables a 1080p en la sala, con el `SubViewport` de Iris incluido; medir con el
      monitor de Godot y anotar el resultado.
- [ ] **11. Revisión con Pedro.** Comparar el juego con `docs/referencias/sala_objetivo.png` y ajustar.

## Criterio para cerrar la fase

Al ver la sala en movimiento se reconoce el lienzo, Iris se lee bien sobre el fondo, el paso de tinta a vidrio
se entiende sin explicarlo y el juego va fluido.

## Reglas de estilo que no se rompen

- Tinta: contorno constante, sombras planas, nada de degradados salvo la tinta que se diluye hacia el suelo. Vale
  igual para el modelo 3D de Iris.
- El color vivo solo aparece donde algo sueña. Las pesadillas son vidrio negro, todo aristas, con un ojo en rendija.
- Curvas para lo dormido y lo amable; aristas solo para las pesadillas.
