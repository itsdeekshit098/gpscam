import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../widgets/brand_background.dart';
import '../widgets/brand_header.dart';

class ModeSelectionScreen extends StatefulWidget {
  const ModeSelectionScreen({Key? key}) : super(key: key);

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _selectMode(String mode) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsAppModeKey, mode);

    if (!mounted) return;

    if (mode == AppConstants.modeSimple) {
      Navigator.pushReplacementNamed(context, '/simple-setup');
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: BrandBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double screenHeight = constraints.maxHeight;
                final bool isSmall = screenHeight < 660;
                final bool isMedium = screenHeight >= 660 && screenHeight < 800;

                final double logoSize = isSmall
                    ? 72.0
                    : (isMedium ? 96.0 : 124.0);
                final double titleSize = isSmall
                    ? 24.0
                    : (isMedium ? 30.0 : 38.0);
                final double subtitleSize = isSmall
                    ? 15.0
                    : (isMedium ? 19.0 : 24.0);
                final double taglineSize = isSmall
                    ? 12.0
                    : (isMedium ? 15.0 : 18.0);
                final double spacingTop = isSmall
                    ? 14.0
                    : (isMedium ? 26.0 : 42.0);
                final double spacingLogoToText = isSmall
                    ? 18.0
                    : (isMedium ? 30.0 : 48.0);
                final double spacingBetweenCards = isSmall ? 10.0 : 16.0;

                return FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: Responsive.tabletBreakpoint + 200, // 800px max
                        ),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: screenHeight),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: spacingTop),

                          // Logo & Title using the uniform design
                          BrandHeader(
                            logoSize: logoSize,
                            titleSize: titleSize,
                            subtitleSize: subtitleSize,
                            taglineSize: taglineSize,
                          ),

                          SizedBox(height: spacingLogoToText),

                          Text(
                            'How would you like to use GPS Camera - GeoProof?',
                            style: GoogleFonts.inter(
                              fontSize: isSmall ? 15.0 : 17.0,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Simple GPS Card
                          _ModeCard(
                            id: 'simple_mode_card',
                            icon: Icons.camera_alt_rounded,
                            iconColor: AppColors.cleaningAccent,
                            iconBg: AppColors.cleaningBg,
                            title: 'Simple GPS Camera',
                            subtitle:
                                'Take GPS-stamped photos with your name & location. Opens camera instantly.',
                            onTap: _isLoading
                                ? null
                                : () => _selectMode(AppConstants.modeSimple),
                          ),

                          SizedBox(height: spacingBetweenCards),

                          // Business Card
                          _ModeCard(
                            id: 'fleet_mode_card',
                            icon: Icons.business_center_rounded,
                            iconColor: AppColors.dieselAccent,
                            iconBg: AppColors.dieselBg,
                            title: 'Business Mode',
                            subtitle:
                                'Organize proof photos by category for your business workflow.',
                            onTap: _isLoading
                                ? null
                                : () => _selectMode(AppConstants.modeFleet),
                          ),

                          SizedBox(height: isSmall ? 20.0 : 32.0),

                          Center(
                            child: Text(
                              'You can change this anytime from Settings.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                            ],
                          ),
                        ),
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
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String id;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ModeCard({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        key: Key(id),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: iconColor.withOpacity(0.2), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
