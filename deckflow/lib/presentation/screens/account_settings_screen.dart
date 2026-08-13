import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/routes/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  ConsumerState<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends ConsumerState<AccountSettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  Uint8List? _pickedPhotoBytes;
  String? _photoBase64;
  bool _isSaving = false;

  ImageProvider? _getImageProvider() {
    if (_pickedPhotoBytes != null) {
      return MemoryImage(_pickedPhotoBytes!);
    }
    if (_photoBase64 != null && _photoBase64!.isNotEmpty) {
      if (_photoBase64!.startsWith('http://') || _photoBase64!.startsWith('https://')) {
        return NetworkImage(_photoBase64!);
      }
      try {
        return MemoryImage(base64Decode(_photoBase64!));
      } catch (_) {}
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).value;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _loadInitialProfile();
  }

  Future<void> _loadInitialProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final repo = ref.read(profileRepositoryProvider);
        final profile = await repo.getProfile(user.uid);
        if (profile != null) {
          if (mounted) {
            setState(() {
              _nameController.text = profile.displayName;
              _photoBase64 = profile.photoBase64;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _photoBase64 = user.photoURL;
            });
          }
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null) {
        Uint8List? bytes;
        if (result.files.single.bytes != null) {
          bytes = result.files.single.bytes;
        } else if (result.files.single.path != null) {
          final file = File(result.files.single.path!);
          bytes = await file.readAsBytes();
        }

        if (bytes != null) {
          // Compress picked avatars heavily to 128x128 resolution for space savings in Firestore
          final compressedBytes = await _resizeImage(bytes, 128, 128);
          setState(() {
            _pickedPhotoBytes = compressedBytes;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  Future<Uint8List> _resizeImage(Uint8List data, int width, int height) async {
    final ui.Codec codec = await ui.instantiateImageCodec(data, targetWidth: width, targetHeight: height);
    final ui.FrameInfo fi = await codec.getNextFrame();
    final ByteData? byteData = await fi.image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _saveProfile() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final repo = ref.read(profileRepositoryProvider);
        
        // 1. Convert picked image bytes to base64 if selected
        String photoBase64 = _photoBase64 ?? '';
        if (_pickedPhotoBytes != null) {
          photoBase64 = base64Encode(_pickedPhotoBytes!);
        }

        final displayName = _nameController.text.trim();

        // 2. Update Firestore document
        final profile = UserProfile(
          uid: user.uid,
          displayName: displayName,
          photoBase64: photoBase64,
        );
        await repo.updateProfile(profile);

        // 3. Update Firebase Auth displayName
        if (displayName != (user.displayName ?? '')) {
          await user.updateDisplayName(displayName);
        }
        
        // 4. Update Firebase Auth photoURL (only if it is a standard URL)
        if (photoBase64.isNotEmpty && (photoBase64.startsWith('http://') || photoBase64.startsWith('https://'))) {
          if (photoBase64 != user.photoURL) {
            await user.updatePhotoURL(photoBase64);
          }
        } else {
          if (user.photoURL != null) {
            await user.updatePhotoURL(null);
          }
        }

        // Update email if changed
        if (_emailController.text.trim() != (user.email ?? '')) {
          await user.verifyBeforeUpdateEmail(_emailController.text.trim());
        }

        // Reload user to propagate changes
        await user.reload();
        
        // Invalidate profileProvider and authStateProvider to refresh listeners
        ref.invalidate(profileProvider);
        ref.invalidate(authStateProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully!')),
          );
          context.go(AppRoutes.settings);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      try {
        await ref.read(authServiceProvider).sendPasswordResetEmail(user.email!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password reset email sent!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final uid = user?.uid ?? 'N/A';
    final initial = (_nameController.text.isNotEmpty ? _nameController.text : (user?.email ?? 'D')).substring(0, 1).toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Top App Bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 70,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => context.go(AppRoutes.settings),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Account Settings',
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Form Content
            Positioned.fill(
              top: 70,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar display and upload trigger
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _pickImage,
                            child: Builder(
                              builder: (context) {
                                final imageProvider = _getImageProvider();
                                return Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    color: AppColors.accentSubtle,
                                    border: Border.all(
                                      color: AppColors.accent.withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                    image: imageProvider != null
                                        ? DecorationImage(
                                            image: imageProvider,
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child: imageProvider == null
                                      ? Center(
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              fontSize: 38,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        )
                                      : null,
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.photo_library_rounded, size: 14, color: AppColors.accent),
                            label: const Text(
                              'Change Profile Picture',
                              style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Unique User ID Info Box
                    Text(
                      'UNIQUE USER ID',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      borderRadius: 12,
                      tintColor: Colors.white.withValues(alpha: 0.02),
                      borderColor: Colors.white.withValues(alpha: 0.06),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              uid,
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: uid));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('User ID copied to clipboard!')),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 14, color: Colors.white30),
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Inputs form
                    Text(
                      'DISPLAY NAME',
                      style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.03),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text(
                      'EMAIL ADDRESS',
                      style: AppTextStyles.caption.copyWith(color: Colors.white30, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _emailController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.03),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text(
                                    'Save Changes',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetPassword,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text(
                              'Reset Password via Email',
                              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
