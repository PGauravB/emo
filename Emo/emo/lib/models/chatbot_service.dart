import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatBotService {
  static const String username = "Gaurav";
  static const String assistantName = "Jarvis";
  static const String groqAPIKey = "";
  static const String model = "llama-3.3-70b-versatile";

  String get systemPrompt => """Hello, I am $username, You are a very accurate and advanced AI chatbot named $assistantName which also has real-time up-to-date information from the internet.
*** Do not tell time until I ask, do not talk too much, just answer the question.***
*** Reply in only English, even if the question is in Hindi, reply in English.***
*** Do not provide notes in the output, just answer the question and never mention your training data. ***""";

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

  String _answerModifier(String answer) {
    List<String> lines = answer.split('\n');
    List<String> nonEmptyLines = lines.where((line) => line.trim().isNotEmpty).map((line) => line.trim()).toList();
    return nonEmptyLines.join('\n');
  }

  Future<String> getResponse(String query) async {
    try {
      final List<Map<String, String>> messages = [
        {"role": "system", "content": systemPrompt},
        {"role": "system", "content": _getRealtimeInformation()},
        {"role": "user", "content": query},
      ];

      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $groqAPIKey',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'model': model,
          'messages': messages,
          'max_tokens': 1024,
          'temperature': 0.7,
          'top_p': 1,
          'stream': false,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        String answer = data['choices'][0]['message']['content'];
        answer = answer.replaceAll('</s>', '');
        return _answerModifier(answer);
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      return 'Something went wrong: $e';
    }
  }
}