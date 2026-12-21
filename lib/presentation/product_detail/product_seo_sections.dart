import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/catalog_models.dart';

/// Short admin-written summary shown above the full product description.
class ProductOverviewBox extends StatelessWidget {
  final String overview;
  final bool isMobile;

  const ProductOverviewBox({super.key, required this.overview, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(isMobile ? 12 : 14),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.25)),
      ),
      child: Text(
        overview,
        style: GoogleFonts.mukta(
          fontSize: isMobile ? 13.5 : 14.5,
          height: 1.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Admin-entered FAQs as expandable question rows.
class ProductFaqList extends StatelessWidget {
  final List<ProductFaqItem> faqs;
  final bool isMobile;

  const ProductFaqList({super.key, required this.faqs, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final faq in faqs)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 14),
                childrenPadding: EdgeInsets.fromLTRB(isMobile ? 12 : 14, 0, isMobile ? 12 : 14, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                iconColor: AppColors.primaryCrimson,
                collapsedIconColor: AppColors.textMuted,
                title: Text(
                  faq.question,
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 13.5 : 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                children: [
                  SelectableText(
                    faq.answer,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 13 : 14,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// YouTube thumbnail with a play button; opens the video on YouTube.
class ProductVideoCard extends StatelessWidget {
  final String videoId;
  final String productTitle;
  final bool isMobile;

  const ProductVideoCard({
    super.key,
    required this.videoId,
    required this.productTitle,
    required this.isMobile,
  });

  Future<void> _open() async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFEF4444), size: 20),
              const SizedBox(width: 6),
              Text(
                'Product Video',
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 15 : 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Material(
              color: Colors.black,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _open,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
                        fit: BoxFit.cover,
                        semanticLabel: '$productTitle video',
                        errorBuilder: (context, error, stackTrace) => const ColoredBox(color: Color(0xFF111827)),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
