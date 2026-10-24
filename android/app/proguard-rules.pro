# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# Play Core (deferred components — not used, suppress missing class errors)
-dontwarn com.google.android.play.core.**

# Keep app model classes
-keep class com.cloud_company_cc.kaj_ache.** { *; }

# flutter_secure_storage's EncryptedSharedPreferences path relies on these
# at runtime via reflection; without keep rules R8 strips/renames them and
# the plugin silently falls back to a different storage path in release
# builds only, so saved tokens don't survive a cold start.
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# General
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
