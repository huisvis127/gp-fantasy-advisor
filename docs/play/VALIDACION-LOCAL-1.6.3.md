# Validación local de Polewise car 1.6.3

Revisión: 7 de octubre de 2026. Esta versión aplica la C siguiendo el estilo de
la propuesta `icono-prueba-m-v2.png` de la entrega Polewise Moto indicada por
el titular. La entrega final conecta el proyecto Firebase real; no modifica
la entrega de Moto. Se conserva también la APK inicial sin Firebase.

## Gráficos

- Original con fondo negro, C lima/cian y texto POLEWISE CAR en `assets/branding/`.
- Imagen principal 1024 × 1024; icono de Play 512 × 512 RGB y gráfico 1024 × 500 RGB.
- Cinco tamaños Android de lanzador: 48, 72, 96, 144 y 192 píxeles.
- Cinco tamaños de imagen de arranque, conservando las dimensiones anteriores.
- C adaptativa vectorial con gradiente y C temática monocroma, dentro del círculo seguro 66/108 de Android. La silueta se comprobó también en los recursos compilados del APK.
- Revisión visual del original C y del gráfico de Play. Los PNG conservan la proporción del original, sin recortes.

## Instalador inicial sin Firebase (conservado)

- APK recompilada: `dist/Polewise-car-1.6.3.apk`.
- Nombre: Polewise car. Paquete: `com.polewisecar.fantasy`.
- Versión 1.6.3; código 42; Android mínimo API 26 y objetivo API 36.
- SHA-256: `054DC1160382B538F1268AB08E7EB797419645A4DF6B5A9439E0973939A6F5A1`.
- Firma Android Debug verificada, SHA-256 del certificado `2A34ED4555FF61FF9EFA6B3E963CA69384486A492AA07B2EF0303A24DDCA9BED`. Puede actualizar la 1.6.2 local por compartir paquete y firma.
- Las 15 bibliotecas ELF pasan la comprobación de 16 KB y el APK pasa la alineación ZIP oficial.
- Última pasada de lógica/interfaz antes de este cambio gráfico: 212 pruebas Flutter correctas y análisis sin incidencias. No se repitió esa batería para el cambio de imágenes; se verificó la nueva compilación Android y sus recursos.

## Entrega final con Firebase

- JSON oficial guardado por el titular en `android/app/google-services.json`; proyecto `polewise-car` y cliente `com.polewisecar.fantasy` verificados sin imprimir claves. Analytics aparece habilitado en las integraciones de la consola.
- Gradle fija las tareas Google Services al mismo JSON validado por la preparación de Play. La configuración antigua `android/app/src/google-services.json` se conserva, pero no puede sustituirla. `processReleaseGoogleServices --info` confirma la ruta nueva y los recursos generados confirman el proyecto.
- AAB: `dist/Polewise-car-1.6.3.aab`, versión 1.6.3, código 42. SHA-256: `12BB9877AF048650DD280EC36071FCE6F393FFBCBF239818A92BF6812ED3F60A`.
- Firma JAR verificada con el JDK oficial; un único firmante coincide con el certificado público de subida (SHA-256 `D6705F3AD0B67AAD43C8A19A703F62BFAEF125724E79E105E462BD95AB23C309`), sin entradas sin firmar. Se corrigió el entrecomillado de los argumentos de idioma del verificador en PowerShell.
- Las 15 bibliotecas ELF del AAB pasan la alineación de 16 KB. `bundletool` oficial 1.18.3 valida la estructura del AAB.
- El manifiesto final extraído del AAB confirma paquete, versión, Android mínimo 26 y objetivo 36, `allowBackup=false`, ausencia de `AD_ID` y los tres permisos AdServices. Las ocho etiquetas de recopilación, informes automáticos, ID publicitario y consentimiento predeterminado permanecen en `false`.
- APK universal derivada del AAB con `bundletool`: `dist/Polewise-car-1.6.3-Firebase.apk`. SHA-256: `930E3FE11A4D6FF29DFBEB1E31ED712367736854FB0BC3B9604732982568F41F`. Firma Debug verificada, idéntica a la de las APK locales anteriores. Puede actualizar la 1.6.2/1.6.3 local; no es la firma que usará Play.
- La APK universal pasa ZIP 16 KB y las 15 comprobaciones ELF; metadatos, nombre y actividad de entrada verificados. Los valores Firebase compilados confirman `polewise-car` y coinciden con el ID de app del JSON oficial. La política empaquetada coincide exactamente con el archivo actual y su encabezado usa POLEWISE CAR.
- No se repitió la batería Flutter para los cambios de integración nativa y texto: la evidencia nueva corresponde a compilación, configuración y binarios reales. Las 212 pruebas y el análisis anteriores siguen siendo la referencia de lógica e interfaz, con ese límite.

## Materiales y pendientes

El paquete de Play incluye el AAB comprobado, icono y gráfico, textos, páginas
web, certificado público e inventario de hashes. No incluye configuración JSON,
claves privadas, contraseñas ni la APK local firmada con Debug.

El proyecto Firebase se administra con `lpa198401@gmail.com`; el contacto público
sigue siendo `mayorprietoarenal@gmail.com`. Firebase CLI 15.32.1 está preparada
localmente, sin autenticación ni despliegue de Hosting. No se ha comprobado
recepción de eventos ni realizado pruebas en un dispositivo o en Play. Falta
publicar las páginas, completar formularios/acceso del revisor y realizar las
pruebas de distribución y de consentimiento. No se ha presentado ni publicado
la app. Las comprobaciones de binarios no sustituyen esas pruebas reales.

## Actualización de ficha — 12 de octubre de 2026

La aplicación se creó en Play Console como gratuita, con paquete `com.polewisecar.fantasy`. Textos en español/inglés, icono, gráfico, cuatro capturas, categoría Deportes y contacto guardados. La ficha está lista para enviar a revisión, sin envío ni publicación. El AAB comprobado en este informe no se subió en ese paso. Evidencia en `entrega/SUBIDA-CONSOLE-2026-10-12.md`; no se hicieron nuevas pruebas del binario.
