# App-side wrappers used by the Flutter Google ML Kit plugins.
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }

# Google ML Kit public APIs and internal model/runtime classes used by text
# recognition and barcode scanning. These APIs are called from plugin code and
# can fail in release if R8 strips/renames runtime members too aggressively.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.tasks.** { *; }

# mobile_scanner native Kotlin plugin and ML Kit barcode engine dependencies.
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.photos.** { *; }

# CameraX is used by mobile_scanner. Keeping these classes avoids release-only
# crashes on devices/ROMs where CameraX accesses camera metadata reflectively.
-keep class androidx.camera.** { *; }
-keep class androidx.lifecycle.** { *; }
-keep class kotlinx.coroutines.** { *; }

# Keep enum utilities. mobile_scanner maps Dart values to Kotlin/Java enums.
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# google_mlkit_text_recognition references optional non-latin recognizers as
# compileOnly dependencies. The app uses TextRecognitionScript.latin, so R8 can
# ignore these optional script classes when they are not packaged.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
