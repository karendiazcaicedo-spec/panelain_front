# Panelain

Aplicación móvil en **Flutter/Dart** para la gestión de autenticación/roles, catálogo de panelas, lotes de producción e inventario, consumiendo la API REST **Panelain (FastAPI + PostgreSQL)** documentada en [GUIA_API_FLUTTER.md](.dart_tool/GUIA_API_FLUTTER.md).

## Backend por defecto

La app apunta por defecto a Render (HTTPS) con timeout de 60s para tolerar *cold starts*:

- `https://panelain-dev.onrender.com/api/v1`

## Compilación de APK de entrega

```powershell
flutter build apk --release
```

También se puede sobrescribir la URL para pruebas locales sin editar código:

```powershell
# Emulador Android apuntando al backend local
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```
