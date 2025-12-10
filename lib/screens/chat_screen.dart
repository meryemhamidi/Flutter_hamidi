import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../services/chat_service.dart';
import '../services/user_session.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  String _currentStreamResponse = "";
  late String _username;

  @override
  void initState() {
    super.initState();
    ChatService().initialize();
    _username = UserSession.instance.username;
    _addInitialMessage();
  }

  void _addInitialMessage() {
    setState(() {
      _messages.add({
        'role': 'bot',
        'content': "Hello $_username! 👋\n\nI am your EMSI Assistant. I'm here to help you navigate the app, identify fruits, or answer any questions you have about the school.\n\nHow can I help you today?"
      });
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _isLoading = true;
      _currentStreamResponse = "";
      _messages.add({'role': 'bot', 'content': ''});
    });
    _controller.clear();
    _scrollToBottom();

    try {
      await for (var chunk in ChatService().getAnswerStream(text, _messages)) {
        if (!mounted) return;
        setState(() {
          _currentStreamResponse += chunk;
          _messages.last['content'] = _currentStreamResponse;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.last['content'] = "Error: $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserSession.instance,
      builder: (context, child) {
        final session = UserSession.instance;
        final isDark = session.isDarkMode;
        
        return Scaffold(
          extendBodyBehindAppBar: false,
          backgroundColor: session.backgroundColor,
          appBar: AppBar(
            elevation: 0,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark 
                      ? [Colors.grey.shade900, Colors.grey.shade800]
                      : [session.themeColor, session.themeColor.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            title: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white24,
                  child: Text('AI', style: TextStyle(color: Colors.white)),
                ),
                SizedBox(width: 10),
                Text("EMSI Assistant", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
              ],
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onPressed: () {},
              )
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark 
                    ? [Colors.grey.shade900, Colors.black]
                    : [Colors.grey.shade50, Colors.grey.shade100],
              ),
            ),
            child: Column(
              children: [
                // Greeting Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome, $_username!",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : session.themeColor.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "I am ready to assist you.",
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isUser = msg['role'] == 'user';
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isUser) 
                              CircleAvatar(
                                backgroundColor: isDark ? Colors.grey.shade700 : session.themeColor.withOpacity(0.1),
                                child: Icon(Icons.smart_toy, color: isDark ? Colors.white70 : session.themeColor, size: 20),
                              ),
                            if (!isUser) const SizedBox(width: 8),
                            
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isUser 
                                      ? (isDark ? session.themeColor.withOpacity(0.5) : session.themeColor) 
                                      : (isDark ? Colors.grey.shade800 : Colors.white),
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(20),
                                    topRight: const Radius.circular(20),
                                    bottomLeft: isUser ? const Radius.circular(20) : Radius.zero,
                                    bottomRight: isUser ? Radius.zero : const Radius.circular(20),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 5,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: isUser 
                                    ? Text(
                                        msg['content']!,
                                        style: const TextStyle(color: Colors.white, fontSize: 16),
                                      )
                                    : MarkdownBody(
                                        data: msg['content']!,
                                        styleSheet: MarkdownStyleSheet(
                                          p: TextStyle(fontSize: 16, height: 1.5, color: isDark ? Colors.white : Colors.black87),
                                          code: TextStyle(
                                            backgroundColor: isDark ? Colors.black54 : Colors.grey.shade200,
                                            fontFamily: 'monospace',
                                            fontSize: 14,
                                            color: isDark ? Colors.white : Colors.black87,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            
                            if (isUser) const SizedBox(width: 8),
                            if (isUser)
                              CircleAvatar(
                                backgroundColor: isDark ? Colors.grey.shade700 : Colors.blueGrey.shade100,
                                child: Icon(Icons.person, color: isDark ? Colors.white70 : Colors.blueGrey.shade700, size: 20),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (_isLoading && _currentStreamResponse.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20, 
                          height: 20, 
                          child: CircularProgressIndicator(strokeWidth: 2, color: session.themeColor),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Thinking...", 
                          style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade900 : Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                            ),
                            child: TextField(
                              controller: _controller,
                              style: TextStyle(color: isDark ? Colors.white : Colors.black),
                              decoration: InputDecoration(
                                hintText: "Type your message...",
                                hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                isDense: true,
                              ),
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: _isLoading ? null : _sendMessage,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: _isLoading 
                                    ? [Colors.grey, Colors.grey] 
                                    : [session.themeColor.withOpacity(0.8), session.themeColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isLoading ? Colors.grey : session.themeColor).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }
}
