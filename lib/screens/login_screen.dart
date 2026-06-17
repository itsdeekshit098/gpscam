import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../services/connectivity_service.dart';
import '../widgets/no_internet_overlay.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    final name = _nameController.text.trim();
    final company = _companyController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter your name')));
      return;
    }
    if (company.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your company name')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsDriverNameKey, name);
    await prefs.setString(AppConstants.prefsCompanyNameKey, company);

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService().isConnected,
      builder: (context, isConnected, child) {
        return Stack(
          children: [
            Scaffold(
              body: Stack(
                children: [
                  const Positioned.fill(child: _LoginBackground()),
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final screenHeight = constraints.maxHeight;
                        final screenWidth = constraints.maxWidth;

                        // Identify size category based on height constraints
                        final bool isSmallHeight = screenHeight < 720;
                        final bool isMediumHeight = screenHeight >= 720 && screenHeight < 860;

                        // Logo and brand sizes
                        final double logoSize = isSmallHeight ? 88.0 : (isMediumHeight ? 124.0 : 154.0);
                        final double titleSize = isSmallHeight ? 28.0 : (isMediumHeight ? 38.0 : 45.0);
                        final double subtitleSize = isSmallHeight ? 18.0 : (isMediumHeight ? 24.0 : 28.0);
                        final double taglineSize = isSmallHeight ? 14.0 : (isMediumHeight ? 18.0 : 21.0);

                        // Spacings
                        final double spacingTop = isSmallHeight ? 10.0 : (isMediumHeight ? 18.0 : 42.0);
                        final double spacingLogoToFields = isSmallHeight ? 16.0 : (isMediumHeight ? 24.0 : 38.0);
                        final double spacingFieldToField = isSmallHeight ? 10.0 : 16.0;
                        final double spacingFieldsToButton = isSmallHeight ? 12.0 : (isMediumHeight ? 16.0 : 22.0);
                        final double spacingButtonToFeatures = isSmallHeight ? 12.0 : (isMediumHeight ? 18.0 : 28.0);
                        final double spacingFeaturesToBottom = isSmallHeight ? 10.0 : (isMediumHeight ? 20.0 : 48.0);

                        // Component heights
                        final double textFieldHeight = isSmallHeight ? 50.0 : (isMediumHeight ? 58.0 : 72.0);
                        final double buttonHeight = isSmallHeight ? 52.0 : (isMediumHeight ? 62.0 : 74.0);

                        // Feature panel category
                        final String sizeCategory = isSmallHeight ? 'small' : (isMediumHeight ? 'medium' : 'large');

                        final double formMaxWidth = 440.0;
                        final bool isWideScreen = screenWidth > 480;

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: isWideScreen ? formMaxWidth : screenWidth,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: screenHeight,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    26,
                                    isSmallHeight ? 12 : 16,
                                    26,
                                    isSmallHeight ? 16 : 26,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(height: spacingTop),
                                      _BrandHeader(
                                        logoSize: logoSize,
                                        titleSize: titleSize,
                                        subtitleSize: subtitleSize,
                                        taglineSize: taglineSize,
                                      ),
                                      SizedBox(height: spacingLogoToFields),
                                      _LoginTextField(
                                        controller: _companyController,
                                        hintText: 'Company Name',
                                        icon: Icons.business_rounded,
                                        textInputAction: TextInputAction.next,
                                        height: textFieldHeight,
                                      ),
                                      SizedBox(height: spacingFieldToField),
                                      _LoginTextField(
                                        controller: _nameController,
                                        hintText: 'Driver Name',
                                        icon: Icons.person_rounded,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) => _login(),
                                        height: textFieldHeight,
                                      ),
                                      SizedBox(height: spacingFieldsToButton),
                                      _ContinueButton(
                                        isLoading: _isLoading,
                                        onPressed: _isLoading ? null : _login,
                                        height: buttonHeight,
                                      ),
                                      SizedBox(height: spacingButtonToFeatures),
                                      _FeaturePanel(sizeCategory: sizeCategory),
                                      SizedBox(height: spacingFeaturesToBottom),
                                    ],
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
}


class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.logoSize,
    required this.titleSize,
    required this.subtitleSize,
    required this.taglineSize,
  });

  final double logoSize;
  final double titleSize;
  final double subtitleSize;
  final double taglineSize;

  @override
  Widget build(BuildContext context) {
    final bool isSmall = logoSize < 100.0;

    return Column(
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isSmall ? 22 : 34),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF126BDF).withValues(alpha: 0.15),
                blurRadius: isSmall ? 24 : 36,
                spreadRadius: isSmall ? 10 : 16,
                offset: Offset(0, isSmall ? 8 : 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(isSmall ? 22 : 34),
            child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
          ),
        ),
        SizedBox(height: isSmall ? 10 : 18),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(
              fontSize: titleSize,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
            children: const [
              TextSpan(
                text: 'Geo',
                style: TextStyle(color: Color(0xFF0B2352)),
              ),
              TextSpan(
                text: 'Proof',
                style: TextStyle(color: Color(0xFF1975F7)),
              ),
            ],
          ),
        ),
        SizedBox(height: isSmall ? 4 : 6),
        Text(
          'GPS Camera',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF536379),
            fontSize: subtitleSize,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        SizedBox(height: isSmall ? 6 : 9),
        Text(
          'Capture. Verify. Trust.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF6C9DF3),
            fontSize: taglineSize,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class _LoginTextField extends StatelessWidget {
  const _LoginTextField({
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.textInputAction,
    required this.height,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputAction textInputAction;
  final double height;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final bool isSmall = height < 54.0;
    final double iconSize = isSmall ? 22.0 : (height < 64.0 ? 25.0 : 29.0);
    final double fontSize = isSmall ? 16.0 : (height < 64.0 ? 18.0 : 20.0);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isSmall ? 12 : 18),
        border: Border.all(color: const Color(0xFFE3ECF8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF113B78).withValues(alpha: 0.08),
            blurRadius: isSmall ? 16 : 24,
            offset: Offset(0, isSmall ? 8 : 12),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: const Color(0xFF8A96A7),
            fontSize: fontSize,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Padding(
            padding: EdgeInsets.only(
              left: isSmall ? 14 : 20,
              right: isSmall ? 10 : 14,
            ),
            child: Icon(icon, color: const Color(0xFF0876F7), size: iconSize),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: isSmall ? 50 : 70),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            vertical: (height - fontSize - 4) / 2,
          ),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.isLoading,
    required this.onPressed,
    required this.height,
  });

  final bool isLoading;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bool isSmall = height < 55.0;
    final double fontSize = isSmall ? 17.0 : (height < 66.0 ? 19.0 : 22.0);
    final double avatarRadius = isSmall ? 16.0 : (height < 66.0 ? 20.0 : 24.0);
    final double iconSize = isSmall ? 20.0 : (height < 66.0 ? 26.0 : 32.0);

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 19),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF0BA7FF), Color(0xFF0C49F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF075BE8).withValues(alpha: 0.28),
            blurRadius: isSmall ? 14 : 20,
            offset: Offset(0, isSmall ? 6 : 10),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isSmall ? 12 : 19),
          ),
          textStyle: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: isSmall ? 20 : 26,
                width: isSmall ? 20 : 26,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Stack(
                alignment: Alignment.center,
                children: [
                  const Center(child: Text('Continue')),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: isSmall ? 4 : 12),
                      child: CircleAvatar(
                        radius: avatarRadius,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: const Color(0xFF0D55E9),
                          size: iconSize,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FeaturePanel extends StatelessWidget {
  const _FeaturePanel({required this.sizeCategory});

  final String sizeCategory;

  @override
  Widget build(BuildContext context) {
    final double paddingHorizontal = sizeCategory == 'large' ? 14.0 : (sizeCategory == 'medium' ? 10.0 : 6.0);
    final double paddingVertical = sizeCategory == 'large' ? 20.0 : (sizeCategory == 'medium' ? 14.0 : 8.0);
    final double dividerHeight = sizeCategory == 'large' ? 84.0 : (sizeCategory == 'medium' ? 70.0 : 50.0);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: paddingHorizontal,
        vertical: paddingVertical,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8F0FB)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF143767).withValues(alpha: 0.08),
            blurRadius: sizeCategory == 'large' ? 24 : 16,
            offset: Offset(0, sizeCategory == 'large' ? 12 : 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _FeatureItem(
              icon: Icons.location_on_rounded,
              title: 'GPS Verified',
              subtitle: 'Accurate location\nstamped',
              sizeCategory: sizeCategory,
            ),
          ),
          _FeatureDivider(height: dividerHeight),
          Expanded(
            child: _FeatureItem(
              icon: Icons.photo_camera_rounded,
              title: 'Photo Capture',
              subtitle: 'High quality\nevidence',
              sizeCategory: sizeCategory,
            ),
          ),
          _FeatureDivider(height: dividerHeight),
          Expanded(
            child: _FeatureItem(
              icon: Icons.access_time_filled_rounded,
              title: 'Time Stamped',
              subtitle: 'Date & time\nverified',
              sizeCategory: sizeCategory,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.sizeCategory,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String sizeCategory;

  @override
  Widget build(BuildContext context) {
    final double avatarRadius = sizeCategory == 'large' ? 27.0 : (sizeCategory == 'medium' ? 22.0 : 17.0);
    final double iconSize = sizeCategory == 'large' ? 30.0 : (sizeCategory == 'medium' ? 24.0 : 18.0);
    final double spaceAvatarTitle = sizeCategory == 'large' ? 12.0 : (sizeCategory == 'medium' ? 8.0 : 4.0);
    final double titleFontSize = sizeCategory == 'large' ? 14.0 : (sizeCategory == 'medium' ? 12.0 : 10.0);
    final double spaceTitleSubtitle = sizeCategory == 'large' ? 8.0 : (sizeCategory == 'medium' ? 6.0 : 2.0);
    final double subtitleFontSize = sizeCategory == 'large' ? 14.0 : (sizeCategory == 'medium' ? 11.0 : 9.5);
    final double subtitleLineHeight = sizeCategory == 'large' ? 1.25 : (sizeCategory == 'medium' ? 1.2 : 1.15);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: avatarRadius,
          backgroundColor: const Color(0xFFE8F2FF),
          child: Icon(icon, color: const Color(0xFF0876F7), size: iconSize),
        ),
        SizedBox(height: spaceAvatarTitle),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            color: const Color(0xFF0B173E),
            fontSize: titleFontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
        SizedBox(height: spaceTitleSubtitle),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF2F4167),
            fontSize: subtitleFontSize,
            height: subtitleLineHeight,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _FeatureDivider extends StatelessWidget {
  const _FeatureDivider({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: height, color: const Color(0xFFDCE7F6));
  }
}

class _LoginBackground extends StatelessWidget {
  const _LoginBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8FBFF), Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/login_map_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(painter: _SoftBackgroundPainter()),
          ),
        ],
      ),
    );
  }
}

class _SoftBackgroundPainter extends CustomPainter {
  const _SoftBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF4A9DFF).withValues(alpha: 0.10),
              const Color(0xFF4A9DFF).withValues(alpha: 0.00),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width / 2, size.height * 0.24),
              radius: size.width * 0.38,
            ),
          );

    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.24),
      size.width * 0.38,
      haloPaint,
    );

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.78);
    for (var row = 0; row < 5; row++) {
      for (var column = 0; column < 6; column++) {
        canvas.drawCircle(
          Offset(18 + column * 18, 64 + row * 18),
          3.8,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
