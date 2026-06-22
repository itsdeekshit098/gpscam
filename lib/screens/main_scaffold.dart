import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../services/database_service.dart';
import 'home_screen.dart';
import 'gallery_screen.dart';
import 'camera_screen.dart';
import 'settings_screen.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({Key? key}) : super(key: key);

  @override
  State<MainScaffold> createState() => MainScaffoldState();
}

class MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  String _fleetUserName = 'User';
  String _companyName = AppConstants.companyName;

  late final List<Widget> _screens;

  void setTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _screens = [const HomeScreen(), const GalleryScreen()];
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _fleetUserName =
          prefs.getString(AppConstants.prefsFleetUserNameKey) ?? 'User';
      _companyName =
          prefs.getString(AppConstants.prefsCompanyNameKey) ??
          AppConstants.companyName;
    });
  }

  void _openCamera(String category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(
          category: category,
          userName: _fleetUserName,
          companyName: _companyName,
        ),
      ),
    ).then((_) {
      // Refresh the home/gallery state if needed after returning
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _showCategorySelection() {
    final screenWidth = MediaQuery.of(context).size.width;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      constraints: screenWidth >= Responsive.tabletBreakpoint
          ? BoxConstraints(maxWidth: 560, minWidth: 0)
          : null,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select Category to Take Photo',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose the type of photo you want to capture',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // Category Options
              _buildCategoryOption(
                context,
                title: AppConstants.categoryCleaning,
                subtitle: 'Capture cleaning proof photos',
                icon: Icons.cleaning_services,
                bgColor: AppColors.cleaningBg,
                accentColor: AppColors.cleaningAccent,
              ),
              const SizedBox(height: 12),
              _buildCategoryOption(
                context,
                title: AppConstants.categoryDiesel,
                subtitle: 'Upload fuel bill photos',
                icon: Icons.local_gas_station,
                bgColor: AppColors.dieselBg,
                accentColor: AppColors.dieselAccent,
              ),
              const SizedBox(height: 12),
              _buildCategoryOption(
                context,
                title: AppConstants.categoryRepairs,
                subtitle: 'Capture repair photos',
                icon: Icons.build,
                bgColor: AppColors.repairsBg,
                accentColor: AppColors.repairsAccent,
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required Color accentColor,
  }) {
    return InkWell(
      onTap: () {
        Navigator.pop(context); // Close bottom sheet
        _openCamera(title);
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accentColor.withOpacity(0.2), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: accentColor.withOpacity(0.1), blurRadius: 4),
                ],
              ),
              child: Icon(icon, color: accentColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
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
            Icon(Icons.arrow_forward_ios, color: accentColor, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label, {
    bool isProcessing = false,
  }) {
    final bool isSelected = _currentIndex == index;
    final Color color = isSelected
        ? AppColors.primary
        : AppColors.textSecondary;
    final bool isDisabled = index == 1 && isProcessing;

    return Expanded(
      child: InkWell(
        onTap: isDisabled
            ? null
            : () {
                setState(() {
                  _currentIndex = index;
                });
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            isDisabled
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: Padding(
                      padding: const EdgeInsets.all(2.0),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isDisabled
                    ? AppColors.textSecondary.withOpacity(0.5)
                    : color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 3,
              width: 20,
              decoration: BoxDecoration(
                color: isSelected && !isDisabled
                    ? AppColors.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportsSheet() async {
    final photos = await DatabaseService().getAllPhotos();
    if (!mounted) return;

    // Count by category
    final Map<String, int> counts = {};
    for (final p in photos) {
      counts[p.category] = (counts[p.category] ?? 0) + 1;
    }

    final categories = [
      (
        AppConstants.categoryCleaning,
        Icons.cleaning_services,
        AppColors.cleaningAccent,
        AppColors.cleaningBg,
      ),
      (
        AppConstants.categoryDiesel,
        Icons.local_gas_station,
        AppColors.dieselAccent,
        AppColors.dieselBg,
      ),
      (
        AppConstants.categoryRepairs,
        Icons.build,
        AppColors.repairsAccent,
        AppColors.repairsBg,
      ),
    ];

    final screenWidth = MediaQuery.of(context).size.width;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: screenWidth >= Responsive.tabletBreakpoint
          ? BoxConstraints(maxWidth: 560, minWidth: 0)
          : null,
      builder: (_) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Photo Summary',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${photos.length} total photos captured',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              ...categories.map((c) {
                final catName = c.$1;
                final catIcon = c.$2;
                final accent = c.$3;
                final bg = c.$4;
                final count = counts[catName] ?? 0;
                final pct = photos.isEmpty ? 0.0 : count / photos.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accent.withOpacity(0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(catIcon, color: accent, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    catName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '$count photos',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  backgroundColor: accent.withOpacity(0.12),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accent,
                                  ),
                                  minHeight: 5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isTablet = Responsive.isTablet(context);
    return isTablet ? _buildTabletLayout() : _buildMobileLayout();
  }

  /// Tablet layout: centered floating dock on the bottom.
  Widget _buildTabletLayout() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 124),
            child: IndexedStack(index: _currentIndex, children: _screens),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: Center(child: _buildTabletDock()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletDock() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildTabletDockNavItem(
              0,
              Icons.home_rounded,
              Icons.home_outlined,
              'Home',
            ),
            ValueListenableBuilder<bool>(
              valueListenable: DatabaseService.isProcessingPhoto,
              builder: (context, isProcessing, _) {
                return _buildTabletDockNavItem(
                  1,
                  Icons.photo_library_rounded,
                  Icons.photo_library_outlined,
                  'Gallery',
                  isProcessing: isProcessing,
                );
              },
            ),
            Tooltip(
              message: 'Take Photo',
              child: GestureDetector(
                onTap: _showCategorySelection,
                child: Container(
                  width: 66,
                  height: 66,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.34),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
            _buildTabletDockAction(
              icon: Icons.bar_chart_rounded,
              label: 'Reports',
              onTap: _showReportsSheet,
            ),
            _buildTabletDockAction(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ).then((_) => _loadUserName()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabletDockNavItem(
    int index,
    IconData selectedIcon,
    IconData unselectedIcon,
    String label, {
    bool isProcessing = false,
  }) {
    final bool isSelected = _currentIndex == index;
    final Color color = isSelected
        ? AppColors.primary
        : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: isProcessing
            ? null
            : () => setState(() => _currentIndex = index),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isProcessing
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : Icon(
                      isSelected ? selectedIcon : unselectedIcon,
                      color: color,
                      size: 24,
                    ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabletDockAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.textSecondary, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ── Mobile layout: BottomAppBar + FAB ─────────────────────────────────
  Widget _buildMobileLayout() {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomAppBar(
        color: AppColors.surface,
        elevation: 16,
        notchMargin: 8,
        shape: const CircularNotchedRectangle(),
        height: 72,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            // LEFT SIDE: Home + Gallery
            _buildNavItem(0, Icons.home_outlined, 'Home'),
            ValueListenableBuilder<bool>(
              valueListenable: DatabaseService.isProcessingPhoto,
              builder: (context, isProcessing, child) {
                return _buildNavItem(
                  1,
                  Icons.photo_library_outlined,
                  'Gallery',
                  isProcessing: isProcessing,
                );
              },
            ),
            // Centre gap for FAB
            const SizedBox(width: 80),
            // RIGHT SIDE: Reports + Settings
            _buildReportsNavItem(),
            _buildSettingsNavItem(),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _showCategorySelection,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildReportsNavItem() {
    return Expanded(
      child: InkWell(
        onTap: _showReportsSheet,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            const Icon(
              Icons.bar_chart_rounded,
              color: AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(height: 4),
            const Text(
              'Reports',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.normal,
              ),
            ),
            const SizedBox(height: 4),
            Container(height: 3, width: 20, color: Colors.transparent),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsNavItem() {
    return Expanded(
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then(
            (_) => _loadUserName(),
          ); // Reload name in case edited in settings
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            const Icon(
              Icons.settings_outlined,
              color: AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(height: 4),
            const Text(
              'Settings',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.normal,
              ),
            ),
            const SizedBox(height: 4),
            Container(height: 3, width: 20, color: Colors.transparent),
          ],
        ),
      ),
    );
  }
}
