import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR with Google ML Kit: reads the text of a photo.
/// Runs 100% on the phone (no internet needed, no key).
class OcrService {
  static Future<String> readText(String imagePath) async {
    // Latin script covers French and English ingredient lists.
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final image = InputImage.fromFilePath(imagePath);
      final result = await recognizer.processImage(image);
      return result.text;
    } finally {
      // Always free the native recognizer, even if an error happened.
      await recognizer.close();
    }
  }
}
