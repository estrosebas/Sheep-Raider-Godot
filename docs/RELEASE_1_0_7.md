# Ralph Wolf 1.0.7

Aplicación 1.0.7, Android versionCode 7, contenido firmado secuencia 6.
Mantiene Godot 4.7.2, bootstrap ABI 1, la firma de Android y la clave pública
del actualizador. Conserva los guardados existentes.

- Avances del nivel 08: géiseres y remolinos enlazados, paraguas, río helado,
  rescate de Lucas con la grúa, recursos y animaciones originales.
- Mejoras del nivel 07: disfraz, recuperación de ovejas por Sam, navegación
  alrededor del rebaño, bloques sobre raíles y botones.
- Sonidos y atracción de las ovejas, manipulación de minas y salto de Ralph.
- Detalles de los niveles 00 y 01: reloj de carrera, rocas, cactus y aves.
- Banner de portada, imágenes adaptadas a móvil y vistas previas sociales.

El nivel 08 continúa en pruebas. Se mantienen las ayudas de cámara opcionales.
Los creativos de `output/` se excluyen de los paquetes del juego.

La publicación usa rutas nuevas para no sobrescribir la distribución 1.0.6.
Los paquetes y los archivos del sitio se verifican por SHA256 antes de activar
los manifiestos y los enlaces de descarga.

## Publicación verificada — 3 de diciembre de 2026

Compilada desde el commit `18f0ad5`, con los avances de juego de `7b72aa2`.
Distribución local: `builds/distribution/1.0.7`; actualizaciones firmadas:
`builds/updates-1.0.7`. Todos los archivos fueron subidos y sus hashes SHA256
comprobados en el servidor antes de activar la publicación.

- ZIP Windows: 186767030 bytes, CRC válido.
- APK Android: 180422425 bytes, versionCode 7, versionName 1.0.7; firma
  verificada e idéntica a la de 1.0.6.
- Actualizaciones Windows y Android: versión 1.0.7, secuencia 6, firmas RSA
  válidas; ZIP de 168403362 y 168503179 bytes, respectivamente.
- Las versiones nuevas incluyen la secuencia 6 como base y no descargan otra
  vez el mismo contenido. Las instalaciones anteriores pueden recibirla
  mediante el actualizador compatible con ABI 1.
- Godot cargó los niveles 00, 01, 07 y 08 desde ambos paquetes compilados y
  firmados, sin fallos y con cachés/guardados aislados. Es una prueba en el
  motor de Windows del contenido de cada plataforma; queda pendiente probar
  físicamente la APK en un teléfono Android.
- Cuatro pruebas de firma sin fallos. El cliente Godot consultó por HTTPS los
  manifiestos públicos de ambas plataformas y confirmó la secuencia vigente.
- HTML y JS públicos coinciden con el build; WASM, PCK, archivos gzip,
  instaladores y paquetes responden 200 con los tamaños esperados.
- El jugable público arrancó en Edge: fase `ready`, sin errores en consola.
  Captura local: `output/playwright/release107-web.png`.

Se conserva la versión anterior para recuperación. Directorio de despliegue:
`/home/noox/web/sheepraider.nooxtools.me/deployments/1.0.7-aad356110cca`.
Evidencias locales: `validation/release107_*.log`.
