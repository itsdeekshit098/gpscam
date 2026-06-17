import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../models/photo_record.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../widgets/custom_dialog.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../widgets/ad_banner.dart';

class PhotoDetailScreen extends StatefulWidget {
  final List<PhotoRecord> photos;
  final int initialIndex;

  const PhotoDetailScreen({
    Key? key,
    required this.photos,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  late PageController _pageController;
  late List<PhotoRecord> _photos;
  late int _currentIndex;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _photos = List.from(widget.photos);
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _shareCurrentPhoto() {
    if (_photos.isEmpty) return;
    final photo = _photos[_currentIndex];
    final shareText = '🏷️ ${photo.category} | 👤 ${photo.driverName}\n📍 ${photo.address}\n🌐 ${photo.latitude}, ${photo.longitude}\n📅 ${photo.timestamp}';
    Share.shareXFiles([XFile(photo.filePath)], text: shareText);
  }

  Future<void> _downloadCurrentPhoto() async {
    if (_photos.isEmpty) return;
    final photo = _photos[_currentIndex];
    
    setState(() {
      _isDownloading = true;
    });

    final success = await StorageService.saveToNativeGallery(photo.filePath);

    if (mounted) {
      setState(() {
        _isDownloading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success 
                ? 'Photo downloaded to device gallery successfully!' 
                : 'Failed to download photo. Please try again.',
          ),
          backgroundColor: success ? Colors.green : AppColors.error,
        ),
      );
    }
  }

  Future<void> _confirmDeleteCurrentPhoto() async {
    if (_photos.isEmpty) return;
    
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return CustomConfirmDialog(
          title: 'Delete Photo',
          message: 'Are you sure you want to delete this photo? This action cannot be undone.',
          confirmText: 'Delete',
          confirmColor: Colors.red,
          onConfirm: () async {
            final photoToDelete = _photos[_currentIndex];
            
            // 1. Delete from DB
            if (photoToDelete.id != null) {
              await DatabaseService().deletePhoto(photoToDelete.id!);
            }

            // 2. Delete file
            try {
              final file = File(photoToDelete.filePath);
              if (await file.exists()) {
                await file.delete();
              }
            } catch (e) {
              debugPrint('Error deleting file: $e');
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Photo deleted successfully.'),
                  backgroundColor: Colors.black87,
                ),
              );

              setState(() {
                _photos.removeAt(_currentIndex);
                if (_photos.isEmpty) {
                  Navigator.pop(context); // Close details view if no photos left
                } else {
                  if (_currentIndex >= _photos.length) {
                    _currentIndex = _photos.length - 1;
                  }
                  _pageController.jumpToPage(_currentIndex);
                }
              });
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final currentPhoto = _photos[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          currentPhoto.category,
          style: GoogleFonts.outfit(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          IconButton(
            icon: _isDownloading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : const Icon(Icons.file_download_outlined),
            onPressed: _isDownloading ? null : _downloadCurrentPhoto,
            tooltip: 'Download',
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareCurrentPhoto,
            tooltip: 'Share',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _confirmDeleteCurrentPhoto,
            tooltip: 'Delete',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _photos.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final photo = _photos[index];
                final isCurrent = index == _currentIndex;
                return Hero(
                  tag: isCurrent ? 'photo_${photo.id}' : 'photo_inactive_${photo.id}',
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 3.0,
                    child: Center(
                      child: Image.file(
                        File(photo.filePath),
                        fit: BoxFit.contain,
                        cacheWidth: 1200, // Capping decode size to 1200px to ensure smooth swiping and prevent OOM
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white24,
                              size: 80,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Ad Banner at the bottom of the detail view
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4.0),
            child: AdBanner(size: AdSize.banner),
          ),
        ],
      ),
    );
  }
}
