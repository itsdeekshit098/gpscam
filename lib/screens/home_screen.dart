import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../services/database_service.dart';
import '../services/connectivity_service.dart';
import '../models/photo_record.dart';
import '../widgets/no_internet_overlay.dart';
import '../widgets/custom_dialog.dart';
import 'camera_screen.dart';
import 'photo_detail_screen.dart';
import 'main_scaffold.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = '';
  String _companyName = '';

  // Recent photos
  List<PhotoRecord> _recentPhotos = [];
  bool _isLoadingRecent = true;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _refreshData();
    DatabaseService.dbUpdateNotifier.addListener(_refreshData);
  }

  @override
  void dispose() {
    DatabaseService.dbUpdateNotifier.removeListener(_refreshData);
    super.dispose();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString(AppConstants.prefsFleetUserNameKey) ?? 'User';
      _companyName =
          prefs.getString(AppConstants.prefsCompanyNameKey) ??
          AppConstants.companyName;
    });
  }

  Future<void> _refreshData() async {
    await _loadRecentPhotos();
  }

  Future<void> _loadRecentPhotos() async {
    if (mounted) {
      setState(() {
        _isLoadingRecent = true;
      });
    }
    final photos = await DatabaseService().getAllPhotos();
    if (mounted) {
      setState(() {
        _recentPhotos = photos.take(5).toList();
        _isLoadingRecent = false;
      });
    }
  }

  void _openCamera(String category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(
          category: category,
          userName: _userName,
          companyName: _companyName,
        ),
      ),
    ).then((_) => _refreshData());
  }

  void _showChangeUserDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return CustomConfirmDialog(
          title: 'Change User',
          message:
              'Do you want to log out and change the current user name? (Currently logged in as "$_userName")',
          confirmText: 'Logout',
          confirmColor: Colors.red,
          onConfirm: () async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(AppConstants.prefsFleetUserNameKey);
            await prefs.remove(AppConstants.prefsCompanyNameKey);

            if (!mounted) return;
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
              (route) => false,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService().isConnected,
      builder: (context, isConnected, child) {
        return Stack(
          children: [
            Scaffold(
              backgroundColor: AppColors.background,
              body: Column(
                children: [
                  // Blue Header
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bool isTablet =
                          constraints.maxWidth >= Responsive.tabletBreakpoint;
                      return Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(32),
                            bottomRight: Radius.circular(32),
                          ),
                        ),
                        padding: EdgeInsets.only(
                          top:
                              MediaQuery.of(context).padding.top +
                              (isTablet ? 14 : 12),
                          bottom: isTablet ? 20 : 16,
                          left: isTablet ? 28 : 0,
                          right: isTablet ? 28 : 0,
                        ),
                        child: Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isTablet ? 980.0 : double.infinity,
                            ),
                            child: isTablet
                                ? Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 560,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _companyName.isNotEmpty
                                                    ? _companyName
                                                    : 'GPS Camera',
                                                style: GoogleFonts.outfit(
                                                  color: Colors.white,
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                              ),
                                              Text(
                                                'GeoProof',
                                                style: GoogleFonts.outfit(
                                                  color: Colors.white70,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              22,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.person_outline,
                                                color: Colors.white70,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _userName.isNotEmpty
                                                    ? _userName
                                                    : 'User',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Center(
                                    child: Text(
                                      'GPS Camera - GeoProof',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: Responsive.isTablet(context) ? 22 : 16),

                  // Category Selector List
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refreshData,
                      color: AppColors.primary,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final bool isTablet =
                              constraints.maxWidth >=
                              Responsive.tabletBreakpoint;
                          return Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isTablet ? 980.0 : double.infinity,
                              ),
                              child: ListView(
                                padding: EdgeInsets.only(
                                  left: isTablet ? 28 : 0,
                                  right: isTablet ? 28 : 0,
                                  bottom: isTablet ? 140 : 30,
                                ),
                                children: [
                                  // Category Header Title
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: 24.0,
                                      bottom: 8.0,
                                      left: isTablet ? 0.0 : 20.0,
                                      right: isTablet ? 0.0 : 20.0,
                                    ),
                                    child: Text(
                                      'Select a category to take a photo',
                                      style: GoogleFonts.inter(
                                        textStyle: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: isTablet ? 22 : 16,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Tablet: vertical card style in a 3-column grid
                                  if (isTablet)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: _buildCategoryCardTablet(
                                              title:
                                                  AppConstants.categoryCleaning,
                                              subtitle:
                                                  'Capture cleaning proof photos',
                                              icon: Icons.cleaning_services,
                                              cardBgColor: AppColors.cleaningBg,
                                              circleColor: const Color(
                                                0xFFD1E4FF,
                                              ),
                                              accentColor:
                                                  AppColors.cleaningAccent,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildCategoryCardTablet(
                                              title:
                                                  AppConstants.categoryDiesel,
                                              subtitle:
                                                  'Upload fuel bill photos',
                                              icon: Icons.local_gas_station,
                                              cardBgColor: AppColors.dieselBg,
                                              circleColor: const Color(
                                                0xFFCFF2DC,
                                              ),
                                              accentColor:
                                                  AppColors.dieselAccent,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildCategoryCardTablet(
                                              title:
                                                  AppConstants.categoryRepairs,
                                              subtitle: 'Capture repair photos',
                                              icon: Icons.build,
                                              cardBgColor: AppColors.repairsBg,
                                              circleColor: const Color(
                                                0xFFFFE8C5,
                                              ),
                                              accentColor:
                                                  AppColors.repairsAccent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...[
                                    _buildCategoryCard(
                                      title: AppConstants.categoryCleaning,
                                      subtitle: 'Capture cleaning proof photos',
                                      icon: Icons.cleaning_services,
                                      cardBgColor: AppColors.cleaningBg,
                                      circleColor: const Color(0xFFD1E4FF),
                                      accentColor: AppColors.cleaningAccent,
                                    ),
                                    _buildCategoryCard(
                                      title: AppConstants.categoryDiesel,
                                      subtitle: 'Upload fuel bill photos',
                                      icon: Icons.local_gas_station,
                                      cardBgColor: AppColors.dieselBg,
                                      circleColor: const Color(0xFFCFF2DC),
                                      accentColor: AppColors.dieselAccent,
                                    ),
                                    _buildCategoryCard(
                                      title: AppConstants.categoryRepairs,
                                      subtitle: 'Capture repair photos',
                                      icon: Icons.build,
                                      cardBgColor: AppColors.repairsBg,
                                      circleColor: const Color(0xFFFFE8C5),
                                      accentColor: AppColors.repairsAccent,
                                    ),
                                  ],

                                  const SizedBox(height: 16),

                                  // Recent Photos Section
                                  _buildRecentPhotosSection(isTablet),

                                  const SizedBox(height: 28),

                                  // Logout / Change User Button
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: _showChangeUserDialog,
                                      icon: const Icon(
                                        Icons.logout,
                                        size: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                      label: const Text(
                                        'Change Name',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isConnected)
              NoInternetOverlay(
                onRetry: () => ConnectivityService().checkInitialConnection(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color cardBgColor,
    required Color circleColor,
    required Color accentColor,
    bool noOuterMargin = false,
  }) {
    return Container(
      margin: noOuterMargin
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.1), width: 1),
      ),
      child: InkWell(
        onTap: () => _openCamera(title),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              // Left Icon Container
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: circleColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 16),
              // Middle Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Right camera icon (suitable size)
              Icon(Icons.camera_alt, color: accentColor, size: 26),
            ],
          ),
        ),
      ),
    );
  }

  /// Vertical card design for the tablet 3-column grid.
  /// Icon + camera button on top row, title + subtitle below.
  Widget _buildCategoryCardTablet({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color cardBgColor,
    required Color circleColor,
    required Color accentColor,
  }) {
    return Material(
      color: cardBgColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _openCamera(title),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: circleColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 26),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.3,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentPhotosSection(bool isTablet) {
    final double thumbSize = isTablet ? 118.0 : 75.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 0.0 : 20.0,
            vertical: 8.0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Photos',
                style: GoogleFonts.inter(
                  textStyle: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: isTablet ? 22 : 16,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  final scaffoldState = context
                      .findAncestorStateOfType<MainScaffoldState>();
                  if (scaffoldState != null) {
                    scaffoldState.setTab(1); // switch to gallery screen tab
                  }
                },
                child: const Text(
                  'View All >',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _isLoadingRecent
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            : _recentPhotos.isEmpty
            ? Container(
                margin: EdgeInsets.symmetric(
                  horizontal: isTablet ? 0 : 20,
                  vertical: 10,
                ),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                alignment: Alignment.center,
                child: Text(
                  'No photos taken yet.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 13),
                ),
              )
            : Container(
                height: thumbSize + 10,
                padding: EdgeInsets.only(left: isTablet ? 0 : 20),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _recentPhotos.length,
                  itemBuilder: (context, index) {
                    return _buildRecentPhotoItem(
                      _recentPhotos[index],
                      size: thumbSize,
                    );
                  },
                ),
              ),
      ],
    );
  }

  Widget _buildRecentPhotoItem(PhotoRecord photo, {double size = 75}) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PhotoDetailScreen(
              photos: _recentPhotos,
              initialIndex: _recentPhotos.indexOf(photo),
            ),
          ),
        ).then((_) => _refreshData());
      },
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        width: size,
        height: size,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(photo.filePath),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[200],
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  );
                },
              ),
            ),
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 2)],
                ),
                child: const Icon(
                  Icons.location_on,
                  color: Colors.redAccent,
                  size: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
