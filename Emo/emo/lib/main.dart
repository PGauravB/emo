// main.dart
import 'package:flutter/material.dart';
import 'models/decision_model.dart';
import 'models/jarvis.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jarvis AI Assistant',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1a1a1a),
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSwatch().copyWith(
          secondary: const Color(0xFF00D4AA),
        ),
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final CohereService _decisionModel = CohereService();
  final JarvisEngine _jarvis = JarvisEngine();
  
  final TextEditingController _textController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  String _currentView = 'current'; // 'current' or 'date'

  @override
  void initState() {
    super.initState();
    _loadCurrentChat();
  }

  void _loadCurrentChat() async {
    final history = _jarvis.getRecentChatHistory(limit: 100);
    setState(() {
      _messages.clear();
      for (var message in history) {
        _messages.add(ChatMessage(
          text: message['content'] ?? '',
          isUser: message['role'] == 'user',
          type: message['sender'] ?? 'AI',
          timestamp: DateTime.parse(message['timestamp'] ?? DateTime.now().toIso8601String()),
        ));
      }
      _currentView = 'current';
    });
  }

  void _loadChatForDate(String date) {
    final history = _jarvis.getChatHistoryForDate(date);
    setState(() {
      _messages.clear();
      for (var message in history) {
        _messages.add(ChatMessage(
          text: message['content'] ?? '',
          isUser: message['role'] == 'user',
          type: message['sender'] ?? 'AI',
          timestamp: DateTime.parse(message['timestamp'] ?? DateTime.now().toIso8601String()),
        ));
      }
      _currentView = date;
    });
  }

  void _sendMessage() async {
    String userInput = _textController.text.trim();
    if (userInput.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: userInput, 
        isUser: true, 
        timestamp: DateTime.now()
      ));
      _textController.clear();
      _isLoading = true;
    });

    try {
      List<String> decisions = await _decisionModel.sendMessage(userInput);

      for (String decision in decisions) {
        if (decision.startsWith("exit")) {
          setState(() {
            _messages.add(ChatMessage(
              text: "Goodbye! 👋", 
              isUser: false, 
              timestamp: DateTime.now()
            ));
            _isLoading = false;
          });
          return;
        } else if (decision.startsWith("general")) {
          String query = decision.replaceAll("general", "").trim();
          if (query.isEmpty) query = userInput;
          Map<String, String> response = await _jarvis.getGeneralResponse(query);
          _addBotMessage(response['response']!, response['engine']!);
        } else if (decision.startsWith("realtime")) {
          String query = decision.replaceAll("realtime", "").trim();
          if (query.isEmpty) query = userInput;
          Map<String, String> response = await _jarvis.getRealtimeResponse(query);
          _addBotMessage(response['response']!, response['engine']!);
        } else if (decision.startsWith("scientific")) {
          String query = decision.replaceAll("scientific", "").trim();
          if (query.isEmpty) query = userInput;
          Map<String, String> response = await _jarvis.getScientificResponse(query);
          _addBotMessage(response['response']!, response['engine']!);
        } else {
          _addBotMessage("Action: $decision", "System");
        }
      }
    } catch (e) {
      _addBotMessage("Error: $e", "Error");
    }

    setState(() {
      _isLoading = false;
    });
  }

  void _addBotMessage(String text, String type) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: false,
        type: type,
        timestamp: DateTime.now(),
      ));
    });
  }

  void _clearChatHistory() async {
    await _jarvis.clearChatHistory();
    setState(() {
      _messages.clear();
      _currentView = 'current';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All chat history cleared')),
    );
  }

  void _clearChatHistoryForDate(String date) async {
    await _jarvis.clearChatHistoryForDate(date);
    if (_currentView == date) {
      _loadCurrentChat();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Chat history for $date cleared')),
    );
  }

  void _showChatHistory() {
    final dates = _jarvis.getChatDates();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a1a),
        title: const Row(
          children: [
            Icon(Icons.history, color: Color(0xFF00D4AA)),
            SizedBox(width: 8),
            Text('Chat History by Date', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: dates.isEmpty
              ? const Center(
                  child: Text(
                    'No chat history yet',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : ListView.builder(
                  itemCount: dates.length,
                  itemBuilder: (context, index) {
                    final date = dates[index];
                    final messages = _jarvis.getChatHistoryForDate(date);
                    final messageCount = messages.length;
                    
                    return Card(
                      color: const Color(0xFF2a2a2a),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today, color: Color(0xFF00D4AA)),
                        title: Text(
                          _formatDisplayDate(date),
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '$messageCount messages',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.visibility, color: Color(0xFF00D4AA), size: 20),
                              onPressed: () {
                                Navigator.pop(context);
                                _loadChatForDate(date);
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _clearChatHistoryForDate(date),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: _clearChatHistory,
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Color(0xFF00D4AA))),
          ),
        ],
      ),
    );
  }

  String _formatDisplayDate(String date) {
    final parts = date.split('-');
    if (parts.length == 3) {
      final year = parts[0];
      final month = parts[1];
      final day = parts[2];
      
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      
      final monthName = months[int.parse(month) - 1];
      return '$day $monthName $year';
    }
    return date;
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.smart_toy, color: Color(0xFF00D4AA)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _currentView == 'current' 
                    ? 'Jarvis AI Assistant' 
                    : 'Chat - ${_formatDisplayDate(_currentView)}',
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        actions: [
          if (_currentView != 'current')
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _loadCurrentChat,
              tooltip: 'Back to Current Chat',
            ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: _showChatHistory,
            tooltip: 'Chat History by Date',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: const Color(0xFF1a1a1a),
                  title: const Text('About Jarvis', style: TextStyle(color: Colors.white)),
                  content: const Text(
                    'Powered by:\n• Cohere Decision Model\n• Groq AI Chat\n• Google Custom Search\n• Gemini AI\n\nSupports: General queries, Real-time search, Scientific questions\n\nAll chat history is stored locally and organized by date.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK', style: TextStyle(color: Color(0xFF00D4AA))),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_currentView != 'current')
            Container(
              padding: const EdgeInsets.all(8),
              color: const Color(0xFF00D4AA).withOpacity(0.1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Color(0xFF00D4AA)),
                  const SizedBox(width: 8),
                  Text(
                    'Viewing chat from ${_formatDisplayDate(_currentView)}',
                    style: const TextStyle(color: Color(0xFF00D4AA), fontSize: 12),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black,
                    const Color(0xFF0a0a0a).withOpacity(0.8),
                  ],
                ),
              ),
              child: _messages.isEmpty && _currentView != 'current'
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat, size: 64, color: Colors.white30),
                          SizedBox(height: 16),
                          Text(
                            'No messages on this date',
                            style: TextStyle(color: Colors.white54, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      reverse: false,
                      itemCount: _messages.length + (_isLoading && _currentView == 'current' ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index < _messages.length) {
                          final message = _messages[index];
                          return ChatBubble(
                            text: message.text,
                            isUser: message.isUser,
                            type: message.type,
                            timestamp: message.timestamp,
                          );
                        } else {
                          return const LoadingIndicator();
                        }
                      },
                    ),
            ),
          ),

          if (_currentView == 'current')
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1a1a1a),
                border: Border(top: BorderSide(color: Colors.grey[800]!)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2a2a2a),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: _textController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'Type your message...',
                          hintStyle: TextStyle(color: Colors.white54),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        ),
                        maxLines: null,
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D4AA),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: IconButton(
                      onPressed: _isLoading ? null : _sendMessage,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Icon(Icons.send, color: Colors.black),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final String type;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.type = 'AI',
    required this.timestamp,
  });
}

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final String type;
  final DateTime timestamp;

  const ChatBubble({
    super.key,
    required this.text,
    required this.isUser,
    required this.type,
    required this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF00D4AA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "J",
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF00D4AA) : const Color(0xFF2a2a2a),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isUser)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            type,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      Text(
                        text,
                        style: TextStyle(
                          color: isUser ? Colors.black : Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _formatTime(timestamp),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "G",
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF6B7280),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              "J",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2a2a2a),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Color(0xFF00D4AA)),
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Thinking...',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}