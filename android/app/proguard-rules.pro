# Mindora release R8/ProGuard keep rules

# Flutter embedding & plugin serialization
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class com.mindforensics.mind_forensics.** { *; }

# CameraX / MLKit barcode scanning (mobile_scanner)
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-keep class androidx.camera.** { *; }

# Local biometric authentication (local_auth)
-keep class androidx.biometric.** { *; }

# Secure storage / Google Tink crypto
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
