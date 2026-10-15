import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';
import '../auth/login_screen.dart';
import '../chat/chat_screen.dart';
import '../messages/inbox_screen.dart';
import '../news/news_screen.dart';
import 'advocate_list_screen.dart';
import 'client_profile_screen.dart';
import '../../services/notification_service.dart';
import '../calendar/calendar_screen.dart';

class ClientDashboardScreen extends StatefulWidget {
  const ClientDashboardScreen({super.key});

  @override
  State<ClientDashboardScreen> createState() => _ClientDashboardScreenState();
}

class _ClientDashboardScreenState extends State<ClientDashboardScreen> {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  String _userName = '';
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _loadUnreadCount();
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

  Future<void> _loadDashboard() async {
    final response = await ApiService.get(ApiConstants.clientDashboard);
    if (response['success'] == true) {
      setState(() {
        _dashboardData = response['dashboard'];
        _userName = _dashboardData?['client']?['full_name'] ?? 'Client';
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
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
        backgroundColor: AppColors.cardBackground,
        indicatorColor: AppColors.accent.withOpacity(.18),
        selectedIndex: 0,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        onDestinationSelected: (index) {
          final pages = [
            null,
            const AdvocateListScreen(),
            const ChatScreen(),
            const InboxScreen(),
            const ClientProfileScreen(),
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
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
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
                    await _loadDashboard();
                    await _loadUnreadCount();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Welcome back,',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    _userName,
                                    style: const TextStyle(
                                      color: AppColors.textGold,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                Stack(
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
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 18,
                                            minHeight: 18,
                                          ),
                                          child: Text(
                                            _unreadCount > 9
                                                ? '9+'
                                                : '$_unreadCount',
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
                                IconButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ClientProfileScreen(),
                                    ),
                                  ).then((_) => _loadDashboard()),
                                  icon: const Icon(Icons.person,
                                      color: AppColors.textGold),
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
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: AppColors.cardGradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.accent.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const AdvocateListScreen()),
                                ),
                                child: _buildStatItem(
                                  Icons.gavel,
                                  '${_dashboardData?['totalAdvocates'] ?? 0}',
                                  'Advocates',
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ChatScreen()),
                                ),
                                child: _buildStatItem(
                                  Icons.star,
                                  'AI',
                                  'Assistant',
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const AdvocateListScreen()),
                                ),
                                child: _buildStatItem(
                                  Icons.search,
                                  'Search',
                                  'Lawyers',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Quick Actions',
                          style: TextStyle(
                            color: AppColors.textGold,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionCard(
                                Icons.search,
                                'Find Lawyer',
                                'Browse advocates',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const AdvocateListScreen()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildActionCard(
                                Icons.smart_toy,
                                'AI Assistant',
                                'Get legal help',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ChatScreen()),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: _buildActionCard(
                            Icons.calendar_month,
                            'Calendar',
                            'Manage events and reminders',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CalendarScreen()),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: _buildActionCard(
                            Icons.article,
                            'Legal News',
                            'Latest law headlines and updates',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const NewsScreen()),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Available Advocates',
                          style: TextStyle(
                            color: AppColors.textGold,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_dashboardData?['recentAdvocates'] != null)
                          ...(_dashboardData!['recentAdvocates'] as List)
                              .map((advocate) => _buildAdvocateCard(advocate)),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accent, size: 28),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: AppColors.textGold,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        Text(label,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _buildActionCard(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
            Text(subtitle,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvocateCard(Map<String, dynamic> advocate) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          ProfileImageWidget(
            imageUrl: advocate['profile_image'],
            size: 50,
            iconSize: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(advocate['full_name'] ?? '',
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                Text(advocate['specialization'] ?? '',
                    style:
                        const TextStyle(color: AppColors.accent, fontSize: 13)),
                Text(
                    '${advocate['experience_years']} years • ${advocate['city']}',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              color: AppColors.accent, size: 16),
        ],
      ),
    );
  }
}
