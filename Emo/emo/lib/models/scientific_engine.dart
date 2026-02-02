import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';

class ScientificEngine {
  static const String username = "Gaurav";
  static const String assistantName = "Jarvis";
  //static const String groqAPIKey = "";
  //static const String geminiAPIKey = "";
  static const String groqModel = "llama-3.3-70b-versatile";
  static const String geminiModel = "gemini-2.0-flash-exp";

  String get systemPrompt => """Hello, I am $username. You are a very accurate and advanced AI chatbot named $assistantName that provides professional responses.
*** Provide answers in a professional way, with correct grammar, punctuation, and full sentences. ***
*** Only answer the question based on the provided data; do not mention current time unless necessary. ***""";

  String _getRealtimeInformation() {
    DateTime now = DateTime.now();
    return """Please use this realtime information if needed:
Day: ${_getWeekday(now.weekday)}
Date: ${now.day}
Month: ${_getMonth(now.month)}
Year: ${now.year}
Time: ${_formatTime(now)}""";
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1: return 'Monday';
      case 2: return 'Tuesday';
      case 3: return 'Wednesday';
      case 4: return 'Thursday';
      case 5: return 'Friday';
      case 6: return 'Saturday';
      case 7: return 'Sunday';
      default: return 'Unknown';
    }
  }

  String _getMonth(int month) {
    switch (month) {
      case 1: return 'January';
      case 2: return 'February';
      case 3: return 'March';
      case 4: return 'April';
      case 5: return 'May';
      case 6: return 'June';
      case 7: return 'July';
      case 8: return 'August';
      case 9: return 'September';
      case 10: return 'October';
      case 11: return 'November';
      case 12: return 'December';
      default: return 'Unknown';
    }
  }

  String _formatTime(DateTime now) {
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  Future<String> _geminiSearch(String query) async {
    try {
      final model = GenerativeModel(model: geminiModel, apiKey: geminiAPIKey);
      final content = Content.text(query);
      final response = await model.generateContent([content]);
      
      final answerText = response.text?.trim() ?? "";
      
      if (answerText.isEmpty) {
        return "No results found for '$query'.";
      }

      final formattedAnswer = "Scientific search results for '$query':\n[start]\n$answerText\n[end]";
      return formattedAnswer;
    } catch (e) {
      return "Gemini search error: $e";
    }
  }

  String _answerModifier(String answer) {
    List<String> lines = answer.split('\n');
    List<String> nonEmptyLines = lines.where((line) => line.trim().isNotEmpty).map((line) => line.trim()).toList();
    return nonEmptyLines.join('\n');
  }

  Future<String> getResponse(String prompt) async {
    try {
      // Step 1: Get detailed answer from Gemini
      String geminiResponse = await _geminiSearch(prompt);
      
      // Step 2: Send to Groq for concise summary
      final List<Map<String, String>> messages = [
        {"role": "system", "content": systemPrompt},
        {"role": "system", "content": _getRealtimeInformation()},
        {"role": "system", "content": geminiResponse},
        {"role": "user", "content": "$prompt - summarize the result and say it to me"},
      ];

      final groqResponse = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $groqAPIKey',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'model': groqModel,
          'messages': messages,
          'max_tokens': 1024,
          'temperature': 0.7,
          'top_p': 1,
          'stream': false,
        }),
      );

      if (groqResponse.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(groqResponse.body);
        String groqAnswer = data['choices'][0]['message']['content'];
        groqAnswer = groqAnswer.replaceAll('</s>', '');
        return _answerModifier(groqAnswer);
      } else {
        throw Exception('HTTP ${groqResponse.statusCode}: ${groqResponse.body}');
      }
    } catch (e) {
      return 'Something went wrong: $e';
    }
  }
}