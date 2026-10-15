import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';
import '../messages/conversation_screen.dart';

class AdvocateDetailScreen extends StatefulWidget {
  final Map<String, dynamic> advocate;
  const AdvocateDetailScreen({super.key, required this.advocate});

  @override
  State<AdvocateDetailScreen> createState() => _AdvocateDetailScreenState();
}

class _AdvocateDetailScreenState extends State<AdvocateDetailScreen> {
  List<dynamic> _achievements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    final response = await ApiService.get(
      '${ApiConstants.achievements}/${widget.advocate['id']}',
    );
    if (response['success'] == true) {
      setState(() {
        _achievements = response['achievements'];
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _makeCall(String? phone) async {
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No phone number available'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final clean = phone.replaceAll(RegExp(r'[^\d\+]+'), '');
    final uri = Uri.parse('tel:$clean');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open phone dialer'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final advocate = widget.advocate;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: AppColors.darkBlue,
              iconTheme: const IconThemeData(color: AppColors.textGold),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 60),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.accent, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withOpacity(0.4),
                              blurRadius: 20,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: ProfileImageWidget(
                          imageUrl: advocate['profile_image'],
                          size: 110,
                          iconSize: 55,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            advocate['full_name'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'serif',
                              color: AppColors.textPrimary,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Icon(Icons.verified_rounded,
                              color: AppColors.accent, size: 19),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        advocate['specialization'] ?? '',
                        style: const TextStyle(
                            color: AppColors.accent, fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded,
                              color: AppColors.accent, size: 17),
                          Icon(Icons.star_rounded,
                              color: AppColors.accent, size: 17),
                          Icon(Icons.star_rounded,
                              color: AppColors.accent, size: 17),
                          Icon(Icons.star_rounded,
                              color: AppColors.accent, size: 17),
                          Icon(Icons.star_half_rounded,
                              color: AppColors.accent, size: 17),
                          SizedBox(width: 6),
                          Text('4.8  •  Verified advocate',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child:
                            CircularProgressIndicator(color: AppColors.accent),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Stats Row
                          Row(
                            children: [
                              Expanded(
                                child: _buildInfoCard(
                                  Icons.work,
                                  '${advocate['experience_years']} Yrs',
                                  'Experience',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildInfoCard(
                                  Icons.location_on,
                                  advocate['city'] ?? 'N/A',
                                  'Location',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildInfoCard(
                                  Icons.emoji_events,
                                  '${_achievements.length}',
                                  'Awards',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Contact Info
                          _buildSection(
                            'Contact Information',
                            Column(
                              children: [
                                _buildContactRow(
                                    Icons.email, advocate['email'] ?? 'N/A'),
                                if (advocate['phone'] != null &&
                                    advocate['phone'].toString().isNotEmpty)
                                  _buildContactRow(Icons.phone,
                                      advocate['phone'].toString()),
                                _buildContactRow(
                                  Icons.badge,
                                  'Bar Council: ${advocate['bar_council_number'] ?? 'N/A'}',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Bio
                          if (advocate['bio'] != null &&
                              advocate['bio'].toString().isNotEmpty)
                            _buildSection(
                              'About',
                              Text(
                                advocate['bio'],
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          const SizedBox(height: 20),

                          // Specialization
                          _buildSection(
                            'Specialization',
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: AppColors.goldGradient,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                advocate['specialization'] ?? '',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Achievements
                          _buildSection(
                            'Achievements & Awards',
                            _achievements.isEmpty
                                ? const Text(
                                    'No achievements listed yet.',
                                    style: TextStyle(
                                        color: AppColors.textSecondary),
                                  )
                                : Column(
                                    children: _achievements
                                        .map((a) => _buildAchievementCard(a))
                                        .toList(),
                                  ),
                          ),
                          const SizedBox(height: 30),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ConversationScreen(
                                        otherUserId: advocate['user_id'],
                                        otherUserName:
                                            advocate['full_name']?.toString() ??
                                                '',
                                        otherUserImage:
                                            advocate['profile_image'],
                                        otherUserPhone:
                                            advocate['phone']?.toString(),
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.message,
                                      color: Colors.white, size: 18),
                                  label: const Text(
                                    'Message',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _makeCall(advocate['phone']?.toString()),
                                  icon: const Icon(Icons.call,
                                      color: Colors.white, size: 18),
                                  label: const Text(
                                    'Call',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.accent, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
              textAlign: TextAlign.center),
          Text(label,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildSection(String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    color: AppColors.textGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        content,
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildContactRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(Map<String, dynamic> achievement) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.emoji_events, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(achievement['title'] ?? '',
                    style: const TextStyle(
                        color: AppColors.textGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                if (achievement['description'] != null)
                  Text(achievement['description'],
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                Text('${achievement['year']}',
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
