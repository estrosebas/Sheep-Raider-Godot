# Niveles00 y01: animación y ambiente originales

Revisión del01/12/2026. Recursos recuperados de los WAR/DAV/SND de PC y
comportamientos contrastados con el decomp local.

## Implementado

- Tutorial: trece cactus con STAND1 y reacción BOOM al recibir MSG_BUMP,
  manteniendo las colisiones originales y el límite Manhattan XZ de4m.
  Las mallas sustituidas se separan del grupo estático para no duplicarlas.
- Tres FallingRock: FALL1 al activarse, cinco desplazamientos de400u desde
  2000u por encima, STAND2 al impactar, señal66 durante la caída, sonido68
  de impacto y temblor de cámara. El disparador comprueba XZ incluso al
  saltar. Se conserva el paso de40ms del port para independizarlo del FPS.
  Las tres propiedades originales de cámara valen0: no se inventó una toma.
- Vuelo dirigido del tutorial: Ralph usa el clip SEESAW original, en vez
  del salto normal. No cambia la trayectoria del balancín.
- Carrera: modelo ATIMER01 animado en un SubViewport transparente; ON,
  dígitos ITICPTR, marco IGLCRAI2 y bucle de tictac63 originales. La cuenta
  atrás sigue ligada al inicio, éxito, fallo y reintento de CameraTraining.
  Se eliminó el Label de carrera. En móvil el conjunto baja para dejar libre
  el botón de inventario.
- Tres mariposas del00 conectadas al controlador ya existente del01,
  conservando variantes, modelos alternativos y zonas originales.
- Bird94 del00 y Bird87 del01: zonas de aparición, espera fuera de cámara,
  círculos de4m, FLY, ascenso SPEED de1s, descenso SLOW de1.5s y salida FLY2.
- AmbientSoundManager: dos emisores del00 y once del01. Se conservan WAV,
  volumen, distancia/cajas, pausas aleatorias, bucles y actualización durante
  cinemáticas según sus flags. Otros mapas no se modificaron para instalarlos.

## Hallazgos que no requieren una acción inventada

La animación CRASH1 de MiscStatic96/modelo29 del01 ya está en el recurso
de cinemáticas y en sequence_4.json. La lista anterior que comparaba solo el
rig del mundo la señalaba como ausente; no faltaba en esa secuencia.

El movimiento de Lucas del tutorial utiliza JUMP3/4/5/6 y el Correcaminos
jugable avanza con RUN1. Los clips sueltos JUMP/BEEP no tienen un disparador
confirmado en esas ramas. No se añadieron acciones nuevas por el solo hecho
de encontrar esos nombres en el banco.

## Reproducción

```text
python tools/extract_early_level_polish.py DECOMP PC_LEVELS
python tools/extract_butterflies.py DECOMP PC_LEVELS/Lvl-00
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://tools/build_early_level_polish.gd
godot --headless --path . --script res://tools/build_butterflies.gd -- res://assets/levels/lvl_00/data/butterflies.json
godot --headless --path . --script res://tools/build_run_animations.gd
```

El instalador00 usa `polish_objects.tres`; el mesh anterior sigue disponible
como fuente de materiales para regenerar la separación de los cactus.

## Verificación

- `test_early_level_polish.gd`: cactus, cinco pasos/impacto/disparador aéreo,
  reloj3D/dígitos/tictac, aves en ambos niveles, integración de mariposas y
  emisores ambientales; 0 fallos.
- `test_tutorial_progress.gd`: lecciones, carrera/reintento, checkpoints,
  rocas y continuación del tutorial; 0 fallos.
- `test_puzzle.gd`: balancines y lanzamientos reales del00, botón/puerta y
  bloqueo de carrera; 0 fallos.
- Capturas OpenGL tomadas del juego con `capture_early_level_polish.gd`.
  Las capturas muestran estados de los controladores colocados para revisión;
  no son imágenes generadas ni un recorrido humano completo del nivel.

Presentación verificada: `validation/level00_original_race_watch.png` y
`validation/level01_ambient_bird.png`. También hay capturas de caída, impacto
y reacción de cactus en esa carpeta.
