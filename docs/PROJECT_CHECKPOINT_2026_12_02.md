# Avance guardado — 2 de diciembre de 2026

Se versionan los avances de los niveles 00–08, los controladores compartidos,
sus recursos originales importados, las herramientas de extracción y las
pruebas. El nivel 08 continúa en desarrollo; las pruebas automáticas no
sustituyen completar el recorrido jugando.

## Portada pública

Se utiliza el creativo elegido por el usuario, con Ralph de pie junto a la
oveja, como banner completo. Se generan versiones WebP de 1672, 960 y 480 px
y una vista previa social JPEG de 1200 × 675 px. Las etiquetas Open Graph y
Twitter usan esa imagen. El sitio se verificó en 1440 px y 390 px, sin
desbordamiento horizontal y conservando el encuadre completo del banner.

Publicación de portada verificada en https://sheepraider.nooxtools.me/.
Todos los assets públicos coinciden por SHA256 con el paquete local. Las
rutas /play/ y /downloads/latest.json responden 200. Esta publicación
actualiza únicamente la portada; los instaladores y el jugable distribuido
siguen en la versión 1.0.6.

Despliegue conservado para recuperación:
`/home/noox/web/sheepraider.nooxtools.me/deployments/1.0.6-6d1598634fc3`.

## Verificación del avance

Importación del editor Godot 4.7.2 sin errores. Pasan las 14 pruebas:

- test_early_level_polish
- test_tutorial_progress
- test_puzzle
- test_jump_animations
- test_level07_costume_recovery
- test_level07_ice_buttons
- test_level07_ice_rails
- test_level08_foundation
- test_level08_frozen_river
- test_level08_geysers
- test_sam_flock_obstacles
- test_sheep_attraction_audio
- test_shared_items
- test_level06_mines

La revisión detectó que TORNA5 podía terminar un fotograma antes que el
controlador del géiser: la animación avanzaba por reproducción automática y
por el reloj de física. Durante la salida ahora se usa únicamente el reloj
del controlador y se restaura el modo de reproducción al terminar o liberar
al pasajero. La prueba verifica también esa restauración.

Las claves privadas de despliegue y firma permanecen fuera del repositorio.
