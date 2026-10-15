import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';
import '../auth/login_screen.dart';
import '../chat/chat_screen.dart';
import '../messages/inbox_screen.dart';
import '../news/news_screen.dart';
import 'advocate_profile_screen.dart';
import 'achievements_screen.dart';
import '../../services/notification_service.dart';
import '../calendar/calendar_screen.dart';

class AdvocateDashboardScreen extends StatefulWidget {
  const AdvocateDashboardScreen({super.key});

  @override
  State<AdvocateDashboardScreen> createState() =>
      _AdvocateDashboardScreenState();
}

class _AdvocateDashboardScreenState extends State<AdvocateDashboardScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  int _unreadCount = 0;
  Map<String, dynamic>? _latestMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadUnreadCount();
    _loadLatestMessage();
    _startUnreadTimer();
  }

  void _startUnreadTimer() {
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        _loadUnreadCount();
        _startUnreadTimer();
      }
    });
  }

  int _previousUnreadCount = 0;

  Future<void> _loadUnreadCount() async {
    final response = await ApiService.get(ApiConstants.unreadCount);
    if (response['success'] == true) {
      final newCount = response['count'] is int
          ? response['count']
          : int.tryParse('${response['count']}') ?? 0;

      // Show notification if new messages arrived
      if (newCount > _previousUnreadCount && _previousUnreadCount >= 0) {
        final diff = newCount - _previousUnreadCount;
        NotificationService.showMessageNotification(
          senderName: 'LegalConnect',
          message: 'You have $diff new message${diff > 1 ? 's' : ''}!',
        );
      }

      setState(() {
        _previousUnreadCount = _unreadCount;
        _unreadCount = newCount;
      });
    }
  }

  Future<void> _loadProfile() async {
    final response = await ApiService.get(ApiConstants.advocateProfile);
    if (response['success'] == true) {
      setState(() {
        _profile = response['advocate'];
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLatestMessage() async {
    final response = await ApiService.get(ApiConstants.inbox);
    if (!mounted || response['success'] != true) return;
    final messages = List<dynamic>.from(response['messages'] ?? []);
    setState(() {
      _latestMessage = messages.isEmpty
          ? null
          : Map<String, dynamic>.from(messages.first as Map);
    });
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          final pages = [
            null,
            const CalendarScreen(),
            const ChatScreen(),
            const InboxScreen(),
            const AdvocateProfileScreen(),
          ];
          if (index > 0) {
            Navigator.push(
                context, MaterialPageRoute(builder: (_) => pages[index]!));
          }
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendar'),
          NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum),
              label: 'Chat'),
          NavigationDestination(
              icon: Icon(Icons.mail_outline),
              selectedIcon: Icon(Icons.mail),
              label: 'Messages'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent))
              : RefreshIndicator(
                  onRefresh: () async {
                    await _loadProfile();
                    await _loadUnreadCount();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ─── Header ───────────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('ADVOCATE WORKSPACE',
                                      style: TextStyle(
                                          color: AppColors.textGold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.3)),
                                  Text(
                                      'Welcome, ${_profile?['full_name'] ?? 'Counsel'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontFamily: 'serif',
                                          color: AppColors.textPrimary,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                // Message icon with badge
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    IconButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const InboxScreen()),
                                      ).then((_) => _loadUnreadCount()),
                                      icon: const Icon(Icons.message,
                                          color: AppColors.textGold),
                                    ),
                                    if (_unreadCount > 0)
                                      Positioned(
                                        right: 6,
                                        top: 6,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          child: Text(
                                            _unreadCount > 9
                                                ? '9+'
                                                : '$_unreadCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                IconButton(
                                  onPressed: _logout,
                                  icon: const Icon(Icons.logout,
                                      color: AppColors.textGold),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ─── Profile Card ─────────────────────────────
                        if (_profile != null)
                          _buildProfileCard()
                        else
                          _buildCreateProfileCard(),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                                child: _buildStatCard(Icons.markunread_outlined,
                                    '$_unreadCount', 'Unread messages')),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _buildStatCard(
                                    Icons.calendar_today_outlined,
                                    'Calendar',
                                    'Hearings & events')),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _sectionTitle('Recent client activity'),
                        const SizedBox(height: 12),
                        _buildRecentMessageCard(),
                        const SizedBox(height: 24),

                        // ─── Quick Actions ────────────────────────────
                        const Text(
                          'Quick Actions',
                          style: TextStyle(
                            color: AppColors.textGold,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Action list — one below the other
                        _buildListActionCard(
                          Icons.person,
                          'My Profile',
                          'Manage your advocate profile',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const AdvocateProfileScreen()),
                          ).then((_) => _loadProfile()),
                        ),
                        const SizedBox(height: 12),
                        _buildListActionCard(
                          Icons.emoji_events,
                          'Achievements',
                          'View and add your achievements',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AchievementsScreen(
                                advocateId: _profile?['id'] ?? 0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildListActionCard(
                          Icons.smart_toy,
                          'AI Assistant',
                          'Get AI-powered legal help',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ChatScreen()),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildListActionCard(
                          Icons.calendar_month,
                          'Calendar',
                          'Manage hearing dates and reminders',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CalendarScreen()),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildListActionCard(
                          Icons.article,
                          'Legal News',
                          'Latest law headlines and updates',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const NewsScreen()),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Messages with badge
                        _buildMessagesActionCard(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  // ─── List Style Action Card ─────────────────────────────────────────────
  Widget _sectionTitle(String title) => Row(
        children: [
          Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 9),
          Text(title,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ],
      );

  Widget _buildStatCard(IconData icon, String value, String label) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(.08))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 11)),
        ]),
      );

  Widget _buildRecentMessageCard() {
    final message = _latestMessage;
    if (message == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(.08))),
        child: const Text('No client conversations yet.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    final mine = message['sender_id'] == _profile?['user_id'];
    final name = mine ? message['receiver_name'] : message['sender_name'];
    final image = mine ? message['receiver_image'] : message['sender_image'];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const InboxScreen()))
          .then((_) => _loadLatestMessage()),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accent.withOpacity(.28))),
        child: Row(children: [
          ProfileImageWidget(
              imageUrl: image?.toString(), size: 52, iconSize: 26),
          const SizedBox(width: 13),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(name?.toString() ?? 'Client',
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                    message['content']?.toString().isNotEmpty == true
                        ? message['content'].toString()
                        : 'Sent an attachment',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
              ])),
          const Icon(Icons.arrow_forward_ios,
              color: AppColors.accent, size: 15),
        ]),
      ),
    );
  }

  Widget _buildListActionCard(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: AppColors.accent, size: 16),
          ],
        ),
      ),
    );
  }

  // ─── Messages Card with Badge ───────────────────────────────────────────
  Widget _buildMessagesActionCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const InboxScreen()),
      ).then((_) => _loadUnreadCount()),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _unreadCount > 0
                ? AppColors.accent.withOpacity(0.8)
                : AppColors.accent.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      const Icon(Icons.message, color: Colors.white, size: 24),
                ),
                if (_unreadCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        _unreadCount > 9 ? '9+' : '$_unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Messages',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  Text(
                    _unreadCount > 0
                        ? '$_unreadCount unread message${_unreadCount > 1 ? 's' : ''}'
                        : 'View your inbox',
                    style: TextStyle(
                      color: _unreadCount > 0
                          ? AppColors.accent
                          : AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: AppColors.accent, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          ProfileImageWidget(
            imageUrl: _profile?['profile_image'],
            size: 70,
            iconSize: 35,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _profile?['full_name'] ?? '',
                  style: const TextStyle(
                    color: AppColors.textGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _profile?['specialization'] ?? '',
                  style: const TextStyle(color: AppColors.accent, fontSize: 14),
                ),
                Text(
                  '${_profile?['experience_years']} yrs • ${_profile?['city']}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateProfileCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdvocateProfileScreen()),
      ).then((_) => _loadProfile()),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.add_circle, color: AppColors.accent, size: 40),
            SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Your Profile',
                  style: TextStyle(
                    color: AppColors.textGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Set up your advocate profile',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
