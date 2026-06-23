# Flutter OCR + QR Scanner

Aplicacion Flutter para Android que combina:

- Lectura de codigos QR con `mobile_scanner`.
- OCR de imagenes con `google_mlkit_text_recognition`.
- Captura desde camara o seleccion desde galeria con `image_picker`.
- Extraccion de datos exactos desde texto reconocido:
  - RUC o cedula de 10 a 13 digitos continuos.
  - Valor monetario, por ejemplo `10.50`, `1,250.00`, `$45.00`.
  - Valor contextual en la misma linea o debajo de `TOTAL` o `NETO`.

Este README esta pensado para documentar la implementacion y facilitar que se copie a otro proyecto Flutter.

## Dependencias

Agregar en `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter

  google_mlkit_text_recognition: ^0.15.0
  image_picker: ^1.1.2
  mobile_scanner: ^7.1.2
```

Luego ejecutar:

```bash
flutter pub get
```

## Estructura de Archivos

La implementacion esta separada por responsabilidades:

```text
lib/
  main.dart
  services/
    ocr_service.dart
  screens/
    home_screen.dart
    qr_scanner_screen.dart
    ocr_screen.dart
```

Responsabilidades:

- `main.dart`: configura `MaterialApp` y carga `HomeScreen`.
- `screens/home_screen.dart`: navegacion principal entre QR y OCR.
- `screens/qr_scanner_screen.dart`: camara activa con `MobileScanner`, deteccion QR, dialogo y copia al portapapeles.
- `screens/ocr_screen.dart`: botones de camara/galeria, spinner, render de imagen y cards con resultados.
- `services/ocr_service.dart`: encapsula `TextRecognizer`, procesa `InputImage`, aplica regex y busqueda contextual.

## Flujo QR

`QrScannerScreen` usa `MobileScannerController`.

Puntos importantes:

- Usar `DetectionSpeed.noDuplicates` para reducir detecciones repetidas.
- Al detectar un QR valido, detener temporalmente la camara con `controller.stop()`.
- Mostrar el resultado en `AlertDialog`.
- Copiar con `Clipboard.setData`.
- Reiniciar la camara cuando se cierre el dialogo.
- En `dispose()`, detener y liberar el controlador.

Ejemplo clave:

```dart
final MobileScannerController _controller = MobileScannerController(
  detectionSpeed: DetectionSpeed.noDuplicates,
  facing: CameraFacing.back,
);

@override
void dispose() {
  _controller.stop();
  _controller.dispose();
  super.dispose();
}
```

## Flujo OCR

`OcrScreen` usa `ImagePicker` para obtener una imagen:

```dart
final pickedFile = await _imagePicker.pickImage(
  source: ImageSource.camera,
  imageQuality: 95,
);
```

Luego convierte el path a `File` y llama al servicio:

```dart
final imageFile = File(pickedFile.path);
final result = await _ocrService.processImage(imageFile);
```

El servicio OCR crea un `InputImage` desde archivo:

```dart
final inputImage = InputImage.fromFile(imageFile);
final recognizedText = await _textRecognizer.processImage(inputImage);
```

## Extraccion de Datos

En `services/ocr_service.dart` se usan filtros independientes.

RUC o cedula:

```dart
RegExp(r'\b\d{10,13}\b')
```

Valor monetario:

```dart
RegExp(
  r'(?:\$|\bUSD\s*)?\s*\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})\b|(?:\$|\bUSD\s*)?\s*\d+[.,]\d{2}\b',
  caseSensitive: false,
)
```

Contexto `TOTAL` o `NETO`:

```dart
RegExp(r'\b(TOTAL|NETO)\b', caseSensitive: false)
```

La busqueda contextual revisa:

1. Si `TOTAL` o `NETO` aparece en una linea.
2. Si hay un valor monetario o texto util despues de la palabra clave en la misma linea.
3. Si no hay valor en la misma linea, revisa la linea inmediatamente inferior.

## Configuracion Android

### Min SDK

ML Kit Text Recognition v2 y Barcode Scanning requieren Android API 23 o superior. En `android/app/build.gradle.kts`:

```kotlin
android {
    defaultConfig {
        minSdk = 23
    }
}
```

Si tu proyecto usa `android/app/build.gradle` en Groovy:

```gradle
android {
    defaultConfig {
        minSdkVersion 23
    }
}
```

### Permiso de Camara

En `android/app/src/main/AndroidManifest.xml`, fuera de `<application>`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.CAMERA"/>

    <application>
        ...
    </application>
</manifest>
```

### Modelos ML Kit

Dentro de `<application>`:

```xml
<meta-data
    android:name="com.google.mlkit.vision.DEPENDENCIES"
    android:value="ocr,barcode" />
```

Notas:

- `ocr` corresponde a reconocimiento de texto.
- `barcode` corresponde a lectura de codigos de barras/QR.
- En esta app los plugins actuales empaquetan modelos bundled por defecto, pero esta etiqueta ayuda si se cambia a modelos descargables via Google Play Services.

## Configuracion Release: R8 / ProGuard

En modo debug puede funcionar todo y fallar solo en `--release` por optimizacion/ofuscacion. Para evitar que R8 elimine o altere clases usadas por ML Kit, CameraX y `mobile_scanner`, crear:

```text
android/app/proguard-rules.pro
```

Contenido recomendado:

```proguard
# App-side wrappers used by the Flutter Google ML Kit plugins.
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }

# Google ML Kit runtime.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.tasks.** { *; }

# mobile_scanner native Kotlin plugin and ML Kit barcode engine.
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.photos.** { *; }

# CameraX used by mobile_scanner.
-keep class androidx.camera.** { *; }
-keep class androidx.lifecycle.** { *; }
-keep class kotlinx.coroutines.** { *; }

# Keep enum utilities. mobile_scanner maps Dart values to Kotlin/Java enums.
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Optional non-latin text recognizers referenced by google_mlkit_text_recognition.
# The app uses TextRecognitionScript.latin, so these optional classes can be ignored
# when their script-specific dependencies are not packaged.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
```

Referenciarlo en `android/app/build.gradle.kts`:

```kotlin
android {
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}
```

Si tu proyecto usa Groovy en `android/app/build.gradle`:

```gradle
android {
    buildTypes {
        release {
            signingConfig signingConfigs.debug
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

## Evitar Conflictos de Camara entre QR y OCR

No mantener vivo el QR scanner cuando el usuario cambia a OCR. Si se usa `IndexedStack`, la pantalla QR queda montada y puede retener la camara mientras `image_picker` intenta abrirla.

Usar una pantalla activa unica:

```dart
body: KeyedSubtree(
  key: ValueKey(_selectedIndex),
  child: _selectedIndex == 0 ? const QrScannerScreen() : const OcrScreen(),
),
```

Esto fuerza `dispose()` de la pantalla anterior y libera la camara.

## Comandos de Verificacion

Analisis estatico:

```bash
flutter analyze
```

Tests:

```bash
flutter test
```

Build debug:

```bash
flutter run
```

Build release:

```bash
flutter build apk --release
```

APK generado:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Checklist para Pasar a Otro Proyecto

1. Copiar dependencias en `pubspec.yaml`.
2. Ejecutar `flutter pub get`.
3. Copiar `lib/services/ocr_service.dart`.
4. Copiar o adaptar `home_screen.dart`, `qr_scanner_screen.dart` y `ocr_screen.dart`.
5. Agregar permiso `CAMERA` en `AndroidManifest.xml`.
6. Agregar `meta-data` de ML Kit dentro de `<application>`.
7. Configurar `minSdk = 23`.
8. Crear `android/app/proguard-rules.pro`.
9. Referenciar `proguard-rules.pro` en el bloque `release`.
10. Evitar `IndexedStack` si una pantalla usa camara activa.
11. Probar `flutter analyze`.
12. Probar `flutter build apk --release`.
13. Instalar el APK release en un dispositivo real y probar QR, camara OCR y galeria.

## Errores Comunes

### `Missing classes detected while running R8`

Agregar las reglas `-dontwarn` de recognizers opcionales y verificar que `proguard-rules.pro` este enlazado en `build.gradle.kts`.

### `NullPointerException` solo en release

Suele indicar que R8 elimino o renombro clases usadas por ML Kit, CameraX o plugins nativos. Revisar reglas `-keep`.

### OCR devuelve vacio la primera vez

Si se usa modelo descargable de Google Play Services, el modelo puede no estar listo. Agregar:

```xml
<meta-data
    android:name="com.google.mlkit.vision.DEPENDENCIES"
    android:value="ocr,barcode" />
```

### La camara falla al cambiar de QR a OCR

El scanner QR probablemente sigue vivo. Usar una pantalla activa unica o detener manualmente el `MobileScannerController` antes de abrir `image_picker`.

## Notas de Produccion

- Cambiar `applicationId` antes de publicar.
- Configurar firma real de release; este proyecto usa firma debug para facilitar pruebas.
- Probar siempre el APK generado con `--release`, no solo `flutter run`.
- Para OCR de facturas reales, mejorar regex segun formatos locales y validar varios ejemplos fisicos.
- Cerrar siempre controladores nativos en `dispose()` para evitar fugas de memoria y conflictos de camara.
