import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/api_constants.dart';
import '../../services/api_service.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _barCouncilController = TextEditingController();
  String _selectedRole = 'client';
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _barCouncilController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackbar('Please fill all fields', isError: true);
      return;
    }

    if (_selectedRole == 'advocate' && _barCouncilController.text.isEmpty) {
      _showSnackbar('Bar Council Number is required', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final payload = {
      'email': _emailController.text.trim(),
      'password': _passwordController.text,
      'role': _selectedRole,
    };
    if (_selectedRole == 'advocate') {
      payload['bar_council_number'] = _barCouncilController.text.trim();
    }

    try {
      final response = await ApiService.post(
        ApiConstants.register,
        payload,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => {
          'success': false,
          'message': 'Request timed out. Please try again.',
        },
      );

      setState(() => _isLoading = false);

      if (response['success'] == true) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              email: _emailController.text.trim(),
              role: _selectedRole,
            ),
          ),
        );
      } else {
        _showSnackbar(
            response['message'] ?? 'Registration failed',
            isError: true);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackbar('Network error. Please try again.', isError: true);
    }
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration:
            const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height -
                    MediaQuery.of(context).padding.top -
                    MediaQuery.of(context).padding.bottom,
              ),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios,
                            color: AppColors.textGold),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textGold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Join LegalConnect today',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 16),
                      ),
                      const SizedBox(height: 40),
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _passwordController,
                        label: 'Password',
                        icon: Icons.lock_outline,
                        isPassword: true,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.accent.withOpacity(0.3)),
                        ),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedRole,
                            dropdownColor: AppColors.cardBackground,
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down,
                                color: AppColors.accent),
                            items: const [
                              DropdownMenuItem(
                                value: 'client',
                                child: Row(
                                  children: [
                                    Icon(Icons.person,
                                        color: AppColors.accent),
                                    SizedBox(width: 10),
                                    Text('Client',
                                        style: TextStyle(
                                            color:
                                                AppColors.textPrimary)),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'advocate',
                                child: Row(
                                  children: [
                                    Icon(Icons.gavel,
                                        color: AppColors.accent),
                                    SizedBox(width: 10),
                                    Text('Advocate',
                                        style: TextStyle(
                                            color:
                                                AppColors.textPrimary)),
                                  ],
                                ),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _selectedRole = value!),
                          ),
                        ),
                      ),
                      if (_selectedRole == 'advocate') ...[
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _barCouncilController,
                          label: 'Bar Council Number',
                          icon: Icons.badge,
                          keyboardType: TextInputType.text,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color:
                                    AppColors.accent.withOpacity(0.4)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline,
                                  color: AppColors.accent, size: 18),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Advocate accounts require admin verification before login access is granted.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 5,
                          ),
                          child: _isLoading
                              ? const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      'Sending OTP...',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16),
                                    ),
                                  ],
                                )
                              : Text(
                                  _selectedRole == 'advocate'
                                      ? 'Submit Application'
                                      : 'Register',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Already have an account? Login',
                            style:
                                TextStyle(color: AppColors.textGold),
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: AppColors.accent.withOpacity(0.3)),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword ? _obscurePassword : false,
        keyboardType: keyboardType,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle:
              const TextStyle(color: AppColors.textSecondary),
          prefixIcon: Icon(icon, color: AppColors.accent),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}