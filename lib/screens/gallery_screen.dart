import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/photo_record.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../widgets/custom_dialog.dart';
import 'photo_detail_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({Key? key}) : super(key: key);

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  String _selectedCategory = 'All';
  List<PhotoRecord> _photos = [];
  bool _isLoading = true;
  bool _isSimpleMode = false;

  // Selection Mode parameters
  bool _isSelectionMode = false;
  final Set<PhotoRecord> _selectedPhotos = {};

  final List<String> _filterCategories = ['All', ...AppConstants.categories];

  @override
  void initState() {
    super.initState();
    _loadModeAndPhotos();
    DatabaseService.dbUpdateNotifier.addListener(_loadPhotos);
  }

  Future<void> _loadModeAndPhotos() async {
    final prefs = await SharedPreferences.getInstance();
    final mode =
        prefs.getString(AppConstants.prefsAppModeKey) ?? AppConstants.modeFleet;
    if (mounted)
      setState(() => _isSimpleMode = mode == AppConstants.modeSimple);
    _loadPhotos();
  }

  @override
  void dispose() {
    DatabaseService.dbUpdateNotifier.removeListener(_loadPhotos);
    super.dispose();
  }

  Future<void> _loadPhotos() async {
    if (!mounted) return;

    final dbService = DatabaseService();
    final photos = await dbService.getPhotosByCategory(_selectedCategory);

    if (mounted) {
      setState(() {
        _photos = photos;
        _isLoading = false;

        // Clean up selected photos that might have been deleted elsewhere
        _selectedPhotos.removeWhere(
          (p) => !photos.any((element) => element.id == p.id),
        );
        if (_selectedPhotos.isEmpty) {
          _isSelectionMode = false;
        }
      });
    }
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _isLoading = true;
      _isSelectionMode = false;
      _selectedPhotos.clear();
    });
    _loadPhotos();
  }

  void _enterSelectionMode(PhotoRecord photo) {
    setState(() {
      _isSelectionMode = true;
      _selectedPhotos.add(photo);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedPhotos.clear();
    });
  }

  void _toggleSelection(PhotoRecord photo) {
    setState(() {
      if (_selectedPhotos.contains(photo)) {
        _selectedPhotos.remove(photo);
        if (_selectedPhotos.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedPhotos.add(photo);
      }
    });
  }

  void _shareSelectedPhotos() {
    if (_selectedPhotos.isEmpty) return;
    final xFiles = _selectedPhotos.map((p) => XFile(p.filePath)).toList();
    final shareText =
        'Sharing ${_selectedPhotos.length} watermarked photos from GPS Camera - GeoProof.';
    Share.shareXFiles(xFiles, text: shareText);
    _exitSelectionMode();
  }

  Future<void> _downloadSelectedPhotos() async {
    if (_selectedPhotos.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    final photosToDownload = List<PhotoRecord>.from(_selectedPhotos);

    int successCount = 0;
    for (final photo in photosToDownload) {
      final success = await StorageService.saveToNativeGallery(photo.filePath);
      if (success) successCount++;
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Successfully downloaded $successCount of ${photosToDownload.length} photos to your native gallery.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      _exitSelectionMode();
    }
  }

  Future<void> _confirmDeleteSelectedPhotos() async {
    if (_selectedPhotos.isEmpty) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return CustomConfirmDialog(
          title: 'Delete Photos',
          message:
              'Are you sure you want to delete the ${_selectedPhotos.length} selected photos? This action cannot be undone.',
          confirmText: 'Delete All',
          confirmColor: Colors.red,
          onConfirm: () async {
            setState(() {
              _isLoading = true;
            });

            final photosToDelete = List<PhotoRecord>.from(_selectedPhotos);
            final List<int> idsToDelete = [];

            for (final photo in photosToDelete) {
              if (photo.id != null) {
                idsToDelete.add(photo.id!);
              }

              // Delete from local file storage
              try {
                final file = File(photo.filePath);
                if (await file.exists()) {
                  await file.delete();
                }
              } catch (e) {
                debugPrint('Error deleting file: $e');
              }
            }

            if (idsToDelete.isNotEmpty) {
              await DatabaseService().deletePhotos(idsToDelete);
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${photosToDelete.length} photos deleted successfully.',
                  ),
                ),
              );
              _exitSelectionMode();
              _loadPhotos();
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _isSelectionMode
          ? _buildSelectionAppBar()
          : _buildDefaultAppBar(),
      body: Column(
        children: [
          // Filter Bar — only in fleet mode and not in selection mode
          if (!_isSelectionMode && !_isSimpleMode)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: _filterCategories.map((category) {
                    final isSelected = category == _selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(
                          category,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          if (selected) _onCategorySelected(category);
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.grey[100],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? Colors.transparent
                                : Colors.grey[200]!,
                            width: 1,
                          ),
                        ),
                        elevation: isSelected ? 2 : 0,
                        pressElevation: 1,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          // Photo Grid
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _photos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No photos found for this category.',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16.0),
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: MediaQuery.of(context).orientation == Orientation.landscape ? 5 : (MediaQuery.of(context).size.width < 360 ? 2 : 3),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.0,
                        ),
                    itemCount: _photos.length,
                    itemBuilder: (context, index) {
                      final photo = _photos[index];
                      final isSelected = _selectedPhotos.contains(photo);

                      return GestureDetector(
                        onTap: () {
                          if (_isSelectionMode) {
                            _toggleSelection(photo);
                          } else {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                transitionDuration: const Duration(
                                  milliseconds: 200,
                                ),
                                reverseTransitionDuration: const Duration(
                                  milliseconds: 150,
                                ),
                                pageBuilder:
                                    (context, animation, secondaryAnimation) =>
                                        PhotoDetailScreen(
                                          photos: _photos,
                                          initialIndex: index,
                                        ),
                                transitionsBuilder:
                                    (
                                      context,
                                      animation,
                                      secondaryAnimation,
                                      child,
                                    ) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                              ),
                            );
                          }
                        },
                        onLongPress: () {
                          if (!_isSelectionMode) {
                            _enterSelectionMode(photo);
                          }
                        },
                        child: Hero(
                          tag: 'photo_${photo.id}',
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12.0),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.grey[200]!,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11.0),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(
                                    File(photo.filePath),
                                    fit: BoxFit.cover,
                                    cacheWidth:
                                        250, // Decodes image at thumbnail size in memory for zero lag scrolling
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: Colors.grey[100],
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),

                                  // Dark selection overlay
                                  if (isSelected)
                                    Container(
                                      color: AppColors.primary.withOpacity(
                                        0.25,
                                      ),
                                    ),

                                  // Category badge overlay — only in fleet mode
                                  if (!_isSelectionMode &&
                                      !_isSimpleMode &&
                                      photo.category.isNotEmpty)
                                    Positioned(
                                      bottom: 6,
                                      left: 6,
                                      right: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          photo.category,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),

                                  // Selection checkboxes overlay
                                  if (_isSelectionMode)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: isSelected
                                          ? Container(
                                              decoration: const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 18,
                                              ),
                                            )
                                          : Container(
                                              width: 18,
                                              height: 18,
                                              decoration: BoxDecoration(
                                                color: Colors.black26,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 1.5,
                                                ),
                                              ),
                                            ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Option 2 Ad (Above bottom navigation bar, below grid)
          /* if (!_isSelectionMode)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4.0),
              child: Center(child: AdBanner(size: AdSize.banner)),
            ), */
        ],
      ),
    );
  }

  PreferredSizeWidget _buildDefaultAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      title: Text(
        'My Gallery',
        style: GoogleFonts.outfit(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      actions: [
        if (_photos.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.checklist, color: AppColors.textPrimary),
            onPressed: () {
              setState(() {
                _isSelectionMode = true;
              });
            },
            tooltip: 'Select',
          ),
      ],
    );
  }

  PreferredSizeWidget _buildSelectionAppBar() {
    final bool allSelected =
        _selectedPhotos.length == _photos.length && _photos.isNotEmpty;

    return AppBar(
      backgroundColor: AppColors.primary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: _exitSelectionMode,
      ),
      title: Text(
        '${_selectedPhotos.length} selected',
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            allSelected ? Icons.deselect : Icons.select_all,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              if (allSelected) {
                _selectedPhotos.clear();
                _isSelectionMode = false;
              } else {
                _selectedPhotos.addAll(_photos);
              }
            });
          },
          tooltip: allSelected ? 'Deselect All' : 'Select All',
        ),
        IconButton(
          icon: const Icon(Icons.file_download_outlined, color: Colors.white),
          onPressed: _downloadSelectedPhotos,
          tooltip: 'Download Selected',
        ),
        IconButton(
          icon: const Icon(Icons.share_outlined, color: Colors.white),
          onPressed: _shareSelectedPhotos,
          tooltip: 'Share Selected',
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.white),
          onPressed: _confirmDeleteSelectedPhotos,
          tooltip: 'Delete Selected',
        ),
      ],
    );
  }
}
