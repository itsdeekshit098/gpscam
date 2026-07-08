import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../widgets/custom_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _appMode = '';
  String _userName = '';
  String _userCompany = '';
  String _fleetUserName = '';
  String _fleetCompany = '';
  bool _isLoading = true;
  bool _showAuthenticitySeal = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final mode =
        prefs.getString(AppConstants.prefsAppModeKey) ?? AppConstants.modeFleet;
    final rawUserName = prefs.getString(AppConstants.prefsUserNameKey) ?? '';

    if (!mounted) return;
    setState(() {
      _appMode = mode;
      _userName = rawUserName == '__skipped__' ? '' : rawUserName;
      _userCompany = prefs.getString(AppConstants.prefsUserCompanyKey) ?? '';
      _fleetUserName =
          prefs.getString(AppConstants.prefsFleetUserNameKey) ?? '';
      _fleetCompany = prefs.getString(AppConstants.prefsCompanyNameKey) ?? '';
      _showAuthenticitySeal =
          prefs.getBool(AppConstants.prefsShowAuthenticitySealKey) ?? true;
      _isLoading = false;
    });
  }

  Future<void> _setShowAuthenticitySeal(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefsShowAuthenticitySealKey, value);
    if (!mounted) return;
    setState(() => _showAuthenticitySeal = value);
  }

  void _showEditDialog({
    required String title,
    required String currentValue,
    required String hint,
    required Future<void> Function(String) onSave,
    bool isCompany = false,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => isCompany
          ? CustomAutocompleteDialog(
              title: title,
              currentValue: currentValue,
              hintText: hint,
              onSave: (val) async {
                await onSave(val);
                await _loadSettings();
              },
            )
          : CustomInputDialog(
              title: title,
              currentValue: currentValue,
              hintText: hint,
              onSave: (val) async {
                await onSave(val);
                await _loadSettings();
              },
            ),
    );
  }

  void _showModeSwitchDialog(String targetMode) {
    final isGoingSimple = targetMode == AppConstants.modeSimple;

    showDialog<void>(
      context: context,
      builder: (ctx) => CustomConfirmDialog(
        title: isGoingSimple
            ? 'Switch to Simple Mode?'
            : 'Switch to Business Mode?',
        message: isGoingSimple
            ? 'This will change your home screen to camera-only mode. Your photos and data are safe.'
            : 'This will switch to the business workflow with categories and company branding. Your photos are safe.',
        confirmText: 'Switch',
        onConfirm: () async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.prefsAppModeKey, targetMode);

          if (!mounted) return;
          if (isGoingSimple) {
            final userName = prefs.getString(AppConstants.prefsUserNameKey);
            Navigator.pushNamedAndRemoveUntil(
              context,
              userName == null ? '/simple-setup' : '/simple-camera',
              (route) => false,
            );
          } else {
            final fleetUserName = prefs.getString(
              AppConstants.prefsFleetUserNameKey,
            );
            Navigator.pushNamedAndRemoveUntil(
              context,
              fleetUserName == null ? '/login' : '/home',
              (route) => false,
            );
          }
        },
      ),
    );
  }

  Future<void> _logoutFleetUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefsFleetUserNameKey);
    await prefs.remove(AppConstants.prefsCompanyNameKey);

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final bool isSimple = _appMode == AppConstants.modeSimple;
    final bool isFleet = _appMode == AppConstants.modeFleet;
    final bool isTablet = Responsive.isTablet(context);

    return Scaffold(
      body: Container(
        color: isTablet ? AppColors.background : null,
        decoration: isTablet
            ? null
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF004BD6), Color(0xFF006BFF)],
                ),
              ),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : Column(
                children: [
                  // ── Header ── grows naturally to fit content, no fixed height
                  SafeArea(
                    bottom: false,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isTablet ? AppColors.primary : null,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(isTablet ? 32 : 0),
                          bottomRight: Radius.circular(isTablet ? 32 : 0),
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Decorative dots + waves behind header text
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _HeaderDecorationPainter(),
                            ),
                          ),
                          Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isTablet ? 980.0 : double.infinity,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  isTablet ? 28 : 24,
                                  isTablet ? 20 : 16,
                                  isTablet ? 28 : 24,
                                  isTablet ? 24 : 20,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () =>
                                              Navigator.maybePop(context),
                                          child: Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withAlpha(20),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white.withAlpha(
                                                  60,
                                                ),
                                                width: 1.0,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.arrow_back_rounded,
                                              color: Colors.white,
                                              size: 24,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Text(
                                          'Settings',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: isTablet ? 30 : 26,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEBF3FC),
                                        borderRadius: BorderRadius.circular(
                                          8.0,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isFleet
                                                ? Icons.business_center_rounded
                                                : Icons.camera_alt_rounded,
                                            color: const Color(0xFF006BFF),
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            isFleet
                                                ? 'Business Mode'
                                                : 'Simple GPS Mode',
                                            style: const TextStyle(
                                              color: Color(0xFF006BFF),
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── White content card ── fills all remaining space
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 480;
                        final double contentWidth = isTablet
                            ? 760.0
                            : isWide
                            ? 440.0
                            : constraints.maxWidth;

                        return Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: contentWidth,
                            margin: EdgeInsets.only(
                              top: isTablet ? 28 : 0,
                              bottom: isTablet ? 24 : 0,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(36.0),
                                  topRight: const Radius.circular(36.0),
                                  bottomLeft: Radius.circular(
                                    isTablet ? 36.0 : 0,
                                  ),
                                  bottomRight: Radius.circular(
                                    isTablet ? 36.0 : 0,
                                  ),
                                ),
                                boxShadow: isTablet
                                    ? [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF143767,
                                          ).withAlpha(18),
                                          blurRadius: 28,
                                          offset: const Offset(0, 14),
                                        ),
                                      ]
                                    : null,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: SafeArea(
                                top: false,
                                child: CustomScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  slivers: [
                                    SliverPadding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 24.0,
                                      ),
                                      sliver: SliverList(
                                        delegate: SliverChildListDelegate([
                                          _SectionHeader(
                                            title: isSimple
                                                ? 'Watermark Details'
                                                : 'Business Details',
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFF143767,
                                                  ).withAlpha(12),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: Column(
                                                children: isSimple
                                                    ? [
                                                        _SettingsGroupTile(
                                                          icon: Icons
                                                              .person_outline_rounded,
                                                          iconColor:
                                                              const Color(
                                                                0xFF0876F7,
                                                              ),
                                                          iconBgColor:
                                                              const Color(
                                                                0xFFE8F2FF,
                                                              ),
                                                          title: 'Your Name',
                                                          value:
                                                              _userName.isEmpty
                                                              ? 'Not set'
                                                              : _userName,
                                                          onTap: () => _showEditDialog(
                                                            title:
                                                                'Edit Your Name',
                                                            currentValue:
                                                                _userName,
                                                            hint:
                                                                'e.g. Ravi Kumar',
                                                            onSave: (val) async {
                                                              final prefs =
                                                                  await SharedPreferences.getInstance();
                                                              await prefs.setString(
                                                                AppConstants
                                                                    .prefsUserNameKey,
                                                                val.isNotEmpty
                                                                    ? val
                                                                    : '__skipped__',
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                        const Divider(
                                                          height: 1,
                                                          thickness: 1,
                                                          color: Color(
                                                            0xFFF0F4FA,
                                                          ),
                                                        ),
                                                        _SettingsGroupTile(
                                                          icon: Icons
                                                              .business_outlined,
                                                          iconColor:
                                                              const Color(
                                                                0xFF0876F7,
                                                              ),
                                                          iconBgColor:
                                                              const Color(
                                                                0xFFE8F2FF,
                                                              ),
                                                          title:
                                                              'Company / Business Name',
                                                          value:
                                                              _userCompany
                                                                  .isEmpty
                                                              ? 'Not set (optional)'
                                                              : _userCompany,
                                                          onTap: () => _showEditDialog(
                                                            title:
                                                                'Edit Company Name',
                                                            currentValue:
                                                                _userCompany,
                                                            hint:
                                                                'e.g. Acme Logistics',
                                                            onSave: (val) async {
                                                              final prefs =
                                                                  await SharedPreferences.getInstance();
                                                              if (val
                                                                  .isNotEmpty) {
                                                                await prefs.setString(
                                                                  AppConstants
                                                                      .prefsUserCompanyKey,
                                                                  val,
                                                                );
                                                              } else {
                                                                await prefs.remove(
                                                                  AppConstants
                                                                      .prefsUserCompanyKey,
                                                                );
                                                              }
                                                            },
                                                            isCompany: true,
                                                          ),
                                                        ),
                                                      ]
                                                    : [
                                                        _SettingsGroupTile(
                                                          icon: Icons
                                                              .person_outline_rounded,
                                                          iconColor:
                                                              const Color(
                                                                0xFF0876F7,
                                                              ),
                                                          iconBgColor:
                                                              const Color(
                                                                0xFFE8F2FF,
                                                              ),
                                                          title: 'Name',
                                                          value:
                                                              _fleetUserName
                                                                  .isEmpty
                                                              ? 'Not set'
                                                              : _fleetUserName,
                                                          onTap: () => _showEditDialog(
                                                            title: 'Edit Name',
                                                            currentValue:
                                                                _fleetUserName,
                                                            hint:
                                                                'e.g. Ravi Kumar',
                                                            onSave: (val) async {
                                                              final prefs =
                                                                  await SharedPreferences.getInstance();
                                                              await prefs.setString(
                                                                AppConstants
                                                                    .prefsFleetUserNameKey,
                                                                val,
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                        const Divider(
                                                          height: 1,
                                                          thickness: 1,
                                                          color: Color(
                                                            0xFFF0F4FA,
                                                          ),
                                                        ),
                                                        _SettingsGroupTile(
                                                          icon: Icons
                                                              .business_outlined,
                                                          iconColor:
                                                              const Color(
                                                                0xFF0876F7,
                                                              ),
                                                          iconBgColor:
                                                              const Color(
                                                                0xFFE8F2FF,
                                                              ),
                                                          title: 'Company Name',
                                                          value:
                                                              _fleetCompany
                                                                  .isEmpty
                                                              ? 'Not set'
                                                              : _fleetCompany,
                                                          onTap: () => _showEditDialog(
                                                            title:
                                                                'Edit Company Name',
                                                            currentValue:
                                                                _fleetCompany,
                                                            hint:
                                                                'e.g. Sri Srinivasa Logistics',
                                                            onSave: (val) async {
                                                              final prefs =
                                                                  await SharedPreferences.getInstance();
                                                              await prefs.setString(
                                                                AppConstants
                                                                    .prefsCompanyNameKey,
                                                                val,
                                                              );
                                                            },
                                                            isCompany: true,
                                                          ),
                                                        ),
                                                        const Divider(
                                                          height: 1,
                                                          thickness: 1,
                                                          color: Color(
                                                            0xFFF0F4FA,
                                                          ),
                                                        ),
                                                        _SettingsGroupTile(
                                                          icon: Icons
                                                              .logout_rounded,
                                                          iconColor:
                                                              const Color(
                                                                0xFFF54E4E,
                                                              ),
                                                          iconBgColor:
                                                              const Color(
                                                                0xFFFFEAEA,
                                                              ),
                                                          title:
                                                              'Change User (Logout)',
                                                          value:
                                                              'Clears current login',
                                                          onTap:
                                                              _logoutFleetUser,
                                                        ),
                                                      ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          const _SectionHeader(
                                            title: 'App Mode',
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFF143767,
                                                  ).withAlpha(12),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: Column(
                                                children: [
                                                  _SettingsGroupTile(
                                                    icon: isSimple
                                                        ? Icons
                                                              .business_center_outlined
                                                        : Icons
                                                              .camera_alt_outlined,
                                                    iconColor: const Color(
                                                      0xFF0876F7,
                                                    ),
                                                    iconBgColor: const Color(
                                                      0xFFE8F2FF,
                                                    ),
                                                    title: isSimple
                                                        ? 'Switch to Business Mode'
                                                        : 'Switch to Simple GPS Camera',
                                                    value:
                                                        'All your photos will be kept',
                                                    onTap: () =>
                                                        _showModeSwitchDialog(
                                                          isSimple
                                                              ? AppConstants
                                                                    .modeFleet
                                                              : AppConstants
                                                                    .modeSimple,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          const _SectionHeader(
                                            title: 'Photo Authenticity',
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFF143767,
                                                  ).withAlpha(12),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: Column(
                                                children: [
                                                  _SettingsGroupTile(
                                                    icon: Icons
                                                        .verified_outlined,
                                                    iconColor: const Color(
                                                      0xFF0876F7,
                                                    ),
                                                    iconBgColor: const Color(
                                                      0xFFE8F2FF,
                                                    ),
                                                    title:
                                                        'Authenticity Seal',
                                                    value:
                                                        'Bakes a subtle verified mark into every photo',
                                                    onTap: () =>
                                                        _setShowAuthenticitySeal(
                                                          !_showAuthenticitySeal,
                                                        ),
                                                    trailing: Switch(
                                                      value:
                                                          _showAuthenticitySeal,
                                                      onChanged:
                                                          _setShowAuthenticitySeal,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ]),
                                      ),
                                    ),
                                    SliverFillRemaining(
                                      hasScrollBody: false,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: const [
                                            SizedBox(height: 36),
                                            _SettingsFooter(),
                                            SizedBox(height: 24),
                                          ],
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
                ],
              ),
      ),
    );
  }
}

class _HeaderDecorationPainter extends CustomPainter {
  const _HeaderDecorationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..color = Colors.white.withAlpha(12)
      ..style = PaintingStyle.fill;

    final double w = size.width;
    final double h = size.height;

    final path1 = Path()
      ..moveTo(0, h * 0.4)
      ..quadraticBezierTo(w * 0.35, h * 0.25, w * 0.65, h * 0.5)
      ..quadraticBezierTo(w * 0.85, h * 0.7, w, h * 0.55)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final path2 = Path()
      ..moveTo(0, h * 0.6)
      ..quadraticBezierTo(w * 0.25, h * 0.75, w * 0.55, h * 0.5)
      ..quadraticBezierTo(w * 0.8, h * 0.3, w, h * 0.65)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(path1, wavePaint);
    canvas.drawPath(path2, wavePaint);

    final dotPaint = Paint()
      ..color = Colors.white.withAlpha(20)
      ..style = PaintingStyle.fill;

    const double dotRadius = 2.5;
    const double spacing = 12.0;
    const int cols = 4;
    const int rows = 5;
    final double startX = w - 60;
    const double startY = 16.0;

    for (int col = 0; col < cols; col++) {
      for (int row = 0; row < rows; row++) {
        canvas.drawCircle(
          Offset(startX + col * spacing, startY + row * spacing),
          dotRadius,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderDecorationPainter oldDelegate) => false;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFF0C49F5),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E3A6C),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _SettingsGroupTile extends StatelessWidget {
  const _SettingsGroupTile({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: iconBgColor,
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF0A1931),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: const TextStyle(
                        color: Color(0xFF5C6B73),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              trailing ??
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF8A96A7),
                    size: 24,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsFooter extends StatelessWidget {
  const _SettingsFooter();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F2FF),
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(6),
          child: ClipOval(
            child: Image.asset(
              'assets/images/logo_android_foreground.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'GPS Camera - GeoProof',
              style: GoogleFonts.outfit(
                color: const Color(0xFF0BA7FF),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snapshot) {
                final version = snapshot.hasData ? snapshot.data!.version : '';
                return Text(
                  'Version $version',
                  style: const TextStyle(
                    color: Color(0xFF8A96A7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
