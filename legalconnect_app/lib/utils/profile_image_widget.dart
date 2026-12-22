import 'dart:convert';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class ProfileImageWidget extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final double iconSize;

  const ProfileImageWidget({
    super.key,
    this.imageUrl,
    this.size = 50,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        gradient: AppColors.goldGradient,
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: _buildImage(),
      ),
    );
  }

  Widget _buildImage() {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _defaultIcon();
    }

    // Handle base64 image
    if (imageUrl!.contains('base64,')) {
      try {
        final base64Str = imageUrl!.split('base64,')[1];
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => _defaultIcon(),
        );
      } catch (e) {
        return _defaultIcon();
      }
    }

    // Handle network image
    if (imageUrl!.startsWith('http')) {
      return Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => _defaultIcon(),
      );
    }

    return _defaultIcon();
  }

  Widget _defaultIcon() {
    return Icon(Icons.person, color: Colors.white, size: iconSize);
  }
}
