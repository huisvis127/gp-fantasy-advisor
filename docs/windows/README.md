# Paquetes de Windows

La compilación de Windows genera dos archivos en `dist/windows/`:

- `PolewiseCar-1.6.4-windows-x64-portable.zip` contiene la compilación de Flutter. Extrae la carpeta completa y ejecuta `PolewiseCar.exe`. No requiere instalación, pero esta versión portable no puede programar recordatorios de cierre: Windows exige identidad de paquete para las notificaciones toast programadas.
- `PolewiseCar-1.6.4-windows-x64-unsigned.msix` es un paquete MSIX sin firmar, con identidad de paquete y el CLSID de activación toast configurado en la aplicación. Es el paquete previsto para probar los recordatorios programados.

## Requisitos

Instala Flutter, el SDK de Windows 10/11 y Visual Studio 2022 o Visual Studio Build Tools con la carga de trabajo **Desarrollo para el escritorio con C++**. Asegúrate de incluir:

- Las herramientas de compilación MSVC para x64/x86 y CMake para Windows.
- El componente **C++ ATL para las herramientas v143 más recientes (x86 y x64)**, con el ID `Microsoft.VisualStudio.Component.VC.ATL`. ATL es un componente opcional y el complemento de notificaciones nativo lo necesita; la carga de trabajo de escritorio de C++ por sí sola puede no instalarlo. Puedes verificar la instalación comprobando que exista `VC\Tools\MSVC\<versión>\atlmfc\include\atlbase.h` dentro de la carpeta de Visual Studio.
- El SDK de Windows, que proporciona `MakeAppx.exe`.

Microsoft enumera el componente ATL en la [referencia de cargas de trabajo e ID de componentes de Visual Studio Build Tools](https://learn.microsoft.com/en-us/visualstudio/install/workload-component-id-vs-build-tools?view=visualstudio).

## Crear los paquetes

Desde PowerShell, ejecuta:

```powershell
.\tools\build-windows-release.ps1 -FlutterExecutable 'D:\ruta\a\flutter\bin\flutter.bat'
```

El script lee la versión desde `pubspec.yaml`, busca `MakeAppx.exe` en el SDK y copia los archivos x64 del runtime de Visual C++ (`msvcp140.dll`, `vcruntime140.dll` y `vcruntime140_1.dll`) desde la distribución de Visual Studio si faltan en la salida de Flutter. Si el SDK está en una ubicación no estándar, indica su ruta con `-MakeAppxExecutable`. El script compila `windows --release`, prepara la carpeta de salida, genera los logotipos MSIX desde `assets/app_icon.png` y crea el paquete con MakeAppx. Usa `-SkipBuild` para empaquetar una carpeta existente en `build/windows/x64/runner/Release`. El script no crea ni instala certificados de firma.

El ZIP portable incluye esos archivos locales del runtime para ejecutarse en equipos que no tengan instalada la versión correspondiente. Microsoft permite la distribución local, aunque recomienda instalar el Redistribuible de Visual C++ de forma centralizada para recibir sus actualizaciones. Si se distribuyen DLL locales, deben renovarse con futuras versiones de la aplicación. Solo se incluyen DLL de la compilación Release. Consulta las indicaciones de Microsoft sobre la [distribución de Visual C++](https://learn.microsoft.com/en-us/cpp/windows/redistributing-visual-cpp-files) y la [instalación local junto a la aplicación](https://learn.microsoft.com/en-us/cpp/windows/walkthrough-deploying-a-visual-cpp-application-to-an-application-local-folder).

Un MSIX sin firmar sirve como artefacto de empaquetado para revisión y firma, pero Windows no lo instala tal cual. Para instalarlo o distribuirlo hace falta firmarlo con un certificado cuyo editor coincida con el manifiesto (`CN=PolewiseCar`) y establecer la confianza de ese certificado en el equipo de destino. Este proyecto no instala certificados, activa el modo de desarrollador ni modifica la confianza del equipo.

El manifiesto registra `PolewiseCar.exe` como aplicación de plena confianza, declara la capacidad restringida `runFullTrust` según la [guía de Microsoft para aplicaciones MSIX de plena confianza](https://learn.microsoft.com/en-us/windows/msix/msix-container) y registra el CLSID `6bf5641c-ea86-41c4-9ca1-f5039f258019` para la activación toast y como servidor COM local. El CLSID debe coincidir con `WindowsInitializationSettings` en `lib/core/alert_service.dart`. La aplicación configura el AUMID de notificaciones como `PolewiseCar.F1FantasyAdvisor`.

El proceso de empaquetado sigue la [guía de Microsoft para crear paquetes MSIX manualmente](https://learn.microsoft.com/en-us/windows/msix/desktop/desktop-to-uwp-manual-conversion) y la documentación de [MakeAppx](https://learn.microsoft.com/en-us/windows/msix/package/create-app-package-with-makeappx-tool). La extensión de activación toast sigue la [guía de Microsoft para el manifiesto de notificaciones de aplicaciones](https://learn.microsoft.com/en-us/windows/apps/develop/notifications/app-notifications/app-notifications-quickstart). El complemento de Flutter documenta que las notificaciones programadas en Windows requieren identidad MSIX en sus [limitaciones para Windows](https://github.com/MaikuB/flutter_local_notifications#limitations).

## Estado de validación

El script y el manifiesto forman parte del código fuente. Que los paquetes se hayan generado, instalado, firmado o probado para comprobar la entrega y activación de notificaciones depende de cada ejecución. Que MakeAppx cree el paquete solo confirma que se generó el archivo MSIX; no demuestra que Windows haya entregado o activado los recordatorios.

## Comprobación nativa

`integration_test/windows_runtime_check.dart` es un punto de entrada de prueba separado. Arranca la aplicación real, recorre las seis pestañas, consulta SQLite, escribe y retira claves temporales de preferencias y almacenamiento seguro, y abre la web oficial de Fantasy en WebView2 para comprobar JavaScript y el puente de mensajes. No inicia sesión ni importa una cuenta.

Para ejecutarlo, compila temporalmente con `flutter build windows --release --target integration_test/windows_runtime_check.dart`. Define `POLEWISE_WINDOWS_SMOKE_REPORT` con la ruta absoluta de un archivo JSON de resultados y ejecuta el EXE desde su carpeta de compilación. El proceso termina con código cero y `passed: true` si todas las comprobaciones pasan. Después vuelve a compilar normalmente con `flutter build windows --release --target lib/main.dart` antes de distribuir o empaquetar esa carpeta. El ZIP de entrega contiene siempre la entrada normal de la aplicación.

El inicio de sesión y la importación de una cuenta real requieren la intervención de su titular. La versión Windows conserva el diagnóstico local; Firebase Analytics y Crashlytics se presentan como no disponibles porque sus complementos no ofrecen la implementación necesaria en Windows.

