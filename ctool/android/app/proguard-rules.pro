# ONNX Runtime reaches these classes from native code.
-keep class ai.onnxruntime.** { *; }
# PDFBox creates security handlers and filters by reflection; JPEG 2000 support is optional.
-keep class com.tom_roush.pdfbox.pdmodel.encryption.** { *; }
-keep class com.tom_roush.pdfbox.filter.** { *; }
-dontwarn com.gemalto.jp2.**
-dontwarn org.bouncycastle.**
# ML Kit finds its components by class name from the manifest and calls their empty constructors.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-keep class com.google.mlkit.common.internal.** { *; }
-keep class com.google.mlkit.vision.documentscanner.** { *; }
-keep class com.google.mlkit.vision.text.** { *; }
