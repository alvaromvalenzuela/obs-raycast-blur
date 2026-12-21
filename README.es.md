[English](README.md) · **Español**

# Privacidad de Raycast para OBS en Windows

El filtro sigue las ventanas visibles de Raycast en una captura de pantalla y desenfoca los resultados. El buscador queda visible y puedes seguir leyendo los resultados en el escritorio. El filtro actúa en la vista previa y en todas las salidas de OBS que utilicen esa fuente, incluidas grabaciones y emisiones.

## Demostración

https://github.com/user-attachments/assets/9d6589b4-8845-484d-acf2-6b7c71e0b26e

## Instalación

1. Guarda `raycast.lua` y `raycast.effect` juntos en una carpeta permanente.
2. En **OBS → Herramientas → Scripts**, pulsa **+** y selecciona `raycast.lua`.
3. Abre **Filtros** en la fuente **Captura de pantalla** del monitor donde utilizas Raycast. En **Filtros de efecto**, añade **Raycast Privacy**. Colócalo antes de cualquier filtro que recorte o cambie las dimensiones de la imagen. Puedes escalar o mover la fuente dentro de la escena.
4. Si capturas el monitor principal, deja **Monitor X Origin (physical pixels)** y **Monitor Y Origin (physical pixels)** en cero. En otro monitor, introduce su posición en píxeles físicos en el escritorio de Windows. El registro de OBS muestra la posición como `pos={x, y}` junto al nombre de cada monitor. Añade el filtro a cada fuente de captura independiente que quieras proteger.

## Ajuste y comprobación

Abre Raycast con una búsqueda de prueba y revisa la vista previa de OBS. El filtro muestra sus ajustes en inglés incluso si usas OBS en español.

- **Visible Header Height (px at 100% scaling)** controla la altura de la franja visible sobre el desenfoque. El valor inicial es de 56 píxeles al 100 % de escala. Auméntalo si el desenfoque corta el texto del buscador. Ponlo a cero para ocultar también lo que escribes.
- **Blur Radius (px at 100% scaling)** controla la intensidad del desenfoque. Auméntalo si todavía puedes leer los resultados.

Graba una prueba con datos ficticios. Abre Raycast, cambia la búsqueda y ciérralo varias veces. Revisa el vídeo fotograma a fotograma durante las transiciones. El filtro conserva la última máscara durante unos 150 ms al cerrar para cubrir fotogramas de captura retrasados. La detección de ventanas y la captura de imagen tienen tiempos independientes y algún fotograma podría mostrar contenido legible, especialmente durante aperturas y movimientos.

Diseñado para captura de pantalla SDR en Windows de 64 bits. La detección usa las ventanas visibles de Raycast.exe y sus límites en pantalla. El desenfoque reduce la legibilidad y el tamaño y contraste de los elementos afectan al resultado.

## Contribuciones y soporte

Este proyecto se ofrece tal cual para uso personal y público. Por el momento, no se aceptan contribuciones externas, propuestas de nuevas funciones ni solicitudes de soporte.
