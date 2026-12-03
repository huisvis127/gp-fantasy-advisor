# Validación Windows 1.6.4+43

Fecha: 21 de octubre de 2026. Plataforma comprobada: Windows 10 x64, compilación 19045.

| Comprobación | Resultado |
| --- | --- |
| Compilación Windows Release con `lib/main.dart` | Correcta; EXE con versión 1.6.4+43 |
| Análisis Flutter del proyecto completo | Sin incidencias |
| Pruebas Flutter sobre el código 1.6.4 | 223 correctas |
| Captura de ligas y pruebas de mutaciones JavaScript | 28 correctas |
| Seis pantallas en tema Windows a 1280×800, 1024×768 y 800×600 | Correctas, con contenido y selección de pestaña |
| Capturas de widgets en claro y oscuro | Inspeccionadas sin desbordamientos |
| Ejecución nativa de las seis pantallas | Correcta |
| SQLite nativo | Lectura correcta: 42 pilotos y 23 carreras de 2026 en la caché local |
| Preferencias y almacenamiento seguro Windows | Escritura, lectura y retirada de claves temporales correctas |
| WebView2 nativo | Carga de `https://fantasy.formula1.com/en/`, título `F1 Fantasy Game` y puente JavaScript correctos |
| ZIP portátil | Generado con runtime Visual C++ y la entrada normal de producción |
| MSIX | Generación validada por MakeAppx; identidad 1.6.4.43; sin firmar ni instalar |

La comprobación nativa se compiló con el punto de entrada separado `integration_test/windows_runtime_check.dart`. Terminó con código cero y `passed: true`. Después se volvió a compilar `lib/main.dart` y se generaron los paquetes finales. El empaquetador comprueba tanto la versión del EXE como la entrada de producción para impedir distribuir el verificador por error.

La captura de imagen del ejecutable falló en la herramienta de control de ventanas (`FrameArrived timed out` / `window capture timed out`). El arranque, varios contenidos y el cambio de idioma sí se comprobaron mediante accesibilidad; las capturas de diseño son renderizados de widgets y no capturas del ejecutable. El recorrido nativo adicional evita depender de esa herramienta para comprobar las seis pantallas y los complementos de Windows.

## Pendiente de intervención del titular

- Inicio de sesión e importación con una cuenta real de F1 Fantasy. No se han utilizado credenciales ni importado datos privados para estas pruebas.
- Firma e instalación del MSIX y entrega/cancelación real de recordatorios programados. La versión portátil explica esta limitación y no ofrece programarlos.

Firebase Analytics y Crashlytics no están disponibles en Windows; el diagnóstico local sigue disponible. Android conserva su implementación.

## Integridad de los paquetes

- ZIP: `97E2C3AD8709E00581EF7F385210EE9A51024F27A0A815D1F2FB3D7A9C42D18B`.
- MSIX sin firmar: `6FB6A2AC388A15010A88008C316E02787A4BA4972F55D3AFA03A568FAAB55F7D`.

Ambos archivos están en `dist/windows/` y no forman parte del código fuente. Regenerarlos cambia sus huellas.
