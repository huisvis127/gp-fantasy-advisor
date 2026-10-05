# GP Fantasy Advisor

Aplicación Android no oficial para preparar equipos de F1 Fantasy, consultar datos de pista y analizar ligas. Versión actual: **1.5.2+35**. No está afiliada a Formula One Licensing B.V.

## Empezar

Esta carpeta es la única raíz del proyecto. Abre aquí el editor y ejecuta los comandos desde aquí.

Requisitos: Flutter **3.44.8** (Dart incluido), Java 17 o compatible, y Android SDK. La aplicación funciona desde Android 8 (API 26); para compilar se necesita la API indicada por Flutter, actualmente 36.

```bash
flutter pub get
flutter analyze
flutter test
node --test test/data/capture_league_limit_test.cjs
flutter build apk --release
```

La APK se genera en `build/app/outputs/flutter-apk/app-release.apk`. La copia local entregada está en `dist/GP-Fantasy-Advisor-1.5.2.apk`. Los instaladores quedan fuera de Git; el repositorio contiene el código fuente.

## Diseño compartido

La [guía de diseño F1](docs/design/GUIA-DISENO-F1.md) define los tokens de claro/oscuro, componentes, tipografía Barlow incluida en la APK e identidades deportivas de 2026. Las auditorías de esa carpeta recorren todos los bloques de pantalla. La galería de widgets se genera con `flutter test test/design/visual_review_gallery_test.dart`; su cobertura y límites se documentan en [verificación visual](docs/design/VERIFICACION-VISUAL.md).

La [corrección 1.5.2](docs/design/CORRECCION-RESUMEN-CAPTURA.md) rehace la clasificación de Inicio a partir de la comparación de las APK en teléfono y corrige la importación de capturas sin token legible. La captura muestra progreso y errores, conserva la jornada actual y recupera por separado las alineaciones de la última carrera completada.

## Funciones actuales

- **Resumen y análisis:** próximo GP, sincronización, resumen del último GP de la liga capturada y sus picks disponibles, estados DSQ oficiales y posiciones esperadas de clasificación, carrera y Sprint cuando corresponde.
- **Fantasy:** cinco pilotos y dos constructores, equipo personal e ideal con ×2, variaciones publicadas de precios separadas de estimaciones, plan de tres GP, chips F1, historial personal y trayectoria virtual independiente del asesor. Banco y dos o tres cambios gratuitos según la cuenta; la disponibilidad se confirma manualmente en Mi equipo. La trayectoria del asesor usa capturas reales antes del cierre, conserva su banco y no activa chips automáticamente.
- **Circuito:** agenda en hora local, consulta de otros GP conservando el activo, últimos ganadores, constructores dominantes, récord de vuelta con fuente oficial, resultados y mapa de puntos del Mundial oficial.
- **Liga:** clasificación, evolución, medallero y diferenciales. Se admiten ligas de hasta **20 equipos**. Las ligas mayores aparecen bloqueadas: no se pueden seleccionar ni descargar su historial o alineaciones. Si falta el tamaño, se comprueba la clasificación antes de continuar. La captura solicita solo la liga activa y su historial de forma secuencial. Cada equipo puede elegir entre **40 colores (20 neón y 20 normales)**, combinados en la paleta y guardados por liga y equipo. El color se aplica a la clasificación, leyendas, gráficas, medallero y detalle desplegable. El detalle muestra pilotos, constructores, multiplicadores y puntos del fin de semana, separados del total de temporada.
- **Ajustes:** modo claro u oscuro, idiomas, sincronización, recordatorios configurables con vista previa y diagnóstico local opcional de pestañas utilizadas y problemas. El diagnóstico puede exportarse o borrarse; no se envía a un servidor. La apariencia se conserva entre sesiones.

El alcance aprobado y las limitaciones de esta versión están en [el plan de entrega](docs/plans/2026-10-05-funciones-aprobadas-f1.md). No se han modificado funciones de MotoGP.

## Dónde está cada cosa

```text
lib/                  aplicación Flutter
  core/               tema, preferencias, proveedores y alertas
  data/               APIs, persistencia y repositorios
  domain/             modelos, predicciones y optimizadores
  ui/                 pantallas y componentes
android/              configuración y recursos Android
assets/               reglas, pesos, catálogos e icono
test/                 pruebas de interfaz, lógica, APIs y persistencia
tools/                scripts de calibración y backtesting
docs/                 índice, planes, informes y especificación histórica
.github/workflows/    verificaciones y compilación en GitHub
dist/                 APK local actual; ignorada por Git
.local/               archivo local de material anterior; ignorado por Git
```

Consulta el [índice de documentación](docs/README.md) y la [guía de herramientas](tools/README.md). `lib/data/db/database.g.dart` es código generado necesario para la base de datos y se mantiene en Git. Al modificar las tablas, regenera con:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Git y GitHub

Repositorio: [huisvis127/gp-fantasy-advisor](https://github.com/huisvis127/gp-fantasy-advisor).

Trabaja en ramas y envía los cambios mediante una pull request a `main`. Las ramas antiguas se conservan como historial; no representan carpetas adicionales de la aplicación. GitHub comprueba el código y las pruebas y genera una APK descargable en los artefactos de la ejecución.

```bash
git status
git switch -c feature/nombre-del-cambio
git add <archivos>
git commit -m "Describe el cambio"
git push -u origin feature/nombre-del-cambio
```

`.gitignore` excluye compilaciones, cachés, capturas locales, instaladores, sesiones del editor y credenciales.

## Firma y distribución

La numeración de Android (`versionCode`, después de `+` en `pubspec.yaml`) debe superar todas las APK distribuidas anteriormente. La versión 1.4.4 usaba código 32 y 1.5.0 usaba 33; 1.5.1 usaba código 34; la actual 1.5.2 usa código 35. Antes de entregar una APK, verifica la firma y prueba la actualización sobre una versión anterior, además de comprobar que la copia de `dist/` coincida con la compilación.

Sin `android/key.properties`, la APK de release se firma con la clave de desarrollo y sirve para instalación y pruebas locales. Para Google Play, configura una clave de subida privada con `android/key.properties.example` como referencia y genera:

```bash
flutter build appbundle --release
```

El paquete queda en `build/app/outputs/bundle/release/app-release.aab`. Las claves, contraseñas y `key.properties` no se suben a Git.

## Datos

Jolpica proporciona calendario y resultados; los feeds oficiales de F1 Fantasy aportan precios y puntos; OpenF1 aporta datos de sesiones. La contraseña se introduce en la web oficial embebida, y la sesión privada se guarda cifrada en el dispositivo. Si una fuente falla, se conserva la caché disponible. La puntuación en directo y las estimaciones de precios se indican como provisionales.

La validación histórica y sus limitaciones están documentadas en [los informes](docs/README.md). El acceso oficial y las notificaciones requieren comprobación adicional en un teléfono real.

Después de instalar una actualización, usa **Liga → Actualizar** para capturar las alineaciones de los equipos visibles. Solo se muestran las alineaciones que permite consultar la web oficial; si falta acceso o puntuación del GP capturado, el detalle lo indica sin sustituir los puntos por el total de temporada. La captura solicita como máximo 20 equipos con tres peticiones simultáneas.

La proyección Fantasy suma clasificación, carrera y Sprint cuando corresponde, con el ×2 del piloto elegido. Es una estimación parcial: no predice adelantamientos, posiciones ganadas, Driver of the Day ni puntos de paradas en boxes. La pantalla muestra la etapa de datos (pre-finde o prácticas disponibles) y explica fallos de sesiones. Un fallo de FP2/FP3 conserva las métricas válidas de las otras prácticas; las respuestas vacías no bloquean posteriores actualizaciones.

La clasificación de liga se refresca desde el feed oficial y cruza GUID, identificadores sociales y número de equipo sin contar alias como miembros nuevos. Las capturas anteriores con estructura `current/rounds` siguen siendo legibles. El icono verde neón de Polewise se conserva en todos los tamaños y en los recursos adaptativos de Android.

Los cálculos de equipo ideal, cambios, estrategia y revisión se ejecutan en un isolate, con una sola optimización simultánea. Las pestañas se cargan al visitarlas. Si Jolpica y OpenF1 discrepan sobre el país de un GP y el filtro de país responde 400/404, se consulta el índice del año y se seleccionan únicamente las prácticas terminadas dentro de la ventana de ese GP.
