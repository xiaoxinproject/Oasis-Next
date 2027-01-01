# Keep Oasis-Next desktop widget, quick settings tile & foreground monitor service
-keep class xiaoxin.oasis.next.widget.** { *; }
-keep class xiaoxin.oasis.next.MainActivity { *; }
-keep class xiaoxin.oasis.next.OasisApp { *; }
-keep class org.json.** { *; }

# Keep Kotlin coroutines metadata
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
-dontwarn kotlinx.coroutines.**
-dontwarn top.yukonga.miuix.**
