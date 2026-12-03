# Validación local de Polewise car 1.6.2

Revisión: 7 de octubre de 2026. Este informe no acredita publicación, aprobación de Play, acceso real de revisión ni conexión a Firebase.

## Aplicación e instalador

- Código actual: 212 pruebas Flutter correctas; análisis sin incidencias.
- APK: `dist/Polewise-car-1.6.2.apk`.
- Nombre dentro del instalador: Polewise car.
- Paquete: `com.polewisecar.fantasy`; versión 1.6.2; código 41; Android mínimo API 26 y objetivo API 36.
- SHA-256: `C47584D9E230AEE7F94B4316842FA233E4A6264273FD88E97D6B3C8FCEA76997`.
- Firma APK: Android Debug, SHA-256 del certificado `2A34ED4555FF61FF9EFA6B3E963CA69384486A492AA07B2EF0303A24DDCA9BED`. Sirve para instalación local; no es el paquete de tienda.
- Alineación ELF: 15 bibliotecas nativas correctas para 16 KB. ZIP verificado con la herramienta oficial de Android.
- Permisos comprobados: no Advertising ID ni AdServices. Analytics, Crashlytics e informes automáticos de pantalla apagados inicialmente; copia de seguridad Android desactivada.

## Firma privada y materiales

- La clave privada de subida existente se abrió con su alias y se exportó su certificado público sin imprimir la contraseña.
- SHA-256 de ese certificado público: `D6705F3AD0B67AAD43C8A19A703F62BFAEF125724E79E105E462BD95AB23C309`.
- Icono 512 × 512, gráfico 1024 × 500 y cuatro capturas PNG RGB comprobados. Las capturas cumplen tamaños mínimos y relación máxima 2:1; son vistas de interfaz con datos de ejemplo, pendientes de comparación visual con la instalación final de Play.
- Nombre, descripción breve/completa y notas de versión cumplen los límites de longitud. Textos de revisión y formularios preparados; no presentados.
- Inventario de hashes y ZIP generados mediante lista explícita de archivos. No incluyen clave privada, contraseñas, configuración de Google ni el APK Debug como artefacto publicable.
- Sintaxis de los scripts de exportación, validación y empaquetado comprobada. El script de AAB bloquea correctamente el proceso cuando falta la configuración Firebase del paquete exacto.

## No comprobado todavía

- No existe AAB final: no se han podido comprobar su firma, identidad final, permisos/configuración SDK ni los APK generados por Play. La ruta de validación de AAB está preparada para ejecutarse después de construirlo; no se da por probada contra un AAB inexistente.
- No se han creado el proyecto de Firebase ni la app Android, ni comprobado recepción de eventos/reportes o retirada de consentimiento contra Google. La pestaña de Google está esperando el acceso manual del titular.
- Política, ayuda y borrado de datos solo tienen archivos locales; falta despliegue y comprobación de URL pública.
- No se han completado los formularios de Console, verificado identidad/cuenta, creado acceso del revisor ni realizado pruebas interna/cerrada.
- La revisión de licencias/condiciones de datos y marcas sigue pendiente.
