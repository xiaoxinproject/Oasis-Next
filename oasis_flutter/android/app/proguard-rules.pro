# Preserve mobile_scanner, ML Kit Barcode, and CameraX classes from R8/ProGuard stripping
-keep class dev.steenbakker.mobile_scanner.** { *; }
-dontwarn dev.steenbakker.mobile_scanner.**

-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_code_scanner.** { *; }
-dontwarn com.google.android.gms.internal.mlkit_vision_barcode.**
-dontwarn com.google.android.gms.internal.mlkit_vision_common.**
-dontwarn com.google.android.gms.internal.mlkit_code_scanner.**

-keep class com.google.android.odml.** { *; }
-dontwarn com.google.android.odml.**

-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

-keep class com.google.common.** { *; }
-dontwarn com.google.common.**

# Keep reflection/annotations/enums used by CameraX and ML Kit
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Oasis-Next desktop widgets, quick settings tile & foreground monitor service
-keep class xiaoxin.oasis.next.widget.** { *; }
-keep class xiaoxin.oasis.next.MainActivity { *; }
-keep class org.json.** { *; }
