import 'dart:convert';
import 'package:http/http.dart' as http;

class RealtimeEngine {
  static const String username = "Gaurav";
  static const String assistantName = "Jarvis";
  static const String groqAPIKey = "";
  static const String customSearchAPIKey = "";
  static const String customSearchCX = "61435e924b87d4823";
  static const String model = "llama-3.3-70b-versatile";

  String get systemPrompt => """Hello, I am $username, You are a very accurate and advanced AI chatbot named $assistantName which has real-time up-to-date information from the internet.
*** Provide Answers In a Professional Way, make sure to add full stops, commas, question marks, and use proper grammar. ***
*** Just answer the question from the provided data in a professional way. Only use the time and date information if needed and no need to say the current day or time at the end. ***""";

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

  Future<String> _customSearch(String query) async {
    try {
      final params = {
        "q": query,
        "key": customSearchAPIKey,
        "cx": customSearchCX,
        "num": "5"
      };

      final response = await http.get(
        Uri.parse("https://www.googleapis.com/customsearch/v1").replace(queryParameters: params),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['items'] as List? ?? [];

        if (results.isEmpty) {
          return "No recent results found for '$query'.";
        }

        String answer = "Search results for '$query':\n[start]\n";
        for (int i = 0; i < results.length; i++) {
          final item = results[i];
          final title = item['title'] ?? "No title";
          final link = item['link'] ?? "No link";
          final snippet = item['snippet'] ?? "";
          answer += "${i + 1}. $title\nLink: $link\nDescription: $snippet\n\n";
        }
        answer += "[end]";
        return answer;
      } else {
        return "Custom search error: HTTP ${response.statusCode}";
      }
    } catch (e) {
      return "Custom search error: $e";
    }
  }

  String _answerModifier(String answer) {
    List<String> lines = answer.split('\n');
    List<String> nonEmptyLines = lines.where((line) => line.trim().isNotEmpty).map((line) => line.trim()).toList();
    return nonEmptyLines.join('\n');
  }

  Future<String> getResponse(String prompt) async {
    try {
      // Get search results
      String searchResults = await _customSearch(prompt);

      // Prepare messages for Groq
      final List<Map<String, String>> messages = [
        {"role": "system", "content": systemPrompt},
        {"role": "system", "content": _getRealtimeInformation()},
        {"role": "system", "content": searchResults},
        {"role": "user", "content": prompt},
      ];

      // Get Groq completion
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $groqAPIKey',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'model': model,
          'messages': messages,
          'max_tokens': 2024,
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