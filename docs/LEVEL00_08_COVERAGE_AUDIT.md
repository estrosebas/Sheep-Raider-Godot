# Auditoría de animaciones y controladores: niveles 00–08

Fecha: 01/12/2026. Comparación con los WAR originales de PC, las clases del
decomp y las escenas realmente instanciadas en Godot. No es un recorrido
jugable completo ni certifica todos los estados de cada controlador.

Actualización: los pendientes principales del00 y el ave del01 ya se han
implementado. Ver `LEVEL00_01_POLISH.md` para los cambios, pruebas y capturas.
La tabla de pendientes conserva la fotografía inicial de esta auditoría;
esa actualización también aclara el falso positivo CRASH1 del01.

## Salto simple: corregido en esta revisión

El controlador compartido no recorría las fases del salto: al terminar la
subida pasaba directamente a FALL1 y dejaba JUMP2 sin usar. El salto normal
dependía además del banco antiguo, sin el tratamiento de rotaciones, escala
y tiempos de los importadores actuales.

Se extrajeron JUMP0, JUMP1, JUMP2, JUMP3, RECEPT1 y RECEPT2 directamente del
WAR del 01. `original_jump_animation.gd` conecta preparación → subida →
cúspide → caída, distingue el doble salto y reproduce sus señales de sonido.
El aterrizaje usa RECEPT2 parado y RECEPT1 en movimiento. Todos los niveles
usan el mismo RalphController y la misma biblioteca.

Se conserva la trayectoria y respuesta física actual del port: no se añadió
la espera en suelo de JUMP0 del original. La preparación visual acompaña los
primeros 50 ms del despegue. Los saltos con oveja, disfraces, paraguas y vuelos
dirigidos mantienen sus controladores propios; no se sustituyen por este.

## Cobertura comprobada

| Carpeta / escena | Numeración original | Entidades originales / locales |
|---|---|---:|
| lvl_00 | Tutorial | 66 / 66 |
| lvl_01 | 01 | 99 / 99 |
| lvl_02 | 02 | 97 / 97 |
| lvl_03 | 03 | 85 / 85 |
| lvl_04 | 04 | 72 / 72 |
| lvl_05 | B1 | 74 / 74 |
| lvl_06 | 05 | 67 / 67 |
| lvl_07 | 06 | 75 / 75 |
| lvl_08 | 07 | 111 / 111 |

Son 746 registros, con coincidencia de recurso y clase. Tener el registro o
la malla no equivale a ejecutar su comportamiento. La numeración del port
sigue la carpeta; B1 desplaza los nombres de los niveles posteriores.

## Pendientes confirmados por nivel

Los sonidos ambientales de zona se detallan después y afectan a los nueve
mapas. Esta tabla enumera el resto de los faltantes específicos.

| Escena | Pendiente | Qué existe actualmente | Qué falta |
|---|---|---|---|
| 00 | 3 mariposas y Bird94 | Geometría/entidades del tutorial | Instalar su vuelo ambiental, zonas de aparición y salida. Butterfly está implementado para el 01, pero no instalado aquí. |
| 00 | 13 cactus | Mallas y colisión; Ralph puede chocar | Controlador Cactus::MSG_BUMP y BOOM. El original reacciona si Ralph está a menos de 400 unidades. STAND1/BOOM no están en un rig activo del tutorial. |
| 00 | 3 rocas que caen | TutorialProgress activa colisión, desplaza las rocas y reproduce impacto | Reemplazar el desplazamiento por pasos por FALL1/STAND1/STAND2 del modelo original. Es una implementación parcial, no una mecánica ausente. |
| 00 | Watch78 de la carrera | La carrera y su cuenta atrás funcionan con un Label | Modelo ATIMER01, DEFAULT/ON, marco/dígitos y controlador de tictac del reloj original. |
| 00 | Variantes secundarias de Lucas y Correcaminos | Introducción, carrera y diálogos conectados | JUMP de Lucas y BEEP del Correcaminos no aparecen en sus rigs activos. Revisar sus disparadores antes de incorporarlos; no asumir que toda variante almacenada se usa. |
| 01 | Bird87 | Registro importado; el importador lo omite del mundo | Controlador Bird y FLY/FLY2/SLOW/SPEED. Las tres mariposas de este mapa sí tienen controlador. |
| 01 | Variante CRASH1 de un MiscStatic | Modelo genérico | Hay un clip sin extraer en ese rig. Falta confirmar si una secuencia o mensaje de este mapa lo utiliza. |
| 02 | 3 mariposas y Bird100 | Mariposas como actores genéricos; ave omitida | Vuelo, aparición/salida y zonas. FLY2 de su modelo de mariposa tampoco está en el rig local. |
| 03 | 3 mariposas y Bird118 | Rigs importados para mariposas; ave omitida | Sus controladores ambientales. Tener todas las animaciones del modelo en este mapa no las activa. |
| 03 | Vuelo dirigido de Ralph | Balancín y lanzamiento funcionan; usa jump | Revisar y conectar la pose SEESAW para trayectoria, en lugar del salto simple. También afecta al tutorial y a otros vuelos que usen la misma sustitución. |
| 04 | 5 peces decorativos | Fish76/83/84/85/88 tienen todas sus animaciones, pero permanecen en default | Fish::Update: desplazamiento, SWIM → SWIM3 → SWIM2 y regreso cuando queda fuera de pantalla. Los dos tiburones sí tienen IA independiente. |
| 04 | Hojarasca del toro | Controlador de ruido, límites y aviso al toro | Defecto visual conocido de caras/materiales. Se mantiene el original y el TODO del laboratorio, como se acordó. No falta el controlador. |
| B1 / lvl_05 | 3 peces decorativos | Fish87/89/91 en default | Mismo controlador Fish del 04. |
| B1 / lvl_05 | Firefly88 | Rigs y clips importados; actor genérico | Ciclo MOVE → MOVE1 → MOVE2 con repetición y pausas originales de 1–3 segundos. No confundir con Leaf119, que sí tiene controlador. |
| B1 / lvl_05 | Variantes de locomoción y vuelo | Lianas, elástico y catapulta jugables | Revisar ELASTAND/ELASWALK para caminar en una zona de escalada, y SEESAW para vuelo. ELASTAND no es automáticamente una pose del elástico: el descriptor original lo asocia a CLIMBBOXWALK. |
| 05 / lvl_06 | Variantes secundarias de Ralph | Minas, cables, secador, deshielo de Lucas, diálogos, balancines y pendiente conectados | Revisar variantes de muerte/carga y FREEZE2; no encontré otra entidad mecánica nueva que siga como decoración sin controlador. Esto no certifica todas sus ramas. |
| 06 / lvl_07 | MirrorManager91 | Suelo y objetos visibles con el shader actual | Reflejos originales sobre el plano de hielo para los objetos de sus listas. No hay controlador equivalente instalado. |
| 06 / lvl_07 | Deslizamiento de Ralph sobre hielo | Pendientes con SLIDE3/SLIDE4; bloques con movimiento propio | SKID_ICE y variante con carga SLIDE5/SLIDE6 no están en el jugador. Falta distinguir el derrape sobre hielo del deslizamiento por pendiente y comprobar las superficies que lo activan. |
| 07 / lvl_08 | Variantes de remolino | Succión, transporte, salida y empuje implementados | Revisar TORNA1/TORNA2 frente a TORNA4/TORNA5 usados por el port, y la rama congelada WHIRL1/WHIRL2 con su bloque. No están importadas en el jugador compartido. |
| 07 / lvl_08 | Excepción del río de Lucas | Congelación, bloques consecutivos, grúa y rotura en la orilla conectados | Fuera del rescate se aplica la muerte solicitada. La absorción de Ralph congelado por WaterGeyser está deliberadamente desactivada en el port; no es una rama fiel al original. |

## Controladores generales pendientes

### AmbientSoundManager: 57 entidades

No hay adaptación de `src/objects/ambient_sound.cpp` ni nodos equivalentes en
las escenas. Música, voces y efectos de personajes sí existen; faltan los
bucles o sonidos aleatorios activados por distancia/cajas, volumen y pausas
de cada emisor ambiental.

| Escena | Emisores |
|---|---:|
| 00 | 2 |
| 01 | 11 |
| 02 | 8 |
| 03 | 5 |
| 04 | 7 |
| B1 / lvl_05 | 9 |
| 05 / lvl_06 | 7 |
| 06 / lvl_07 | 2 |
| 07 / lvl_08 | 6 |

### Visibilidad, activación y colores

- VisibilityManager y ObjectManager no tienen su lógica nativa de zonas y
  listas. En general el port conserva los objetos activos/visibles. Es una
  diferencia de presentación y coste de actualización, no una puerta o
  misión que falte necesariamente. ObjectManager aparece en 04 y 08.
- FogManager está sin adaptar en ocho de los nueve mapas (todos salvo 07).
  Su nombre no significa que haya que añadir niebla genérica: este código
  establece colores de agua/pausa y alterna color de fog en ciertos mensajes.
  El fondo, agua y shader actuales cubren parte de la presentación, pero no
  constituyen la adaptación de ese manager.
- MirrorManager del 07 y los tres del plató requieren un sistema de reflejos
  de objetos/plano; no basta con poner el material brillante.
- MapLocation/CreditsManager no se pueden dar por portados solo por tener sus
  registros. Quedan como revisión de infraestructura/HUD; no se contabilizan
  como una mecánica jugable nueva ausente de estos mapas.

### Disfraces y variantes de movimiento

CostumeVisual sigue escogiendo un único jump durante JUMP y fall durante
FALL. Los bancos BUSH/SHEEPCOSTUME/GHOSTCOSTUME tienen estados dedicados de
salto en el original. Falta comprobar y conectar sus fases con cada rig;
la corrección de esta revisión es del Ralph normal.

También hay ramas de reacción, caída/muerte y carga que el controlador actual
resuelve con una animación común. Importar sus nombres no sería suficiente:
hay que vincularlas a su modo y condición, conservando las reacciones de Sam,
oveja cargada, lianas y lanzadores que ya funcionan.

## Mecánicas que sí están conectadas

La inspección de escenas y scripts encontró adaptadores activos para las
entidades principales: rocas, balancines, botones, elevadores, puentes,
buzones/cajas, lechugas, perfumes, arbustos, escondites, elástico, flauta,
toros, tiburones, pirañas, balsas, plataformas móviles, catapultas, minas,
secador, hielo rompible, nieve/huellas, bloques, grúa y remolinos.

No se marcaron erróneamente como ausentes estos casos delegados:

- SecretDoor del 02: OriginalWeightedPlatform mueve puerta y colisión.
- Piranhas: OriginalLevelEnvironment gestiona movimiento y ataque.
- Lucas: los actores genéricos reciben acciones de DaffyLessons/cinemáticas.
- IceCube del 06: adaptador de deshielo y secuencia de Lucas.
- GeyserIn/Out/WaterGeyser y Crane/FrozenRiver: redes/controladores compartidos.
- Cámara: OriginalCameraZones y adaptadores de lanzamiento; la preferencia
  de ayudas no equivale a que falten los datos.

En el plató están conectados puertas, desbloqueo, estado de nivel, llegada de
ovejas, contador, público, Lucas en reposo y pedestales/bonificaciones. La
memoria se adapta al guardado del port; no se emula una Memory Card física.
Su revisión de este informe es de scripts; no se hizo una auditoría de cada
cinemática y estado del Scene.WAR como en el inventario de los nueve niveles.

## Prioridad propuesta para completar fidelidad

1. Sonidos ambientales por zonas y Bird/Butterfly compartidos. Mejoran varios
   mapas con el mismo trabajo.
2. Fish/Firefly del 04 y B1; reacción de cactus y Watch del tutorial.
3. Poses de trayectoria, variantes de disfraces y derrape sobre hielo.
4. Rama congelada de remolinos y variantes de agua/carga/muerte.
5. Reflejos y gestores de visibilidad/activación/colores.

## Inventario de clips sin importar en el jugador compartido

Estos nombres existen en el banco de Ralph de cada WAR y no están en los
JSON consumidos por su controlador. Es un inventario de recursos pendientes
de clasificar, no una afirmación de que todos se usen durante ese nivel.
`JUMP` es un clip distinto de JUMP0/1/2/3, ya conectados. Algunas variantes
pueden estar en actores de cinemáticas o resolverse mediante otro clip.

| Carpeta | Clips nativos ausentes del jugador compartido |
|---|---|
| lvl_00 | `ANVIL1`, `SEESAW`, `SQUASH2`, `STRIKE4`, `TAKE1` |
| lvl_01 | `DEAD2`, `EXPLOSM1`, `JUMP`, `PUNCH4`, `PUNCH5`, `PUT2`, `SQUASH1`, `SQUASH2`, `STAND4`, `STRIKE3`, `STRIKE4`, `TAKE1` |
| lvl_02 | `ANVIL1`, `DEAD2`, `DIVE1`, `EXPLOSM1`, `HYPNO1`, `JUMP`, `LUGE1`, `PUT2`, `SNOW1`, `SNOW2`, `SNOW3`, `SNOW4`, `SNOW5`, `SNOW6`, `SQUASH1`, `SQUASH2`, `STAND4`, `STRIKE3`, `TAKE1`, `TORNA1`, `TORNA2`, `UPH1`, `WALKH1` |
| lvl_03 | `DEAD2`, `EXPLOSM1`, `HYPNO1`, `JUMP`, `PUT2`, `SEESAW`, `STAND4`, `STANDYES`, `STRIKE3`, `STRIKE4`, `TAKE1`, `UPH1`, `WALKH1` |
| lvl_04 | `DEAD2`, `DIVE1`, `HYPNO1`, `JUMP`, `PUT2`, `STAND4`, `STRIKE3`, `TAKE1`, `UPH1`, `WALKH1` |
| lvl_05 | `DEAD2`, `DIVE1`, `ELASTAND`, `ELASWALK`, `EXPLOSM1`, `JUMP`, `JUMPB`, `JUMPS1`, `PUT2`, `SEESAW`, `SNEAKS1`, `SQUASH1`, `SQUASH2`, `STAND1S1`, `STAND1S2`, `STAND4`, `STANDV1B`, `STANDYES`, `STRIKE3`, `TAKE1`, `THROW` |
| lvl_06 | `DEAD2`, `EXPLOSM1`, `FREEZE2`, `JUMP`, `PUNCH4`, `PUNCH5`, `PUT2`, `STAND4`, `TAKE1` |
| lvl_07 | `DEAD2`, `EXPLOSM1`, `JUMP`, `PUT2`, `SLIDE5`, `SLIDE6`, `STAND4`, `STRIKE3`, `STRIKE4`, `TAKE1` |
| lvl_08 | `DEAD2`, `DIVE1`, `FREEZE2`, `JUMP`, `PUT2`, `SAND1`, `SEESAW`, `SQUASH1`, `SQUASH2`, `STAND4`, `STRIKE3`, `TAKE1`, `TORNA1`, `TORNA2`, `UPH1`, `WALKH1`, `WHIRL1`, `WHIRL2` |

El JSON de auditoría también enumera por modelo los clips no presentes en
los rigs de objetos. Sigue las rutas efectivas de los recursos compartidos
para no contar como ausentes los buzones, el cohete o la oveja del tutorial.

## Método y límites

`tools/audit_level_runtime.gd` instancia 00–08 con guardados temporales y
registra scripts, rigs y animaciones. `tools/audit_level_coverage.py` compara
746 registros y las tablas nativas de animación con las rutas actuales,
incluidos los recursos compartidos del tutorial.

Resultados detallados: `validation/level_runtime_inventory.json` y
`validation/level_coverage_audit.json`. Conservan IDs y rutas para revisar cada
hallazgo. Las cifras de clips no son porcentajes de juego completado:
algunos bancos contienen variantes antiguas, alternativas o de otras ramas.
La presencia de una animación tampoco demuestra que se ejecute.

Los enums del decomp y las tablas de animación del PC no conservan siempre
los mismos índices/nombres entre bancos. Las variantes señaladas para
revisar (por ejemplo TORNA o ELASTAND) requieren resolver esa correspondencia
y el estado llamador antes de sustituir una animación que ya funciona.

## Verificación de los cambios del salto

- `test_jump_animations.gd`: secuencia nativa, doble salto, caída desde borde
  y dos aterrizajes; 0 fallos.
- `test_air_obstacles.gd`: trayectoria, aterrizaje, carrera, choques y vacío;
  0 fallos.
- `test_coyote_time.gd`: salto desde borde y segundo salto; 0 fallos.
- `test_level04_water_exit.gd`: salida del agua, doble salto y regreso a
  superficie/suelo; 0 fallos.
- `test_shared_items.gd`: interacciones compartidas; 0 fallos.
- `test_elastic_level05_clock.gd`: elástico, acceso al reloj y salida por
  lianas; 0 fallos funcionales. El proceso informa recursos pendientes de
  liberar al cerrar esta prueba; no es una validación de ausencia de fugas.

Fuentes contrastadas: `wolf.cpp`, `wolf_move.cpp`, `bird.cpp`, `butterfly.cpp`,
`fish.cpp`, `firefly.cpp`, `cactus.cpp`, `watch.cpp`, `ambient_sound.cpp`,
`objectmanager.cpp`, `visibilitymanager.cpp`, `mirrormanager.cpp`,
`fogmanager.cpp`, y sus equivalentes actuales en scripts.
