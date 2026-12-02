# Revisión

Montaje de 34s en seis tomas: gancho de hielo, desactivar mina, liberar a Lucas,
detector, bloque y cierre del nivel nuevo. Se conservan colores y sonidos del juego.
Se eligió una demostración de mecánicas, sin narración inventada ni falsa partida
continua entre niveles. El video anterior queda intacto.

Capturas inspeccionadas individualmente y hoja de revisión a 360px de ancho.
La mina termina SAFE, Lucas se descongela y comienza su cinemática, y el bloque
ocupa el botón real. El código de captura usa guardados aislados.

HyperFrames 0.9.8: comprobaciones finales de lint, runtime, layout, movimiento,
contraste, craft y audio sin errores ni avisos. Se aumentaron a30px las etiquetas
pequeñas; congelado y panorama se marcaron mudos y usan la cama musical.
Los cortes son directos entre tomas reales para conservar el ritmo del minijuego.

La toma más limitada es el pasillo del hielo: su geometría impide una órbita
abierta y el botón queda parcialmente oculto debajo del bloque. La cámara sigue
el movimiento desde el mismo pasillo, manteniendo colisión con el escenario.
Con una toma más larga podría añadirse una vista de la puerta al abrirse.

Audio original capturado por MovieWriter y alineado con el frame de inicio;
Trip_v1 baja durante la voz. Audio medido, no escuchado por el agente.

## Exportación verificada

Archivo final: `renders/ralph-wolf-avance-hielo-tiktok.mp4`.
1080×1920, H.264, 30fps, 1020 fotogramas, AAC48kHz, duración34.000s,
24201181bytes. Se normalizó sólo el audio sin recomprimir el video.
Medición posterior: -16.22LUFS integrados, -1.49dBTP. Voz y efectos presentes.
Se inspeccionó también el fotograma16.5s del MP4 exportado.
Vista previa persistente: http://localhost:3020/#project/ralph-wolf-ice-update

## Revisión 2
Cierre cambiado a «Más niveles pronto». Check sin errores, cierre inspeccionado.
MP4: `renders/ralph-wolf-avance-hielo-tiktok-v2.mp4`;34s,1080×1920.
Se conserva exactamente el audio normalizado de la primera exportación.
