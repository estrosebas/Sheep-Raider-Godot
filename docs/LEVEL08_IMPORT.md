# Nivel 08: río helado, grúa y remolinos

## Río y rescate

`original_frozen_river.gd` conecta FrozenRiver (clase 83), Crane104 (clase 82)
y SlidingIceCube85 (clase 79) con los datos extraídos en
`assets/levels/lvl_08/data/frozen_river.json`.

- Trayectoria original de cinco puntos; corriente de 150 cm/s.
- El nivel contiene un solo bloque reutilizable, con intervalo mínimo de 10 s
  para la siguiente entrega una vez que queda libre.
- La grúa reproduce catch/catch1/move/put/back, con variantes para Ralph,
  ovejas y bloques, sonidos y enganche en el joint 13 original.
- Ralph congelado fuera del área de rescate conserva FREEZE1 y el bloque
  AGLACON1 durante 20 s antes del fundido y regreso al checkpoint.
- Dentro del río de Lucas pasa a ser carga; la grúa lo deposita en la orilla
  dentro de AGLACON3. Una pulsación de acción inicia el forcejeo y diez
  adicionales rompen el hielo (FREEZE4/5/6); FREEZE3 termina el temblor.
  Se admiten las acciones de interacción/uso, incluido el botón móvil.
- Las tomas de la grúa respetan la preferencia de ayudas de cámara.

La excepción que reserva el rescate para el río de Lucas es una regla del
port solicitada para este nivel. WaterGeyser conserva sus enlaces nativos,
pero no captura automáticamente a Ralph en las otras aguas heladas.

## Animaciones y diálogos

Fuentes de comportamiento: `src/objects/frozenriver.cpp`,
`src/objects/crane.cpp` y los estados FREEZE de `src/game/wolf.cpp` del decomp.
`extract_frozen_river.py` y `build_frozen_river.gd` regeneran los recursos.

La grúa de este mapa tiene Cine/CineFlag/CineText en 0. Las cuatro secuencias
importadas no tienen voz asociada. No se ha añadido una conversación
inventada: el rescate usa las animaciones y efectos disponibles en los datos.

## Salidas de remolinos

Según GeyserOut::CHARGE y MSG_GEYSER_OUT, TORNA5 se usa para un pasajero
transportado (arg 1); entrar directamente en un chorro activo (arg 0) conserva
la caída normal. La fuerza nativa desplaza al personaje externamente y no
queda como impulso vertical al abandonar el chorro.

El port sincroniza la salida con el revelado del cuerpo y añade una rampa
de 0.45 s para suavizar el empuje. Esta rampa es una adaptación; las cajas,
trayectorias, relación entera de velocidad y límite de 20 m/s son nativos.
Al terminar TORNA5 se restaura fall, sin mantener su último fotograma.

## Verificación

- `test_level08_frozen_river.gd`: muerte fuera del rescate, ciclo de bloques,
  enganche, depósito en orilla, rescate y rotura mediante pulsaciones reales.
- `test_level08_geysers.gd`: enlaces, revelado y escala del cuerpo, empuje
  gradual, salida sin impulso residual, roca tapón, paraguas y cámara.
- `test_level08_foundation.gd`: entidades, suelo, ovejas, buzones y secuencias.
- `test_frozen_water.gd`: regresión del agua helada compartida.

Las comprobaciones son automatizadas; queda la prueba jugable del usuario.
