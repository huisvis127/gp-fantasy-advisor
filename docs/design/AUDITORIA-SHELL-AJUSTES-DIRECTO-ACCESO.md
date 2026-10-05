# Revisión de shell, ajustes, directo y acceso

Diseño F1 1.5.1. Revisión de los puntos existentes y nuevos. La verificación visual se registra aparte en la entrega; esta tabla describe cambios de implementación.

| Pantalla / punto | Antes | Diseño común aplicado |
|---|---|---|
| Shell: marca y ajustes | Marca pequeña con glow, F1 separado | Marca condensada, contexto Fantasy, acción44px, borde plano. |
| Shell: navegación inferior | Acentos y luz neón | Panel sólido, indicador tinta, iconos y etiquetas legibles. |
| Fondo de todas pantallas | Halos radiales | Fondo único gris claro u oscuro. |
| Ajustes: apariencia | Tarjeta de otro tono / icono acento | Panel estándar y switch del tema común. |
| Ajustes: idiomas | Chips Material por defecto | Chips con tinta al seleccionar, fuente y radio común. |
| Ajustes: sincronización y fallos | Jerarquías pequeñas / banner ambiguo | Sección, fecha, cifras y acción comunes; error / info con icono correcto. |
| Ajustes: recordatorios | Controles Material mezclados | Campos, chips y switches del tema; tarjeta estándar. |
| Ajustes: vista previa / prueba | Texto auxiliar diminuto | Fechas/contexto mínimo12px, acción44px, unidades constantes. |
| Ajustes: diagnóstico y exportación | Datos y acciones sin lenguaje propio | Sección y panel común, lista legible, acciones tinta. |
| Ajustes: reglas / cuenta / versión | Módulos con fuentes heredadas | Misma sección, panel y enlaces informativos. |
| Directo: GP / sesión / total | Hero con gradiente y luz | Panel principal mate, contexto, cifras condensadas; sin glow. |
| Directo: activos | Nombre sin placa ni dorsal | Placa de identidad central, puntos y unidad separados. |
| Directo: carga / error / aviso provisional | Colores mezclados | Indicador y banner semánticos compartidos. |
| Acceso: web oficial / entrada manual | GlassCard y tipos Material | Hero / panel común, título y acciones de la guía. |
| Acceso directo: campos / contraseña / carga | Tema antiguo | Campos y foco común, acción y error legibles; lógica intacta. |
| Navegador oficial: controles nativos | Barra sin panel ni jerarquía | Panel y acción nativos del tema; la web oficial no se rediseña. |
| Captura en 1.5.2 | Sin progreso ni límite de espera; importación posterior dependía de un token legible. | Botón con carga, fases de captura y fallo visible. Se admite el snapshot de la sesión oficial aunque la cookie sea inaccesible a JavaScript. Detalles en CORRECCION-RESUMEN-CAPTURA.md. |
| Estados vacíos | Icono flotante aislado | Panel común con título, explicación y reintento. |
| Modales / diálogos / avisos | Valores Material heredados | Temas globales con superficies, radios y tipografía de la guía. |
| Componentes heredados | GlassCard / NeonBadge propios | Delegan en RefCard / TagChip; una sola familia. |
