import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';

class ConversationScreen extends StatefulWidget {
  final int otherUserId;
  final String otherUserName;
  final String? otherUserImage;
  final String? otherUserPhone;

  const ConversationScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserImage,
    this.otherUserPhone,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _imagePicker = ImagePicker();
  final _audioRecorder = AudioRecorder();
  final _audioPlayer = AudioPlayer();
  List<dynamic> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _isRecording = false;
  int? _currentUserId;
  Set<int> _selectedMessages = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      final user = jsonDecode(userStr);
      _currentUserId = user['id'];
    }
    await _loadConversation();
  }

  Future<void> _loadConversation() async {
    final response = await ApiService.get(
      ApiConstants.conversation(widget.otherUserId),
    );
    if (response['success'] == true) {
      setState(() {
        _messages = (response['messages'] as List<dynamic>)
            .where((message) => message['is_deleted_for_everyone'] != true)
            .toList();
        _isLoading = false;
      });
      _scrollToBottom();
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    setState(() => _isSending = true);
    _messageController.clear();

    final response = await ApiService.post(
      ApiConstants.sendMessage,
      {
        'receiver_id': widget.otherUserId,
        'content': content,
      },
      requiresAuth: true,
    );

    setState(() => _isSending = false);

    if (response['success'] == true) {
      await _loadConversation();
    }
  }

  Future<void> _sendAttachment({
    required List<int> bytes,
    required String name,
    required String type,
  }) async {
    setState(() => _isSending = true);
    final response = await ApiService.post(
      ApiConstants.sendMessage,
      {
        'receiver_id': widget.otherUserId,
        'content': '',
        'attachment_data': 'data:$type;base64,${base64Encode(bytes)}',
        'attachment_name': name,
        'attachment_type': type,
      },
      requiresAuth: true,
    );
    if (mounted) setState(() => _isSending = false);
    if (response['success'] == true) await _loadConversation();
  }

  Future<void> _pickPhoto() async {
    final photo = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (photo == null) return;
    await _sendAttachment(
      bytes: await photo.readAsBytes(),
      name: photo.name,
      type: 'image/${photo.name.split('.').last.toLowerCase()}',
    );
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'xlsx', 'pptx'],
    );
    if (result == null || result.files.single.bytes == null) return;
    final file = result.files.single;
    await _sendAttachment(
      bytes: file.bytes!,
      name: file.name,
      type: 'application/octet-stream',
    );
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      if (mounted) setState(() => _isRecording = false);
      if (path == null) return;
      final file = File(path);
      await _sendAttachment(
        bytes: await file.readAsBytes(),
        name: 'voice_message.m4a',
        type: 'audio/mp4',
      );
      return;
    }

    if (!await _audioRecorder.hasPermission()) {
      _showCallError(
          'Microphone permission is required to record a voice message.');
      return;
    }
    final path =
        '${Directory.systemTemp.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        androidConfig: AndroidRecordConfig(
          audioSource: AndroidAudioSource.mic,
          manageBluetooth: false,
        ),
      ),
      path: path,
    );
    if (mounted) setState(() => _isRecording = true);
  }

  Future<void> _playVoiceMessage(List<int> bytes, String mimeType) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(
        BytesSource(Uint8List.fromList(bytes), mimeType: mimeType),
        ctx: AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        _showCallError(
          'Unable to play this voice message. Please ask the sender to record it again.',
        );
      }
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBackground,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo, color: AppColors.accent),
              title: const Text('Photo',
                  style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto();
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.insert_drive_file, color: AppColors.accent),
              title: const Text('Document',
                  style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _pickDocument();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _callOtherUser() async {
    final phone = widget.otherUserPhone?.trim();
    if (phone == null || phone.isEmpty) {
      _showCallError('This user has not added a phone number yet.');
      return;
    }

    final cleanPhone = phone.replaceAll(RegExp(r'[^\d\+]+'), '');
    final callUri = Uri.parse('tel:$cleanPhone');
    final launched =
        await launchUrl(callUri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showCallError('Unable to start a phone call.');
    }
  }

  void _showCallError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  // Check if all selected messages are sent by current user
  bool get _canDeleteForEveryone {
    for (final messageId in _selectedMessages) {
      final message = _messages.firstWhere(
        (m) => m['id'] == messageId,
        orElse: () => null,
      );
      if (message == null || message['sender_id'] != _currentUserId) {
        return false;
      }
    }
    return true;
  }

  void _showDeleteOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Delete Messages',
              style: TextStyle(
                color: AppColors.textGold,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            // Delete for me
            ListTile(
              leading:
                  const Icon(Icons.delete_outline, color: AppColors.accent),
              title: const Text(
                'Delete for Me',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              subtitle: const Text(
                'Remove from your view only',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(context);
                _deleteMessages(forEveryone: false);
              },
            ),
            const Divider(color: AppColors.surfaceColor),
            // Delete for everyone (only if all messages are sent by me)
            if (_canDeleteForEveryone)
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text(
                  'Delete for Everyone',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text(
                  'Remove for all participants',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessages(forEveryone: true);
                },
              ),
            // Cancel
            ListTile(
              leading: const Icon(Icons.close, color: AppColors.textSecondary),
              title: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              onTap: () {
                Navigator.pop(context);
                _clearSelection();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteMessages({required bool forEveryone}) async {
    final selectedMessageIds = List<int>.from(_selectedMessages);
    final deletedMessageIds = <int>{};
    var deletedCount = 0;

    for (final messageId in selectedMessageIds) {
      final response = await ApiService.delete(
        ApiConstants.deleteMessage(messageId),
        body: {'deleteForEveryone': forEveryone},
      );
      if (response['success'] == true) {
        deletedCount++;
        deletedMessageIds.add(messageId);
      }
    }

    if (!mounted) return;

    setState(() {
      _messages.removeWhere(
          (message) => deletedMessageIds.contains(message['id']));
      _selectedMessages.clear();
      _isSelectionMode = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(deletedCount == selectedMessageIds.length
            ? (forEveryone
                ? 'Messages deleted for everyone!'
                : 'Messages deleted for you!')
            : 'Could not delete all selected messages. Please try again.'),
        backgroundColor:
            deletedCount == selectedMessageIds.length ? AppColors.success : AppColors.error,
      ),
    );

    await _loadConversation();
  }

  void _clearSelection() {
    setState(() {
      _selectedMessages.clear();
      _isSelectionMode = false;
    });
  }

  void _toggleSelection(int messageId) {
    setState(() {
      if (_selectedMessages.contains(messageId)) {
        _selectedMessages.remove(messageId);
        if (_selectedMessages.isEmpty) _isSelectionMode = false;
      } else {
        _selectedMessages.add(messageId);
        _isSelectionMode = true;
      }
    });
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

  bool _isSentByMe(Map<String, dynamic> message) {
    return message['sender_id'] == _currentUserId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.darkBlue,
        iconTheme: const IconThemeData(color: AppColors.textGold),
        title: _isSelectionMode
            ? Text(
                '${_selectedMessages.length} selected',
                style: const TextStyle(
                  color: AppColors.textGold,
                  fontSize: 16,
                ),
              )
            : Row(
                children: [
                  ProfileImageWidget(
                    imageUrl: widget.otherUserImage,
                    size: 40,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.otherUserName,
                      style: const TextStyle(
                        color: AppColors.textGold,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              onPressed: () {
                setState(() {
                  _selectedMessages.clear();
                  _isSelectionMode = false;
                });
              },
              icon: const Icon(Icons.close, color: AppColors.textGold),
            ),
            IconButton(
              onPressed: _showDeleteOptions,
              icon: const Icon(Icons.delete, color: Colors.red),
            ),
          ] else ...[
            IconButton(
              onPressed: _callOtherUser,
              icon: const Icon(Icons.call, color: AppColors.textGold),
              tooltip: 'Call ${widget.otherUserName}',
            ),
          ],
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Column(
          children: [
            if (_isSelectionMode)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.cardBackground,
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppColors.textSecondary, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Long press to select messages',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent))
                  : _messages.isEmpty
                      ? const Center(
                          child: Text(
                            'No messages yet.\nSay hello! 👋',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            return _buildMessageBubble(_messages[index]);
                          },
                        ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isSent = _isSentByMe(message);
    final messageId = message['id'] as int;
    final isSelected = _selectedMessages.contains(messageId);
    final isDeletedForEveryone = message['is_deleted_for_everyone'] == true;
    final hasGoldBackground = !isDeletedForEveryone && (isSent || isSelected);

    return GestureDetector(
      onLongPress: () => _toggleSelection(messageId),
      onTap: () {
        if (_isSelectionMode) _toggleSelection(messageId);
      },
      child: Container(
        color:
            isSelected ? AppColors.accent.withOpacity(0.2) : Colors.transparent,
        child: Align(
          alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            decoration: BoxDecoration(
              gradient: isDeletedForEveryone
                  ? const LinearGradient(
                      colors: [Color(0xFF333333), Color(0xFF444444)])
                  : isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFFD4AF37), Color(0xFFFFD700)])
                      : isSent
                          ? AppColors.goldGradient
                          : AppColors.cardGradient,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isSent ? 16 : 4),
                bottomRight: Radius.circular(isSent ? 4 : 16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (message['attachment_data'] != null)
                  _buildAttachment(message, isSent),
                if ((message['content'] ?? '').toString().isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isDeletedForEveryone)
                        const Icon(Icons.block, color: Colors.grey, size: 14),
                      if (isDeletedForEveryone) const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          isDeletedForEveryone
                              ? 'This message was deleted'
                              : message['content'] ?? '',
                          softWrap: true,
                          style: TextStyle(
                            color: isDeletedForEveryone
                                ? Colors.grey
                                : hasGoldBackground
                                    ? AppColors.darkBlue
                                    : AppColors.textPrimary,
                            fontSize: 14,
                            fontStyle: isDeletedForEveryone
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(message['created_at']),
                      style: TextStyle(
                        color: hasGoldBackground
                            ? AppColors.darkBlue.withOpacity(0.75)
                            : AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_circle,
                          color: hasGoldBackground
                              ? AppColors.darkBlue
                              : Colors.white,
                          size: 12),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttachment(Map<String, dynamic> message, bool isSent) {
    final data = message['attachment_data'] as String?;
    final type = message['attachment_type'] as String? ?? '';
    final name = message['attachment_name'] as String? ?? 'Attachment';
    if (data == null) return const SizedBox.shrink();
    final encoded = data.contains(',') ? data.split(',').last : data;
    final bytes = base64Decode(encoded);
    if (type.startsWith('image/')) {
      return GestureDetector(
        onTap: () => _openAttachment(message),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              bytes,
              width: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 220,
                height: 120,
                child: Center(child: Icon(Icons.broken_image)),
              ),
            ),
          ),
        ),
      );
    }
    if (type.startsWith('audio/')) {
      return IconButton(
        tooltip: 'Play voice message',
        onPressed: () => _playVoiceMessage(bytes, type),
        icon: Icon(Icons.play_circle_fill,
            color: isSent ? AppColors.darkBlue : AppColors.accent, size: 36),
      );
    }
    return InkWell(
      onTap: () => _openAttachment(message),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file,
                color: isSent ? AppColors.darkBlue : AppColors.accent),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color:
                            isSent ? AppColors.darkBlue : AppColors.textPrimary),
                  ),
                  Text(
                    'Tap to download and open',
                    style: TextStyle(
                      color: isSent
                          ? AppColors.darkBlue.withOpacity(0.75)
                          : AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new,
                size: 18,
                color: isSent ? AppColors.darkBlue : AppColors.accent),
          ],
        ),
      ),
    );
  }

  Future<void> _openAttachment(Map<String, dynamic> message) async {
    final data = message['attachment_data'] as String?;
    final originalName = message['attachment_name'] as String? ?? 'attachment';
    final type = message['attachment_type'] as String?;
    if (data == null || data.isEmpty) {
      _showCallError('This attachment is no longer available.');
      return;
    }

    try {
      final encoded = data.contains(',') ? data.split(',').last : data;
      final bytes = base64Decode(encoded);
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final attachmentsDirectory = Directory(
        '${documentsDirectory.path}${Platform.pathSeparator}attachments',
      );
      await attachmentsDirectory.create(recursive: true);

      final safeName = originalName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final file = File(
        '${attachmentsDirectory.path}${Platform.pathSeparator}'
        '${DateTime.now().millisecondsSinceEpoch}_$safeName',
      );
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path, type: type);
      if (result.type != ResultType.done && mounted) {
        _showCallError(result.message.isEmpty
            ? 'No app is available to open this file.'
            : result.message);
      }
    } catch (_) {
      if (mounted) {
        _showCallError('Unable to download or open this attachment.');
      }
    }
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
          IconButton(
            onPressed: _isSending ? null : _showAttachmentOptions,
            icon: const Icon(Icons.attach_file, color: AppColors.accent),
            tooltip: 'Send photo or document',
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _isSending ? null : _toggleRecording,
            icon: Icon(
              _isRecording ? Icons.stop_circle : Icons.mic,
              color: _isRecording ? Colors.red : AppColors.accent,
            ),
            tooltip: _isRecording ? 'Stop recording' : 'Record voice message',
          ),
          const SizedBox(width: 4),
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.goldGradient,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    final date = DateTime.parse(dateStr).toLocal();
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
