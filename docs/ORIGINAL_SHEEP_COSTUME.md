# Disfraz de oveja y recuperación de Sam

Fuentes locales: `sdw-decomp/src/game/wolf.cpp` estados0x83/0x84,
`wolf_misc.cpp::Fx6_Start`, `Wolf::Draw`,
`objects/sam.cpp::SnapshotSheepPositions`, `CollectMovedSheep`, `DetectWolf`,
estados PICKUP/LIFT/PUTDOWN y tablas g_samAnimTableCarryOne/CarryTwo.

## Vestirse

El original mantiene STAND0 detrás de ACENSURE; no existe una animación de
brazos vistiéndose separada en estos estados. Se importa el recurso export137:
APPEAR0.85s, cambio al modelo AMCOYO01, DAPPEAR0.35s.
El cartel toma la base de la cámara activa cada frame (pitch/yaw/roll),
independientemente del rumbo de Ralph. Usa el modelo, texturas y clips originales.
La selección normal del inventario y el equipamiento directo utilizan la misma
secuencia, bloqueando controles durante1.2s. Una interrupción limpia el efecto.

## Sam en el nivel07

El modo original0x2000 activa la recuperación de ovejas. El disfraz evita que
Sam trate a Ralph como enemigo; no impide tratarlo como otra oveja.
Se importan CATCHABLESHEEPBOX(+0x08), DONTTRYCATCH(+0x28), PUTSHEEPBOX(+0x48).
Sam revisa cambios XZ en ocho grupos alternos, respeta la caja segura del rebaño,
la zona autorizada y el cono de cabeza (0x71+0x92 para recoger ovejas).
No se añade un raycast de escenario a la recogida: la función original decide
con estas cajas y el cono. Ese raycast extra hacía perder salidas válidas.
Puede elegir un compañero a menos de250unidades(2.5m), dando prioridad a Ralph
como primer transportado si está disfrazado. Si escapan de la zona autorizada
antes de la recogida, se abandona ese objetivo. Mirar hacia otro lado permite
salir sin iniciar esta recuperación; no hay una alarma global al cruzar la zona.

Se usan CARRY1A/B, CARRY3A, WALK4/5, CARRY2A/B y los anclajes nativos14/20.
Sam navega con el controlador existente, recoge hasta dos actores y los devuelve
al punto original. Comienza la recogida a menos de1m para no atascarse contra
las cápsulas de colisión del port. Los actores transportados no colisionan;
se restauran sus colisiones y bases al soltar o reiniciar. Ralph conserva disfraz,
inventario y partida; la recuperación no es una muerte.

## Reproducir y validar

`tools/extract_sheep_costume_mechanics.py DECOMP Levels/Lvl-07`, importar Godot,
`tools/build_sheep_costume_mechanics.gd`. La extracción general de runtime también
conserva las tres cajas para futuras importaciones.

`tools/test_level07_costume_recovery.gd`: secuencia completa, cartel/cámara,
entrada por delante/detrás, zona segura, dos recogidas, manos originales,
devolución y recorrido real con navegación y gravedad.0fallos.
`--capture` genera las imágenes de validación con OpenGL.
`test_shared_items.gd` y `test_sam_leash_and_recovery.gd`:0fallos de regresión.

## Seguimiento y tiempos originales

El balido selecciona únicamente la oveja disponible más cercana. Aunque Wolf
emite MSG_SHEEP_CALL en800unidades, Flock_GetObjNearestAvailableSheep_Vision
limita la adquisición a600(6m) y reserva el líder para una sola oveja.
El seguimiento no caduca a los4s: CALL_WAIT empieza a andar a2m, CALL_FOLLOW
se detiene a1m y mantiene el líder hasta8m y±1.5m de altura, mientras sea
un disfraz de oveja válido. Al perderlo se queda en su posición; se eliminó
el retorno artificial a home. Las balsas mantienen su anclaje independiente.

SetGoalFetch y SetGoalCarry fijan1100unidades/s(11m/s) en el modo0x2000
de este nivel. SetState usa RUN2 sin carga y WALK4/5 a playback0x4000
(con carga), por lo que estas últimas se evalúan a4x. El port usaba2m/s:
se corrigió la velocidad, sin añadir una demora ni ensanchar el cono.
La elección de objetivos mantiene el reparto nativo de índices en8grupos.

Las huellas DAV tienen la punta hacia la parte superior de la textura;
se giraron180grados sobre el suelo para que coincidan con el rumbo de Ralph.
La prueba comprueba sus cuatro orientaciones cardinales.
