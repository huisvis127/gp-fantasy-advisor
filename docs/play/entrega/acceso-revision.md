# Acceso para la revisión de Google Play

Pendiente de una cuenta de prueba real. No introducir credenciales personales del desarrollador en esta carpeta, el ZIP, Git o las capturas. Rellenar los campos de acceso únicamente en Play Console > Contenido de la app > Acceso a la app.

Elegir que **algunas funciones están restringidas**: calendario, clasificaciones y análisis público son accesibles; la importación de equipos y ligas necesita una cuenta de Formula1.com. No declarar que toda la app es accesible sin inicio de sesión.

La cuenta dedicada debe tener un equipo Fantasy y una liga visible de hasta 20 equipos, con datos completos disponibles para que el revisor compruebe la captura. Verificar el acceso desde una instalación limpia del AAB distribuido por Play. Google necesita acceso estable, sin depender de aprobaciones de un teléfono personal. Si Formula1.com impone CAPTCHA, OTP u otra restricción que impide la revisión, resolver un acceso permitido con el servicio antes de enviar; no dar por hecho que los datos de ejemplo sustituyen la revisión de las funciones reales.

## Texto de instrucciones en inglés

App name: Polewise car. Android package: com.polewisecar.fantasy.

Public championship standings, the Grand Prix calendar and public analysis can be opened without signing in. Fantasy team and league features use an external Formula1.com account.

To review restricted features:
1. Open the app and go to the Fantasy account connection screen from the team/league connection controls.
2. Select the official browser sign-in option and sign in to Formula1.com with the dedicated test credentials entered in the Play Console username/password fields.
3. Navigate to the test league on the official page, then use the app's capture control. Wait for the import to complete and return to the League screen.
4. Review the standings and expand a team to inspect its drivers, constructors and available Grand Prix points.
5. Visit Settings to review the offline privacy policy and the separate optional analytics/crash-report controls. Declining analytics does not prevent using the app.
6. Open the Fantasy account screen again to sign out. The app clears the locally stored authentication session and the official page's browser session.

The app does not offer purchases or paid feature gates. It does not create its own accounts. Formula1.com availability can affect capture; verify the provided test account before submitting the app for review.

## Completar antes del envío

- [ ] Crear y comprobar la cuenta de prueba dedicada conforme a las condiciones de Formula1.com.
- [ ] Introducir usuario/contraseña en los campos privados de Play Console.
- [ ] Añadir el nombre real de la liga de prueba e instrucciones de navegación verificadas.
- [ ] Repetir estos pasos sobre la instalación de Play, incluyendo cierre de sesión.
- [ ] Revisar los nombres exactos de los controles en inglés en la versión final; adaptar las instrucciones si la interfaz cambia.
