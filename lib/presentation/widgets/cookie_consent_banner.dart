import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/tracking/consent_service.dart';

class CookieConsentBanner extends StatelessWidget {
  const CookieConsentBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ConsentService.instance,
      builder: (context, _) {
        if (ConsentService.instance.isDecided) {
          return const SizedBox.shrink();
        }
        final isMobile = MediaQuery.of(context).size.width < 640;
        return Positioned(
          left: isMobile ? 12 : 24,
          right: isMobile ? 12 : null,
          bottom: 16,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF0F172A),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cookie_outlined, size: 17, color: Color(0xFFFBBF24)),
                      const SizedBox(width: 8),
                      Text(
                        'Cookie & Privacy Preferences',
                        style: GoogleFonts.mukta(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'We use essential cookies to process orders and prevent fraud, and optional analytics/marketing cookies to measure campaign performance.',
                    style: GoogleFonts.mukta(
                      fontSize: 12,
                      color: const Color(0xFFCBD5E1),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => ConsentService.instance.setMarketingConsent(false),
                        child: Text(
                          'Essential Only',
                          style: GoogleFonts.mukta(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => ConsentService.instance.setMarketingConsent(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryCrimson,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'Accept All',
                          style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
