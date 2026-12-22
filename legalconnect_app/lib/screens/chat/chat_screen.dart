import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  final List<Map<String, String>> _history = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() {
    setState(() {
      _messages.add({
        'role': 'assistant',
        'type': 'general',
        'content':
            '⚖️ Welcome to LegalConnect AI Assistant!\n\nI can help you with:\n• Understanding your legal rights\n• Legal FAQs under Indian Law\n• Finding the right lawyer\n• General legal guidance\n\nHow can I assist you today?',
      });
    });
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'type': 'user', 'content': message});
      _history.add({'role': 'user', 'content': message});
      _isLoading = true;
    });

    _messageController.clear();
    _scrollToBottom();

    final response = await ApiService.post(
      ApiConstants.chatMessage,
      {'message': message, 'history': _history},
      requiresAuth: false,
    );

    setState(() => _isLoading = false);

    if (response['success'] == true) {
      final type = response['type'] ?? 'general';

      if (type == 'legal') {
        final data = response['data'] as Map<String, dynamic>? ?? {};
        final advocates = response['advocates'] as List? ?? [];
        setState(() {
          _messages.add({
            'role': 'assistant',
            'type': 'legal',
            'data': data,
            'advocates': advocates,
          });
          _history.add({
            'role': 'assistant',
            'content':
                'Legal information provided for: ${data['case_type'] ?? 'Legal query'}',
          });
        });
      } else {
        final reply = response['reply'] ?? 'I am here to help!';
        setState(() {
          _messages.add({
            'role': 'assistant',
            'type': 'general',
            'content': reply,
          });
          _history.add({'role': 'assistant', 'content': reply});
        });
      }
    } else {
      final legalAnalysis = _offlineLegalAnalysis(message);
      setState(() {
        if (legalAnalysis != null) {
          _messages.add({
            'role': 'assistant',
            'type': 'legal',
            'data': legalAnalysis,
            'advocates': const [],
          });
        } else {
          _messages.add({
            'role': 'assistant',
            'type': 'general',
            'content': _offlineGuidance(message),
          });
        }
      });
    }

    _scrollToBottom();
  }

  String _offlineGuidance(String message) {
    final query = message.toLowerCase();
    if (query.contains('divorce') ||
        query.contains('marriage') ||
        query.contains('maintenance')) {
      return 'For a family-law matter, keep relevant marriage, financial, and communication records. A family-law advocate can explain the appropriate next steps for your situation.';
    }
    if (query.contains('property') ||
        query.contains('land') ||
        query.contains('rent')) {
      return 'For a property matter, preserve sale deeds, agreements, payment records, and related communications. A property advocate can review them and advise on the appropriate remedy.';
    }
    if (query.contains('police') ||
        query.contains('theft') ||
        query.contains('crime') ||
        query.contains('fir')) {
      return 'For a criminal-law concern, preserve evidence and make a note of dates, witnesses, and communications. Please consult a criminal-law advocate promptly for advice specific to your situation.';
    }
    return 'I can help you with general legal guidance. Please describe your issue, important dates, and documents involved. For urgent matters, contact a qualified advocate directly.';
  }

  Map<String, dynamic>? _offlineLegalAnalysis(String message) {
    final query = message.toLowerCase();
    if (query.contains('harm') ||
        query.contains('hit') ||
        query.contains('assault') ||
        query.contains('neighbour') ||
        query.contains('threat')) {
      return {
        'case_type': 'Assault / Criminal Intimidation',
        'nature': 'Criminal',
        'law': 'Bharatiya Nyaya Sanhita, 2023',
        'sections':
            'Depending on the facts, provisions relating to voluntarily causing hurt and criminal intimidation may apply (formerly IPC Sections 323 and 506).',
        'where_to_file':
            'Nearest police station; you may also seek advice on approaching the local Magistrate.',
        'steps':
            'Move to safety if required. Preserve photographs, medical records, CCTV footage, messages, and witness details. Submit a written complaint at the police station and obtain an acknowledgement or FIR number.',
        'fine_range':
            'Depends on the proved offence and the facts of the case.',
        'compensation':
            'You may ask an advocate about compensation for medical expenses, injury, or other proven loss.',
        'lawyer_type': 'Criminal Lawyer',
      };
    }
    if (query.contains('divorce') ||
        query.contains('marriage') ||
        query.contains('maintenance')) {
      return {
        'case_type': 'Family / Matrimonial Dispute',
        'nature': 'Civil / Family',
        'law': 'Hindu Marriage Act and other applicable personal laws',
        'sections':
            'The relevant provisions depend on marriage, maintenance, and the facts of the matter.',
        'where_to_file': 'Family Court with jurisdiction over the parties.',
        'steps':
            'Keep marriage, financial, and communication records. Consult a family-law advocate before filing.',
        'fine_range': 'Not applicable in most family proceedings.',
        'lawyer_type': 'Family Lawyer'
      };
    }
    if (query.contains('property') ||
        query.contains('land') ||
        query.contains('rent')) {
      return {
        'case_type': 'Property / Possession Dispute',
        'nature': 'Civil',
        'law': 'Transfer of Property Act and applicable state property laws',
        'sections':
            'The applicable provisions depend on ownership documents and the transaction.',
        'where_to_file': 'Civil Court having jurisdiction over the property.',
        'steps':
            'Collect title deeds, agreements, tax receipts, and payment records. Get the documents reviewed by a property advocate.',
        'fine_range':
            'Not applicable; civil relief may include injunction or recovery.',
        'lawyer_type': 'Property Lawyer'
      };
    }
    return null;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.darkBlue,
        title: const Row(
          children: [
            Icon(Icons.balance, color: AppColors.accent),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Legal AI Assistant',
                    style: TextStyle(
                        color: AppColors.textGold,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                Text('Powered by Qwen 3.8',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: AppColors.textGold),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length && _isLoading) {
                    return _buildTypingIndicator();
                  }
                  final message = _messages[index];
                  final isUser = message['role'] == 'user';

                  if (message['type'] == 'legal') {
                    return _buildLegalCard(
                      message['data'] as Map<String, dynamic>,
                      message['advocates'] as List<dynamic>? ?? [],
                    );
                  }

                  return _buildMessageBubble(
                      message['content'] as String? ?? '', isUser);
                },
              ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalCard(Map<String, dynamic> data, List<dynamic> advocates) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.balance, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Legal Analysis',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _buildLegalRow('⚖️ Case Type', data['case_type'] as String?),
                _buildLegalRow('📋 Nature', data['nature'] as String?),
                _buildLegalRow('📖 Law', data['law'] as String?),
                _buildLegalRow('🔖 Sections', data['sections'] as String?),
                _buildLegalRow(
                    '🏛️ Where to File', data['where_to_file'] as String?),
                _buildLegalRow('✅ Steps', data['steps'] as String?),
                _buildLegalRow('💰 Fine Range', data['fine_range'] as String?),
                _buildLegalRow(
                    '🤝 Compensation', data['compensation'] as String?),
                _buildLegalRow(
                    '👨‍⚖️ Lawyer Needed', data['lawyer_type'] as String?),
              ],
            ),
          ),
          if (advocates.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.people,
                          color: AppColors.accent, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Recommended ${data['lawyer_type']} Lawyers',
                        style: const TextStyle(
                          color: AppColors.textGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...advocates.map((adv) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppColors.accent.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                gradient: AppColors.goldGradient,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person,
                                  color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    adv['full_name'] ?? '',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${adv['specialization']} • ${adv['city']}',
                                    style: const TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 11,
                                    ),
                                  ),
                                  if (adv['phone'] != null &&
                                      adv['phone'].toString().isNotEmpty)
                                    Text(
                                      '📞 ${adv['phone']}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${adv['experience_years']} yrs',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '⚠️ No ${data['lawyer_type']} lawyers registered on LegalConnect yet. Please search manually.',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegalRow(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              color: AppColors.textGold,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String content, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          gradient: isUser ? AppColors.goldGradient : AppColors.cardGradient,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Text(
          content,
          style: TextStyle(
            color: isUser ? Colors.white : AppColors.textPrimary,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 40,
              child: LinearProgressIndicator(
                color: AppColors.accent,
                backgroundColor: AppColors.surfaceColor,
              ),
            ),
            SizedBox(width: 8),
            Text('Analyzing...',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        border: Border(
          top: BorderSide(color: AppColors.accent.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Describe your legal issue...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.goldGradient,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _isLoading ? null : _sendMessage,
              icon: const Icon(Icons.send, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
