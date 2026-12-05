# Keep attributes R8 needs for reflection/generics
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# Camera + barcode scanning (mobile_scanner)
-keep class androidx.camera.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class dev.steenbakker.mobile_scanner.** { *; }

-dontwarn com.google.mlkit.**
-dontwarn androidx.camera.**