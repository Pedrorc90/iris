# Sala de muestra del bosque

Capas a 1920 × 1080 para montar la sala de muestra de la Fase 2 (el claro de las zarzas, sala 3 del mapa).
Todas comparten el mismo origen: se colocan en (0, 0) una encima de otra, en orden de número.

| Capa | Paralaje | Notas |
| --- | --- | --- |
| `01_fondo_lejano.png` | 0,2 | Opaca: lleva el papel. Bosque en niebla |
| `02_fondo_medio.png` | 0,5 | Troncos grises y el hueco en blanco del columpio |
| `03_juego_base.png` | 1,0 | Suelo, troncos con hongos-plataforma y el tronco del árbol que sueña |
| `04_luz.png` | 1,0 | Haces de luz del árbol. Fusión **multiplicar** (`CanvasItemMaterial`, `BLEND_MODE_MUL`) |
| `05_copa_tinta.png` | 1,0 | Copa del árbol en vigilia |
| `06_copa_vidrio.png` | 1,0 | Copa del árbol soñando. Transición desde `05` con el shader de tinta a vidrio |
| `07_primer_plano.png` | 1,3 | Tronco y helechos desenfocados que pasan por delante de Iris |
| `08_vineta.png` | fija | Viñeteado; va en una `CanvasLayer` pegada a la pantalla |

`sala_muestra.json` tiene el suelo, las cuatro plataformas de hongo (atravesables desde abajo), las paredes,
dónde empieza Iris y dónde van las dos Zarzas (`assets/art/pesadillas/zarza.png`).

El temblor de la tinta y el papel ya van horneados en estas imágenes. El shader de tinta de la Fase 2 es,
sobre todo, para Iris y las pesadillas, que se animan; aquí solo hace falta para la copa y la transición.
