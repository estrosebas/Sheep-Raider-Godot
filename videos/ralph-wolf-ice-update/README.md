# Avance del proyecto: hielo y bombas

Video vertical para TikTok, 1080×1920, 30fps, 34 segundos.

- Grabación reproducible: `python videos/ralph-wolf-ice-update/capture.py --godot RUTA_CONSOLA_GODOT` desde la raíz del juego.
- Cámaras y controladores reales: `tools/capture_ice_update.gd`.
- Composición editable: `index.html` y `compositions/`.
- Vista previa persistente: `npx hyperframes@0.9.8 preview --background`.
- Validación: `npm run check`.
- Exportación: `npm run render -- --quality high --output renders/ralph-wolf-avance-hielo.mp4`.

Las capturas usan directorios de guardado aislados y no modifican la partida.
Los MP4 y WAV están fuera de Git por la política general del proyecto.
Música Trip_v1 y efectos/voz originales del proyecto. No se publica en redes automáticamente.
La CLI de esta composición se actualizó desde 0.8.157 a 0.9.8; la presentación anterior se conserva.

Entrega final normalizada: `renders/ralph-wolf-avance-hielo-tiktok.mp4`.
