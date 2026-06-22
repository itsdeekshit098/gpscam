import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/photo_record.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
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
    final bool isTablet = Responsive.isTablet(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _isSelectionMode
          ? _buildSelectionAppBar()
          : isTablet
          ? null
          : _buildDefaultAppBar(),
      body: isTablet ? _buildTabletBody() : _buildMobileBody(),
    );
  }

  Widget _buildMobileBody() {
    return Column(
      children: [
        if (!_isSelectionMode && !_isSimpleMode) _buildFilterBar(false),
        Expanded(child: _buildPhotoContent(false)),
      ],
    );
  }

  Widget _buildTabletBody() {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildTabletHeader(),
          if (!_isSelectionMode && !_isSimpleMode) _buildFilterBar(true),
          Expanded(child: _buildPhotoContent(true)),
        ],
      ),
    );
  }

  Widget _buildTabletHeader() {
    final bool canNavigateBack = Navigator.canPop(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Row(
            children: [
              if (canNavigateBack)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Tooltip(
                    message: 'Back',
                    child: IconButton.filledTonal(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.textPrimary,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        fixedSize: const Size(48, 48),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Gallery',
                      style: GoogleFonts.outfit(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 30,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _photos.length == 1
                          ? '1 photo saved'
                          : '${_photos.length} photos saved',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (_photos.isNotEmpty)
                Tooltip(
                  message: 'Select photos',
                  child: IconButton.filledTonal(
                    onPressed: () {
                      setState(() {
                        _isSelectionMode = true;
                      });
                    },
                    icon: const Icon(Icons.checklist_rounded),
                    color: AppColors.primary,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      fixedSize: const Size(48, 48),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(bool isTablet) {
    final Widget filterRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: isTablet ? 0 : 16.0),
      child: Row(
        children: _filterCategories.map((category) {
          final isSelected = category == _selectedCategory;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(
                category,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: isTablet ? 14 : 13,
                ),
              ),
              selected: isSelected,
              showCheckmark: true,
              checkmarkColor: isSelected ? Colors.white : AppColors.primary,
              onSelected: (bool selected) {
                if (selected) _onCategorySelected(category);
              },
              selectedColor: AppColors.primary,
              backgroundColor: isTablet ? Colors.white : Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: isSelected ? Colors.transparent : Colors.grey[200]!,
                  width: 1,
                ),
              ),
              elevation: isSelected ? 2 : 0,
              pressElevation: 1,
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 12 : 8,
                vertical: isTablet ? 9 : 6,
              ),
            ),
          );
        }).toList(),
      ),
    );

    if (!isTablet) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: filterRow,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 4, 28, 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: filterRow,
        ),
      ),
    );
  }

  Widget _buildPhotoContent(bool isTablet) {
    final Widget content = _isLoading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          )
        : _photos.isEmpty
        ? _buildEmptyState()
        : _buildPhotoGrid(isTablet);

    if (!isTablet) return content;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: content,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No photos found for this category.',
            style: TextStyle(color: Colors.grey[500], fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid(bool isTablet) {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
        isTablet ? 28 : 16,
        isTablet ? 8 : 16,
        isTablet ? 28 : 16,
        isTablet ? 32 : 16,
      ),
      gridDelegate: isTablet
          ? const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.0,
            )
          : SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: Responsive.photoGridColumns(context),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.0,
            ),
      itemCount: _photos.length,
      itemBuilder: (context, index) {
        final photo = _photos[index];
        final isSelected = _selectedPhotos.contains(photo);

        return _buildPhotoTile(photo, isSelected, index);
      },
    );
  }

  Widget _buildPhotoTile(PhotoRecord photo, bool isSelected, int index) {
    return GestureDetector(
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(photo);
        } else {
          Navigator.push(
            context,
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 200),
              reverseTransitionDuration: const Duration(milliseconds: 150),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  PhotoDetailScreen(photos: _photos, initialIndex: index),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    return FadeTransition(opacity: animation, child: child);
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
            borderRadius: BorderRadius.circular(14.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.white,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(
                  File(photo.filePath),
                  fit: BoxFit.cover,
                  cacheWidth: 320,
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

                if (isSelected)
                  Container(color: AppColors.primary.withValues(alpha: 0.25)),

                if (!_isSelectionMode &&
                    !_isSimpleMode &&
                    photo.category.isNotEmpty)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        photo.category,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                if (_isSelectionMode)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: isSelected
                        ? Container(
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 20,
                            ),
                          )
                        : Container(
                            width: 20,
                            height: 20,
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
