# TareasApp — Gestor de Tareas (Flutter + Firebase RTDB)

App Flutter con **CRUD completo** sobre **Firebase Realtime Database**. Corre en
**Android** y **Web**. Cada tarea tiene título, descripción, prioridad y estado.

## Stack
- Flutter + Provider (state management)
- Firebase Core + Firebase Realtime Database
- google_fonts, flutter_slidable, flutter_animate, intl, uuid

## Funcionalidades
- Crear, listar (en tiempo real), editar, eliminar y completar tareas
- Filtros: Todas / Pendientes / Completadas
- Estadísticas (total, pendientes, completadas)

## ⚠️ Configuración de Firebase (requerida)

Los archivos con credenciales **no se versionan** (están en `.gitignore`):
`lib/firebase_options.dart`, `android/app/google-services.json`.

1. Crea un proyecto en [Firebase Console](https://console.firebase.google.com) y
   activa **Realtime Database** (modo de prueba).
2. Genera tu configuración:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   O manualmente: copia `lib/firebase_options.dart.example` a
   `lib/firebase_options.dart` y rellena tus valores.
3. **Android:** coloca tu `google-services.json` en `android/app/`.
4. Reglas RTDB (solo desarrollo):
   ```json
   { "rules": { ".read": true, ".write": true } }
   ```

## Ejecutar
```bash
flutter pub get
flutter run -d chrome     # Web
flutter run -d android    # Android
```
