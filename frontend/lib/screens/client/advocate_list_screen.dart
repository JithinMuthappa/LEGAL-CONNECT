import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../utils/profile_image_widget.dart';
import 'advocate_detail_screen.dart';

class AdvocateListScreen extends StatefulWidget {
  const AdvocateListScreen({super.key});

  @override
  State<AdvocateListScreen> createState() => _AdvocateListScreenState();
}

class _AdvocateListScreenState extends State<AdvocateListScreen> {
  List<dynamic> _advocates = [];
  List<dynamic> _filtered = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAdvocates();
  }

  Future<void> _loadAdvocates() async {
    final response = await ApiService.get(ApiConstants.getAllAdvocates);
    if (response['success'] == true) {
      setState(() {
        _advocates = response['advocates'];
        _filtered = _advocates;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _search(String query) {
    setState(() {
      _filtered = _advocates.where((a) {
        final name = a['full_name'].toString().toLowerCase();
        final spec = a['specialization'].toString().toLowerCase();
        final city = a['city'].toString().toLowerCase();
        return name.contains(query.toLowerCase()) ||
            spec.contains(query.toLowerCase()) ||
            city.contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.darkBlue,
        title: const Text('Find Advocates',
            style: TextStyle(color: AppColors.textGold)),
        iconTheme: const IconThemeData(color: AppColors.textGold),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                ),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  onChanged: _search,
                  decoration: const InputDecoration(
                    hintText: 'Search by name, specialization, city...',
                    hintStyle: TextStyle(color: AppColors.textSecondary),
                    prefixIcon: Icon(Icons.search, color: AppColors.accent),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent))
                  : _filtered.isEmpty
                      ? const Center(
                          child: Text('No advocates found',
                              style: TextStyle(color: AppColors.textSecondary)))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filtered.length,
                          itemBuilder: (context, index) {
                            return _buildAdvocateCard(_filtered[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvocateCard(Map<String, dynamic> advocate) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AdvocateDetailScreen(advocate: advocate),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProfileImageWidget(
                  imageUrl: advocate['profile_image'],
                  size: 65,
                  iconSize: 32,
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
                          style: const TextStyle(
                              color: AppColors.textGold,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(Icons.star_rounded,
                              color: AppColors.accent, size: 15),
                          SizedBox(width: 3),
                          Text('Verified legal professional',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    color: AppColors.accent, size: 16),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildChip(Icons.location_on, advocate['city'] ?? ''),
                const SizedBox(width: 8),
                _buildChip(
                    Icons.work, '${advocate['experience_years']} yrs exp'),
              ],
            ),
            if (advocate['bio'] != null &&
                advocate['bio'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                advocate['bio'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.accent, size: 14),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}
