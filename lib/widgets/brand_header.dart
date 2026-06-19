import 'package:flutter/material.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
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
                text: 'GPS ',
                style: TextStyle(color: Color(0xFF0B2352)),
              ),
              TextSpan(
                text: 'Camera',
                style: TextStyle(color: Color(0xFF1975F7)),
              ),
            ],
          ),
        ),
        SizedBox(height: isSmall ? 4 : 6),
        Text(
          '- GeoProof',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF536379),
            fontSize: subtitleSize,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),

      ],
    );
  }
}
