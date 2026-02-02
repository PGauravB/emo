// jarvis.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JarvisEngine {
  static const String username = "Gaurav";
  static const String assistantName = "Jarvis";
  
  // API Keys
  //static const String groqAPIKey = "";
  //static const String customSearchAPIKey = "";
  static const String customSearchCX = "61435e924b87d4823";
  //static const String geminiAPIKey = "";
  
  // Models
  static const String groqModel = "llama-3.3-70b-versatile";
  static const String geminiModel = "gemini-2.0-flash-exp";
  
  // Engine types (for internal use only - not displayed in chat)
  static const String general = "General AI";
  static const String realtime = "Real-time Search";
  static const String scientific = "Scientific AI";
  
  // Storage keys
  static const String _chatHistoryKey = 'jarvis_chat_history';
  
  // STORAGE LIMITS:
  static const int _maxGroqHistoryLength = 10; // Send only last 10 messages to Groq API
  // No limit for local storage - all messages are stored indefinitely
  
  // Chat history storage
  List<Map<String, dynamic>> _chatHistory = [];

  JarvisEngine() {
    _loadChatHistory();
  }

  // Load chat history from local storage
  Future<void> _loadChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_chatHistoryKey);
      if (historyJson != null) {
        final List<dynamic> historyList = json.decode(historyJson);
        _chatHistory = historyList.map((item) => Map<String, dynamic>.from(item)).toList();
      }
    } catch (e) {
      print('Error loading chat history: $e');
      _chatHistory = [];
    }
  }

  // Save chat history to local storage
  Future<void> _saveChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = json.encode(_chatHistory);
      await prefs.setString(_chatHistoryKey, historyJson);
    } catch (e) {
      print('Error saving chat history: $e');
    }
  }

  // Add message to chat history with proper names
  Future<void> _addToHistory(String role, String content, String engineType) async {
    _chatHistory.add({
      'role': role,
      'content': content,
      'sender': role == 'user' ? username : assistantName, // Use proper names
      'engine': engineType, // Internal use only
      'timestamp': DateTime.now().toIso8601String(),
      'date': _getFormattedDate(DateTime.now()), // Store date for grouping
    });

    await _saveChatHistory();
  }

  // Get formatted chat history for Groq API (limited to last _maxGroqHistoryLength messages)
  List<Map<String, String>> _getFormattedHistory(String currentEngineType) {
    // Take only the last _maxGroqHistoryLength messages for API context
    final recentMessages = _chatHistory.length > _maxGroqHistoryLength 
        ? _chatHistory.sublist(_chatHistory.length - _maxGroqHistoryLength)
        : List.from(_chatHistory);
    
    return recentMessages.map((message) {
      return {
        'role': message['role'] == 'user' ? 'user' : 'assistant',
        'content': '${message['sender']}: ${message['content']}' // Use sender names instead of engine types
      };
    }).toList();
  }

  // Clear chat history
  Future<void> clearChatHistory() async {
    _chatHistory.clear();
    await _saveChatHistory();
  }

  // Clear chat history for a specific date
  Future<void> clearChatHistoryForDate(String date) async {
    _chatHistory.removeWhere((message) => message['date'] == date);
    await _saveChatHistory();
  }

  // Get all unique dates from chat history
  List<String> getChatDates() {
    final dates = _chatHistory.map((message) => message['date'] as String).toSet().toList();
    dates.sort((a, b) => b.compareTo(a)); // Sort descending (newest first)
    return dates;
  }

  // Get chat history for a specific date
  List<Map<String, dynamic>> getChatHistoryForDate(String date) {
    return _chatHistory.where((message) => message['date'] == date).toList();
  }

  // Get all chat history for display (with proper names)
  List<Map<String, dynamic>> getChatHistory() {
    return List.from(_chatHistory);
  }

  // Get recent chat history (last N messages)
  List<Map<String, dynamic>> getRecentChatHistory({int limit = 50}) {
    if (_chatHistory.length <= limit) {
      return List.from(_chatHistory);
    }
    return _chatHistory.sublist(_chatHistory.length - limit);
  }

  String _getFormattedDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  String _getSystemPrompt(String engineType) {
    switch (engineType) {
      case general:
        return """Hello, I am $username, You are a very accurate and advanced AI chatbot named $assistantName which also has real-time up-to-date information from the internet.
*** Do not tell time until I ask, do not talk too much, just answer the question.***
*** Reply in only English, even if the question is in Hindi, reply in English.***
*** Do not provide notes in the output, just answer the question and never mention your training data. ***
*** Use the chat history provided to understand the context of the conversation. ***""";
      
      case realtime:
        return """Hello, I am $username, You are a very accurate and advanced AI chatbot named $assistantName which has real-time up-to-date information from the internet.
*** Provide Answers In a Professional Way, make sure to add full stops, commas, question marks, and use proper grammar. ***
*** Just answer the question from the provided data in a professional way. Only use the time and date information if needed and no need to say the current day or time at the end. ***
*** Use the chat history provided to understand the context of the conversation. ***""";
      
      case scientific:
        return """Hello, I am $username. You are a very accurate and advanced AI chatbot named $assistantName that provides professional responses.
*** Provide answers in a professional way, with correct grammar, punctuation, and full sentences. ***
*** Only answer the question based on the provided data; do not mention current time unless necessary. ***
*** Use the chat history provided to understand the context of the conversation. ***""";
      
      default:
        return "You are $assistantName, an AI assistant. Use the chat history provided to understand the context of the conversation.";
    }
  }

  String _getRealtimeInformation() {
    DateTime now = DateTime.now();
    return """Current context:
Day: ${_getWeekday(now.weekday)}
Date: ${now.day}
Month: ${_getMonth(now.month)}
Year: ${now.year}
Time: ${_formatTime(now)}""";
  }

  String _getWeekday(int weekday) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return weekdays[weekday - 1];
  }

  String _getMonth(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  String _formatTime(DateTime now) {
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  Future<String> _performWebSearch(String query) async {
    try {
      final params = {
        "q": query,
        "key": customSearchAPIKey,
        "cx": customSearchCX,
        "num": "3"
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

        String searchData = "Web search results for '$query':\n";
        for (int i = 0; i < results.length; i++) {
          final item = results[i];
          final title = item['title'] ?? "No title";
          final snippet = item['snippet'] ?? "";
          searchData += "${i + 1}. $title\nDescription: $snippet\n\n";
        }
        return searchData;
      } else {
        return "Search unavailable: HTTP ${response.statusCode}";
      }
    } catch (e) {
      return "Search error: $e";
    }
  }

  Future<String> _performScientificSearch(String query) async {
    try {
      final model = GenerativeModel(model: geminiModel, apiKey: geminiAPIKey);
      final content = Content.text(query);
      final response = await model.generateContent([content]);
      
      final answerText = response.text?.trim() ?? "";
      
      if (answerText.isEmpty) {
        return "No scientific information found for '$query'.";
      }

      return "Scientific information for '$query':\n$answerText";
    } catch (e) {
      return "Scientific search error: $e";
    }
  }

  String _cleanResponse(String answer) {
    return answer
        .replaceAll('</s>', '')
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map((line) => line.trim())
        .join('\n');
  }

  Future<Map<String, String>> getResponse(String query, String engineType) async {
    try {
      // Add user message to history with username
      await _addToHistory('user', query, engineType);

      List<Map<String, String>> messages = [
        {"role": "system", "content": _getSystemPrompt(engineType)},
        {"role": "system", "content": _getRealtimeInformation()},
      ];

      // Add limited chat history to messages (last _maxGroqHistoryLength messages)
      final historyMessages = _getFormattedHistory(engineType);
      messages.addAll(historyMessages);

      // Add engine-specific context
      switch (engineType) {
        case realtime:
          final searchResults = await _performWebSearch(query);
          messages.add({"role": "system", "content": searchResults});
          break;
        
        case scientific:
          final scientificData = await _performScientificSearch(query);
          messages.add({"role": "system", "content": scientificData});
          break;
      }

      // Add current user query
      messages.add({"role": "user", "content": query});

      // Get response from Groq
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $groqAPIKey',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'model': groqModel,
          'messages': messages,
          'max_tokens': engineType == realtime ? 2024 : 1024,
          'temperature': 0.7,
          'top_p': 1,
          'stream': false,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        String answer = data['choices'][0]['message']['content'];
        String cleanedAnswer = _cleanResponse(answer);
        
        // Add assistant response to history with Jarvis name
        await _addToHistory('assistant', cleanedAnswer, engineType);
        
        return {
          'response': cleanedAnswer,
          'engine': 'Jarvis', // Always show as Jarvis to user
          'status': 'success'
        };
      } else {
        final errorResponse = 'Error: HTTP ${response.statusCode}';
        await _addToHistory('assistant', errorResponse, engineType);
        
        return {
          'response': errorResponse,
          'engine': 'Jarvis',
          'status': 'error'
        };
      }
    } catch (e) {
      final errorResponse = 'Something went wrong: $e';
      await _addToHistory('assistant', errorResponse, engineType);
      
      return {
        'response': errorResponse,
        'engine': 'Jarvis',
        'status': 'error'
      };
    }
  }

  // Convenience methods for specific engine types
  Future<Map<String, String>> getGeneralResponse(String query) {
    return getResponse(query, general);
  }

  Future<Map<String, String>> getRealtimeResponse(String query) {
    return getResponse(query, realtime);
  }

  Future<Map<String, String>> getScientificResponse(String query) {
    return getResponse(query, scientific);
  }
}