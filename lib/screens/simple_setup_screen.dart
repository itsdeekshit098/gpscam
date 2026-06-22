import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';

class SimpleSetupScreen extends StatefulWidget {
  const SimpleSetupScreen({Key? key}) : super(key: key);

  @override
  State<SimpleSetupScreen> createState() => _SimpleSetupScreenState();
}

class _SimpleSetupScreenState extends State<SimpleSetupScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  bool _isLoading = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _proceed({bool skip = false}) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final name = skip ? '' : _nameController.text.trim();
    final company = skip ? '' : _companyController.text.trim();

    // Store a sentinel value so we know setup was done (even if skipped)
    await prefs.setString(AppConstants.prefsUserNameKey, name.isNotEmpty ? name : '__skipped__');
    if (company.isNotEmpty) {
      await prefs.setString(AppConstants.prefsUserCompanyKey, company);
    }

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/simple-camera');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isTablet =
                    constraints.maxWidth >= Responsive.tabletBreakpoint;
                final bool isSmall = constraints.maxHeight < 660;
                return Column(
                  children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isTablet ? 560.0 : double.infinity,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        SizedBox(height: isSmall ? 24.0 : 48.0),

                        // Header
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.2),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: isSmall ? 12.0 : 20.0),
                        Text(
                          'Personalize Your Stamp',
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your name and company will appear on every photo you take. Both are optional.',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),

                        SizedBox(height: isSmall ? 20.0 : 40.0),

                        // Preview watermark chip
                        _buildWatermarkPreview(),

                        SizedBox(height: isSmall ? 16.0 : 32.0),

                        // Name field
                        TextField(
                          key: const Key('simple_name_field'),
                          controller: _nameController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Your Name',
                            hintText: 'e.g. Ravi Kumar',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            labelStyle:
                                const TextStyle(color: AppColors.textSecondary),
                            prefixIconColor: AppColors.textSecondary,
                          ),
                          style: const TextStyle(color: AppColors.textPrimary),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        // Company field
                        TextField(
                          key: const Key('simple_company_field'),
                          controller: _companyController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Company / Business Name',
                            hintText: 'e.g. Acme Logistics (optional)',
                            prefixIcon: const Icon(Icons.business_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            labelStyle:
                                const TextStyle(color: AppColors.textSecondary),
                            prefixIconColor: AppColors.textSecondary,
                          ),
                          style: const TextStyle(color: AppColors.textPrimary),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _proceed(),
                        ),

                        SizedBox(height: isSmall ? 16.0 : 32.0),

                        // Get Started button
                        ElevatedButton(
                          key: const Key('simple_start_button'),
                          onPressed: _isLoading ? null : () => _proceed(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Get Started'),
                        ),

                        const SizedBox(height: 12),

                        // Skip
                        Center(
                          child: TextButton(
                            key: const Key('simple_skip_button'),
                            onPressed: _isLoading ? null : () => _proceed(skip: true),
                            child: const Text(
                              'Skip — I\'ll add my name later',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: isSmall ? 12.0 : 24.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWatermarkPreview() {
    final name = _nameController.text.trim();
    final company = _companyController.text.trim();

    String nameDisplay = name.isNotEmpty ? name : 'Your Name';
    String companyDisplay = company.isNotEmpty ? company : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Watermark Preview',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.map, color: Colors.white54, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📍 Sri Sathyasai, Andhra Pradesh',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Lat 14.09 | Long 77.59',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    Text(
                      '📅 15 Jun 2026  12:29 PM',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    if (companyDisplay.isNotEmpty)
                      Text(
                        '$nameDisplay · $companyDisplay',
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      Text(
                        nameDisplay,
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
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
