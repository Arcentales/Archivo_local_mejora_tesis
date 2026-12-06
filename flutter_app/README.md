# Mi Boleta Flutter

Primera pantalla móvil de inicio de sesión. El formulario valida el DNI y la
contraseña localmente; la autenticación todavía no está conectada al servidor.

Esta carpeta contiene el código Dart, las dependencias y las pruebas; aún no
incluye los directorios nativos/web generados por el Flutter SDK. Para
ejecutarla, intégrala en un proyecto creado con `flutter create` y conserva
`lib/main.dart` y `test/login_page_test.dart`.

El login se conecta a `api.php` usando la URL por defecto
`http://10.0.2.2:8000/api.php` (emulador Android). Puedes cambiarla al ejecutar:

```shell
flutter run --dart-define=MIBOLETA_API_URL=http://<host>:8000/api.php
```

Inicia el servidor PHP desde `SitioWeb/miboleta` con
`php -S 0.0.0.0:8000`. La API comparte la conexión MySQL configurada en
`config.php`; no pongas credenciales de la base de datos en Flutter.
Para producción, configura la API detrás de HTTPS.

## Verificar

Con Flutter instalado y los directorios de plataforma disponibles:

```shell
flutter pub get
flutter run
```
