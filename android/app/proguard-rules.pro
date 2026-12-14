# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google ML Kit
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-dontwarn com.google.mlkit.**

# Camera
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# Window Sidecar (deprecated API referenced by camerax/window manager deps)
-dontwarn androidx.window.sidecar.**
-keep class androidx.window.sidecar.** { *; }

# In-App Purchase
-keep class com.android.billingclient.** { *; }

# SQLite
-keep class net.sqlcipher.** { *; }
-dontwarn net.sqlcipher.**

# Kotlin
-keep class kotlin.** { *; }
-keep class kotlinx.** { *; }
-dontwarn kotlin.**

# Play Core (Flutter deferred components — not used but referenced by Flutter engine)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
