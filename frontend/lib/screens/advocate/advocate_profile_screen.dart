import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import '../../services/upload_service.dart';

class AdvocateProfileScreen extends StatefulWidget {
  const AdvocateProfileScreen({super.key});

  @override
  State<AdvocateProfileScreen> createState() => _AdvocateProfileScreenState();
}

class _AdvocateProfileScreenState extends State<AdvocateProfileScreen> {
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _specializationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();
  final _barCouncilController = TextEditingController();
  bool _isLoading = false;
  bool _isEditing = false;
  bool _isUploadingImage = false;
  Map<String, dynamic>? _profile;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final response = await ApiService.get(
      '${ApiConstants.advocateProfile}?t=${DateTime.now().millisecondsSinceEpoch}',
    );
    if (response['success'] == true) {
      final profile = response['advocate'];
      setState(() {
        _profile = profile;
        _fullNameController.text = profile['full_name'] ?? '';
        _phoneController.text = profile['phone'] ?? '';
        _cityController.text = profile['city'] ?? '';
        _specializationController.text = profile['specialization'] ?? '';
        _experienceController.text =
            profile['experience_years']?.toString() ?? '';
        _bioController.text = profile['bio'] ?? '';
        _barCouncilController.text = profile['bar_council_number'] ?? '';
        _selectedImage = null; // Reset selected image after reload
      });
    }
  }

  Future<void> _pickImage() async {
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
              'Select Photo',
              style: TextStyle(
                color: AppColors.textGold,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildImageOption(
                  Icons.camera_alt,
                  'Camera',
                  () async {
                    Navigator.pop(context);
                    final picked = await _picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 70,
                    );
                    if (picked != null) {
                      setState(() => _selectedImage = File(picked.path));
                      await _uploadImage();
                    }
                  },
                ),
                _buildImageOption(
                  Icons.photo_library,
                  'Gallery',
                  () async {
                    Navigator.pop(context);
                    final picked = await _picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 70,
                    );
                    if (picked != null) {
                      setState(() => _selectedImage = File(picked.path));
                      await _uploadImage();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadImage() async {
    if (_selectedImage == null) return;
    setState(() => _isUploadingImage = true);

    final imageUrl = await UploadService.uploadProfileImage(_selectedImage!);

    setState(() => _isUploadingImage = false);

    if (imageUrl != null) {
      setState(() {
        if (_profile != null) {
          _profile!['profile_image'] = imageUrl;
        }
      });
      _showSnackbar('Profile image updated! ✅');
      await _loadProfile();
    } else {
      _showSnackbar('Failed to upload image', isError: true);
    }
  }

  Widget _buildImageOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (_fullNameController.text.isEmpty ||
        _specializationController.text.isEmpty ||
        _barCouncilController.text.isEmpty) {
      _showSnackbar('Please fill required fields', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final data = {
      'full_name': _fullNameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'city': _cityController.text.trim(),
      'specialization': _specializationController.text.trim(),
      'experience_years': int.tryParse(_experienceController.text) ?? 0,
      'bio': _bioController.text.trim(),
      'bar_council_number': _barCouncilController.text.trim(),
    };

    Map<String, dynamic> response;
    if (_profile == null) {
      response = await ApiService.post(
        ApiConstants.advocateProfile,
        data,
        requiresAuth: true,
      );
    } else {
      response = await ApiService.put(ApiConstants.advocateProfile, data);
    }

    setState(() => _isLoading = false);

    if (response['success'] == true) {
      _showSnackbar('Profile saved successfully! ✅');
      setState(() => _isEditing = false);
      await _loadProfile();
    } else {
      _showSnackbar(response['message'] ?? 'Failed to save', isError: true);
    }
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.darkBlue,
        title: const Text(
          'My Profile',
          style: TextStyle(color: AppColors.textGold),
        ),
        iconTheme: const IconThemeData(color: AppColors.textGold),
        actions: [
          IconButton(
            onPressed: () => setState(() => _isEditing = !_isEditing),
            icon: Icon(
              _isEditing ? Icons.close : Icons.edit,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // Profile Image
              Center(
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.goldGradient,
                        border: Border.all(color: AppColors.accent, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withOpacity(0.4),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: _isUploadingImage
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: Colors.white))
                          : _selectedImage != null
                              ? ClipOval(
                                  child: Image.file(
                                    _selectedImage!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : _profile?['profile_image'] != null
                                  ? ClipOval(
                                      child: _profile!['profile_image']
                                              .toString()
                                              .startsWith('data:')
                                          ? Image.memory(
                                              Uri.parse(_profile![
                                                      'profile_image'])
                                                  .data!
                                                  .contentAsBytes(),
                                              fit: BoxFit.cover,
                                              gaplessPlayback: true,
                                              filterQuality:
                                                  FilterQuality.medium,
                                            )
                                          : Image.network(
                                              _profile!['profile_image'],
                                              fit: BoxFit.cover,
                                              gaplessPlayback: true,
                                              filterQuality:
                                                  FilterQuality.medium,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(
                                                Icons.person,
                                                color: Colors.white,
                                                size: 60,
                                              ),
                                            ),
                                    )
                                  : const Icon(Icons.person,
                                      color: Colors.white, size: 60),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            gradient: AppColors.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Upload hint
              const Text(
                'Tap camera icon to update photo',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(_fullNameController, 'Full Name *', Icons.person),
              const SizedBox(height: 16),
              _buildTextField(_phoneController, 'Phone', Icons.phone,
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(_cityController, 'City', Icons.location_on),
              const SizedBox(height: 16),
              _buildTextField(
                  _specializationController, 'Specialization *', Icons.gavel),
              const SizedBox(height: 16),
              _buildTextField(
                _experienceController,
                'Experience (Years)',
                Icons.work,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                  _barCouncilController, 'Bar Council Number *', Icons.badge),
              const SizedBox(height: 16),
              _buildTextField(_bioController, 'Bio', Icons.info_outline,
                  maxLines: 3),
              const SizedBox(height: 30),
              // Always show save button when editing
              if (_isEditing || _profile == null)
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveProfile,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.save, color: Colors.white),
                    label: Text(
                      _profile == null ? 'Create Profile' : 'Save Changes',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: TextField(
        controller: controller,
        enabled: _isEditing || _profile == null,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          prefixIcon: Icon(icon, color: AppColors.accent),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}
