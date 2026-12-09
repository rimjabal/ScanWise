# ML Kit text recognition: the plugin can also use the Chinese, Devanagari,
# Japanese and Korean models, but ScanWise only includes the Latin one
# (French/English labels). Tell R8 that these optional classes are missing
# on purpose, otherwise the release build fails.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
