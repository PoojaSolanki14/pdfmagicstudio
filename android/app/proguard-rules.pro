# R8 / ProGuard rules for PDF Magic Studio release builds.
#
# Only rules that are genuinely needed are listed. Blanket `-keep class **`
# rules would defeat shrinking entirely and add megabytes to the APK.

# --- Flutter -----------------------------------------------------------------
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }

# --- Syncfusion PDF ----------------------------------------------------------
# The PDF library resolves parts of its type system reflectively when reading
# encrypted and tagged documents.
-keep class com.syncfusion.** { *; }
-dontwarn com.syncfusion.**

# --- Firebase ----------------------------------------------------------------
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-keepattributes Signature
-keepattributes *Annotation*

# Crashlytics needs line numbers and source files to symbolicate.
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# --- Google Play Core --------------------------------------------------------
# Referenced by the Flutter deferred-components stubs even when unused.
-dontwarn com.google.android.play.core.**

# --- ML Kit (phase 4) --------------------------------------------------------
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# --- Kotlin coroutines -------------------------------------------------------
-dontwarn kotlinx.coroutines.**
-keepclassmembers class kotlinx.coroutines.** { volatile <fields>; }

# --- Desugaring --------------------------------------------------------------
-dontwarn java.lang.invoke.**
-dontwarn **$$Lambda$*
