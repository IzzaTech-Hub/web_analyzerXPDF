import 'package:compdfkit_flutter/document/cpdf_document.dart';
import 'package:compdfkit_flutter/page/cpdf_page.dart';
import 'package:compdfkit_flutter/page/cpdf_text_range.dart';

class PdfTextService {
  /// Extracts text from all pages of the PDF document at [filePath].
  static Future<String> extractAllText(String filePath) async {
    CPDFDocument? document;
    try {
      document = await CPDFDocument.createInstance();
      await document.open(filePath);

      int pageCount = await document.getPageCount();
      StringBuffer fullText = StringBuffer();

      for (int i = 0; i < pageCount; i++) {
        CPDFPage page = document.pageAtIndex(i);
        // Using a large length to capture all text on the page.
        // ComPDFKit's getText should handle out-of-bounds length gracefully.
        String pageText = await page.getText(
          CPDFTextRange(pageIndex: i, location: 0, length: 1000000),
        );
        fullText.writeln(pageText);
      }
      return fullText.toString().trim();
    } catch (e) {
      print('Error extracting text: $e');
      return '';
    } finally {
      await document?.close();
    }
  }
}
