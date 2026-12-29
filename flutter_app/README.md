# ConsultaApp (Flutter)

Aplicación móvil ConsultaApp para consultar y descargar boletas de pago, gestionar empleados, usuarios y periodos.

## Levantar en Android Studio

1. Abre la carpeta `Local/flutter_app` en Android Studio.
2. Inicia el servidor PHP desde `Local/SitioWeb/miboleta`:
   ```shell
   php -S 0.0.0.0:8000
   ```
3. Asegúrate de tener MySQL corriendo e importado `miboletaapi.sql` (o `BD/miboletaapi_corregido.sql`).
4. Por defecto la app apunta a `http://10.0.2.2:8000/api.php` (Emulador de Android Studio). Para otro dispositivo, configura `MIBOLETA_API_URL` o cámbialo desde el botón **Servidor** en el login:
   ```shell
   flutter run --dart-define=MIBOLETA_API_URL=http://<host>:8000/api.php
   ```

## Verificar

```shell
flutter pub get
flutter test
flutter run
```
