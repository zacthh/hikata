import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:provider/provider.dart';

class HeroProfil extends StatefulWidget {
  final List<String> avatars;

  const HeroProfil({super.key, required this.avatars});

  @override
  State<HeroProfil> createState() => _HeroProfilState();
}

class _HeroProfilState extends State<HeroProfil> {
  bool _isUploading = false;

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context); // Close bottom sheet
    final profileProvider = context.read<ProfileProvider>();
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 200,
        maxHeight: 200,
        imageQuality: 50,
      );

      if (pickedFile != null) {
        setState(() {
          _isUploading = true;
        });
        
        final success = await profileProvider.updateProfilePicture(File(pickedFile.path));
      
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        
        if (!mounted) return;
        
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal. Pastikan koneksi lancar dan Firebase Storage Rules sudah mengizinkan upload (allow read, write).'), backgroundColor: Colors.red, duration: Duration(seconds: 4)),
          );
        }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showPickerBottomSheet() {
    final colors = context.hiKata;
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.t.profile.chooseAvatar,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2E9E5B)),
                title: Text('Ambil dari Kamera', style: TextStyle(fontFamily: 'Poppins', color: colors.textPrimary)),
                onTap: () => _pickImage(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2E9E5B)),
                title: Text('Pilih dari Galeri', style: TextStyle(fontFamily: 'Poppins', color: colors.textPrimary)),
                onTap: () => _pickImage(ImageSource.gallery),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showEditNameDialog() {
    final colors = context.hiKata;
    final profileProvider = context.read<ProfileProvider>();
    final controller = TextEditingController(text: profileProvider.userName);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Edit Nama',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(
              fontFamily: 'Poppins',
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Nama baru',
              hintStyle: TextStyle(color: colors.textMuted),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.divider),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF2E9E5B), width: 2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Batal',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  final success = await profileProvider.updateName(newName);
                  if (success) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Nama berhasil diperbarui!')),
                    );
                  }
                }
              },
              child: const Text(
                'Simpan',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF2E9E5B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: topPadding + 16,
        bottom: 20,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        color: Color(0xFF2E9E5B),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.t.profile.title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 22),
                tooltip: 'Edit Nama',
                onPressed: _showEditNameDialog,
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              GestureDetector(
                onTap: _isUploading ? null : _showPickerBottomSheet,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white24,
                      backgroundImage: profileProvider.photoUrl != null && profileProvider.photoUrl!.isNotEmpty
                          ? (profileProvider.photoUrl!.startsWith('data:image') 
                              ? MemoryImage(base64Decode(profileProvider.photoUrl!.split(',').last)) as ImageProvider
                              : NetworkImage('${profileProvider.photoUrl}${profileProvider.photoUrl!.contains('?') ? '&' : '?'}v=${DateTime.now().millisecondsSinceEpoch}'))
                          : null,
                      child: (profileProvider.photoUrl == null || profileProvider.photoUrl!.isEmpty)
                          ? const Icon(Icons.person, color: Colors.white, size: 40)
                          : null,
                    ),
                    if (_isUploading)
                      const Positioned.fill(
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      )
                    else
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: Color(0xFF2E9E5B),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileProvider.userName,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profileProvider.userEmail.isNotEmpty) ...[
                      SizedBox(height: 2),
                      Text(
                        profileProvider.userEmail,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    SizedBox(height: 4),
                    Text(
                      context.t.profile.joinedSince(
                        date: profileProvider.joinDate,
                      ),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

