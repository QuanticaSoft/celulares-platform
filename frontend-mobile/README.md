# Celulares App — Frontend Flutter

## Requisitos

- Flutter 3.19+
- Dart 3.3+

## Instalación

```bash
flutter pub get
```

## Configuración

Editar `frontend-mobile/.env`:

```env
# Para emulador Android
API_BASE_URL=http://10.0.2.2:3000/api

# Para dispositivo físico o iOS
API_BASE_URL=http://192.168.x.x:3000/api
```

## Ejecutar

```bash
flutter run
```

## Permisos requeridos

### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.CAMERA"/>
```

### iOS (`ios/Runner/Info.plist`)
```xml
<key>NSCameraUsageDescription</key>
<string>Para tomar fotos de contactos</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Para seleccionar screenshots de la galería</string>
```
