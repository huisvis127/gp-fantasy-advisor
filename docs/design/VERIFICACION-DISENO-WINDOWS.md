# Verificación visual en Windows

La prueba `Shell de Windows: encaja en escritorios y conserva navegación` de
`test/design/visual_review_gallery_test.dart` fija el tema de plataforma Windows
y revisa el shell en 1280 × 800, 1024 × 768 y 800 × 600 px. En cada tamaño abre
Resumen, Análisis, Fantasy, Grandes Premios, Liga y Campeonato; comprueba que
cada pantalla muestra su contenido principal, que la pestaña activa se anuncia
como seleccionada y que Flutter no informa errores de layout.

Los datos de carrera, calendario, predicciones, liga, equipo ideal y campeonato
se sustituyen por fixtures deterministas. La prueba captura Resumen en modo
oscuro para las tres medidas y en modo claro a 1280 × 800. Las imágenes se
generan en `design-previews/` y no se incluyen como fuentes de la aplicación.

Ejecutar la prueba:

```powershell
flutter test test/design/visual_review_gallery_test.dart --plain-name "Shell de Windows"
```

Las capturas usan el mismo tema, tipografía y navegación de seis pestañas que
Android. Son renderizados de widgets con tamaños de escritorio y tema Windows;
no sustituyen una comprobación manual del ejecutable en Windows.
