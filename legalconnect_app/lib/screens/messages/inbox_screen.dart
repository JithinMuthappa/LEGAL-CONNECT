import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';
import 'conversation_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<dynamic> _messages = [];
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      final user = jsonDecode(userStr);
      _currentUserId = user['id'];
    }
    await _loadInbox();
  }

  Future<void> _loadInbox() async {
    final response = await ApiService.get(ApiConstants.inbox);
    if (response['success'] == true) {
      setState(() {
        _messages = response['messages'];
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showDeleteDialog(int otherUserId, String otherName) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text(
          'Delete Conversation',
          style: TextStyle(color: AppColors.textGold),
        ),
        content: Text(
          'Delete all messages with $otherName?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteConversation(otherUserId);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteConversation(int otherUserId) async {
    final response = await ApiService.delete(
      ApiConstants.deleteConversation(otherUserId),
    );
    if (response['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation deleted!'),
          backgroundColor: AppColors.success,
        ),
      );
      _loadInbox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.darkBlue,
        title: const Text(
          'Messages',
          style: TextStyle(color: AppColors.textGold),
        ),
        iconTheme: const IconThemeData(color: AppColors.textGold),
        actions: [
          IconButton(
            onPressed: _loadInbox,
            icon: const Icon(Icons.refresh, color: AppColors.textGold),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent))
            : _messages.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.message, color: AppColors.accent, size: 80),
                        SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 18),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Start a conversation with an advocate',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadInbox,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        return _buildMessageCard(_messages[index]);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildMessageCard(Map<String, dynamic> message) {
    final senderId = message['sender_id'];
    final receiverId = message['receiver_id'];
    final isRead = message['is_read'] ?? true;
    final bool iAmSender = senderId == _currentUserId;

    final otherName = iAmSender
        ? (message['receiver_name'] ?? 'Unknown')
        : (message['sender_name'] ?? 'Unknown');

    final otherImage =
        iAmSender ? message['receiver_image'] : message['sender_image'];

    final otherPhone =
        iAmSender ? message['receiver_phone'] : message['sender_phone'];

    final otherUserId = iAmSender ? receiverId : senderId;

    return GestureDetector(
      onLongPress: () => _showDeleteDialog(otherUserId, otherName),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            otherUserId: otherUserId,
            otherUserName: otherName,
            otherUserImage: otherImage,
            otherUserPhone: otherPhone,
          ),
        ),
      ).then((_) => _loadInbox()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? AppColors.accent.withOpacity(0.2)
                : AppColors.accent.withOpacity(0.6),
          ),
        ),
        child: Row(
          children: [
            ProfileImageWidget(
              imageUrl: otherImage,
              size: 55,
              iconSize: 28,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          otherName,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight:
                                isRead ? FontWeight.normal : FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        _formatTime(message['created_at']),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          message['content']?.toString().trim().isNotEmpty ==
                                  true
                              ? message['content'].toString()
                              : 'Sent an attachment',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isRead
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!isRead && !iAmSender)
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    final date = DateTime.parse(dateStr).toLocal();
    final now = DateTime.now();
    if (date.day == now.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day}/${date.month}';
  }
}
