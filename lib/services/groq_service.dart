import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GroqService {
  static String get _apiKey => dotenv.env['GROQ_API_KEY'] ?? '';
  static const String _baseUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  /// Sends a request to Groq API with the provided [prompt] and [textContext].
  static Future<String> getAiResponse(String prompt, String textContext) async {
    try {
      // Truncate context to avoid 413 "Request Entity Too Large" errors.
      // 15,000 characters is usually more than enough and safe for most API limits.
      String truncatedContext = textContext;
      if (textContext.length > 15000) {
        truncatedContext =
            '${textContext.substring(0, 15000)}... [Text Truncated due to size limits]';
      }

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a helpful assistant for a PDF Editor app. Use the provided PDF text context to answer the user\'s request accurately.',
            },
            {
              'role': 'user',
              'content':
                  'Context from PDF:\n$truncatedContext\n\nRequest: $prompt',
            },
          ],
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        return 'Error: ${response.statusCode} - ${response.body}';
      }
    } catch (e) {
      return 'Error connecting to Groq AI: $e';
    }
  }

  static Future<String> summarize(String textContext) async {
    return getAiResponse(
      'Summarize this PDF content in a concise way.',
      textContext,
    );
  }

  static Future<String> getKeyPoints(String textContext) async {
    return getAiResponse(
      'Extract the main key points from this PDF content as a bulleted list.',
      textContext,
    );
  }

  static Future<String> explain(String textContext, String query) async {
    return getAiResponse('Explain this specific part: $query', textContext);
  }
}
