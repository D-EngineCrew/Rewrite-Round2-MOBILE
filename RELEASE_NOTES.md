# Rewrite Round 2 APK (Release)

Port Android del mod **Rewrite Round 2** (Sonic Round 2) sobre Psych Engine 1.0.4 Mobile. Archivo: `Rewrite.apk`.

## Agregado
- El botón **atrás (triángulo)** de Android ahora funciona: en los menús vuelve a la pantalla anterior y dentro de una canción pausa el juego.
- Fondos en bucle (nubes rojas, fondo del "la la la") que Trinity necesita: sin ellos se cortaba el script y faltaban escenas.
- Al terminar Trinity se muestran los **créditos finales**.
- Búsqueda de archivos sin distinguir mayúsculas (Android sí las distingue): arregla personajes como `BfMonitor` y `BflordXB`.
- Archivos de diagnóstico en la carpeta `crash`: `script-errors.txt` (errores de scripts) y `trail.txt` (últimos eventos, sprites y memoria usada).
- Ventana simulada de PC (820 de ancho) sobre tu fondo de pantalla, con movimientos, temblor y recorte.
- Menús propios del mod, dificultades Easy / Normal / Hard y Opciones al final.
- Control táctil por gestos en los menús (deslizar para mover, tocar para aceptar, dos dedos para volver).

## Arreglado
- Shaders que no compilaban en Android y cerraban el juego en Trinity y Thriller Gen.
- Cierre al pausar; pantalla pequeña al reiniciar; posición de la animación de muerte.
- Pantalla de resultados ("Press space") ahora se puede tocar.
- Ventana que se quedaba corrida después del aviso de FNF pirata en Trinity.
- Videos de Trinity cargados bajo demanda y con el nombre correcto (antes cerraban la app o salía una pantalla gris).
- Posición de las flechas dentro de las canciones.
- Optimización: el código de scripts ya no se vuelve a analizar en cada cuadro y el recorte usa una sola máscara.

## Quitado / cambiado
- Flechas del oponente desactivadas por defecto.
- Los textos rojos de error ya no salen en pantalla (se guardan en `crash/script-errors.txt`).
- El hitbox de las canciones ya no se dibuja (sigue recibiendo toques).
- Semanas por defecto de Psych Engine quitadas.
- Los botones blancos de flechas se reemplazaron por gestos.

## Puede faltar o fallar (conocido)
- Trinity puede ir con lag en celulares de gama baja. Prueba en Opciones > Gráficos: Shaders apagado, Low Quality activado, Framerate en 30.
- Las escenas de Trinity (Rewrite agarrando a Boyfriend 3D, Rewrite corriendo, Rewrite sobre tu fondo, cambios de personaje, créditos) se acaban de activar y **no se han probado todas**.
- Efectos exclusivos de Windows (barra de tareas, etc.) se ignoran.
- El permiso de "mostrar sobre otras apps" no tiene efecto todavía.
- Si algo falla, manda los `.txt` de la carpeta `crash`.
