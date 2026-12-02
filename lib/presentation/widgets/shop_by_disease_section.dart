import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

class ShopByDiseaseSection extends StatefulWidget {
  final StoreCollection collection;
  final bool isMobile;
  final void Function(StoreSubCollection sub) onSelectProblem;
  final VoidCallback onViewAllProblems;

  const ShopByDiseaseSection({
    super.key,
    required this.collection,
    required this.isMobile,
    required this.onSelectProblem,
    required this.onViewAllProblems,
  });

  @override
  State<ShopByDiseaseSection> createState() => _ShopByDiseaseSectionState();
}

class _ShopByDiseaseSectionState extends State<ShopByDiseaseSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const String _gcsBase =
      'https://storage.googleapis.com/sellerhub-prod-media-us/shop-by-disease';
  static const String _expertCardBgUrl = '$_gcsBase/expert-card-v11.png';

  bool _isViewAllHovered = false;

  ({String categoryId, String tagLabel, IconData icon, Color color})
      _classifyProblem(StoreSubCollection sub) {
    final text = '${sub.name} ${sub.slug}'.toLowerCase();
    if (text.contains('miner') ||
        text.contains('aphid') ||
        text.contains('thrip') ||
        text.contains('borer') ||
        text.contains('mite') ||
        text.contains('whitefly') ||
        text.contains('worm') ||
        text.contains('insect') ||
        text.contains('pest')) {
      return (
        categoryId: 'insect',
        tagLabel: 'Insect Pest',
        icon: Icons.bug_report_rounded,
        color: const Color(0xFFB91C1C),
      );
    }
    if (text.contains('mildew') ||
        text.contains('rust') ||
        text.contains('blight') ||
        text.contains('rot') ||
        text.contains('wilt') ||
        text.contains('fung')) {
      return (
        categoryId: 'fungal',
        tagLabel: 'Fungal Disease',
        icon: Icons.eco_rounded,
        color: const Color(0xFFC81E1E),
      );
    }
    if (text.contains('bacter') || text.contains('canker') || text.contains('streak')) {
      return (
        categoryId: 'bacterial',
        tagLabel: 'Bacterial Disease',
        icon: Icons.coronavirus_rounded,
        color: const Color(0xFFB45309),
      );
    }
    if (text.contains('weed') || text.contains('grass')) {
      return (
        categoryId: 'weed',
        tagLabel: 'Weed Problem',
        icon: Icons.grass_rounded,
        color: const Color(0xFF991B1B),
      );
    }
    if (text.contains('nutrient') ||
        text.contains('deficien') ||
        text.contains('yellow') ||
        text.contains('chlorosis') ||
        text.contains('zinc') ||
        text.contains('boron') ||
        text.contains('nitrogen')) {
      return (
        categoryId: 'nutrient',
        tagLabel: 'Nutrient Deficiency',
        icon: Icons.spa_rounded,
        color: const Color(0xFF9F1239),
      );
    }
    return (
      categoryId: 'fungal',
      tagLabel: 'Crop Problem',
      icon: Icons.eco_rounded,
      color: _brandRed,
    );
  }

  String _fallbackImageFor(StoreSubCollection sub) {
    final text = '${sub.name} ${sub.slug}'.toLowerCase();
    if (text.contains('miner')) return '$_gcsBase/leaf-miner.jpg';
    if (text.contains('mildew')) return '$_gcsBase/powdery-mildew.jpg';
    if (text.contains('rust')) return '$_gcsBase/rust-disease.jpg';
    if (text.contains('aphid')) return '$_gcsBase/aphids.jpg';
    if (text.contains('weed') || text.contains('grass')) {
      return '$_gcsBase/grass-weeds.jpg';
    }
    if (text.contains('nutrient') || text.contains('deficien')) {
      return '$_gcsBase/nutrient-deficiency.jpg';
    }
    return '';
  }

  Future<void> _launchExternal(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final activeSubs = widget.collection.subCollections
        .where((s) => s.isActive)
        .toList();
    final pool = activeSubs.isNotEmpty
        ? activeSubs
        : widget.collection.subCollections;
    if (pool.isEmpty) return const SizedBox.shrink();

    final filtered = pool.take(6).toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 16 : 34,
        horizontal: widget.isMobile ? 8 : 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: SHOP BY DISEASES — / Protect Your Crops from Common Problems / View All Problems ->
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'SHOP BY DISEASES',
                              style: GoogleFonts.mukta(
                                color: _brandRed,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(width: 24, height: 1.8, color: _brandRed),
                          ],
                        ),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: widget.isMobile
                                    ? 'Protect Crops from '
                                    : 'Protect Your Crops\nfrom ',
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 17.5 : 30,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF111827),
                                  height: 1.15,
                                ),
                              ),
                              TextSpan(
                                text: 'Common Problems',
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 17.5 : 30,
                                  fontWeight: FontWeight.w800,
                                  color: _brandRed,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.isMobile) ...[
                    const SizedBox(width: 12),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (e) {
                        if (e.kind == PointerDeviceKind.mouse) {
                          setState(() => _isViewAllHovered = true);
                        }
                      },
                      onExit: (_) {
                        if (_isViewAllHovered) {
                          setState(() => _isViewAllHovered = false);
                        }
                      },
                      child: GestureDetector(
                        onTap: widget.onViewAllProblems,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _isViewAllHovered ? _brandRed : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: _isViewAllHovered
                                  ? _brandRed
                                  : _brandRed.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View All Problems',
                                style: GoogleFonts.mukta(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _isViewAllHovered
                                      ? Colors.white
                                      : const Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color:
                                    _isViewAllHovered ? Colors.white : _brandRed,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: widget.isMobile ? 10 : 22),

              // Main Content: Left Expert Guidance Card + Right 3x2 Problem Cards Grid
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 940;
                  final problemGrid = filtered.isEmpty
                      ? Container(
                          height: 220,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Text(
                            'No matching crop problems found.',
                            style: GoogleFonts.mukta(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        )
                      : _buildProblemsGrid(
                          filtered,
                          crossAxisCount: isWide ? 3 : 2,
                          cardHeight: widget.isMobile ? 148.0 : 201.0,
                          spacing: widget.isMobile ? 8.0 : 14.0,
                        );

                  if (widget.isMobile) {
                    return Column(
                      children: [
                        problemGrid,
                        const SizedBox(height: 14),
                        Center(
                          child: GestureDetector(
                            onTap: widget.onViewAllProblems,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _brandRed.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View All',
                                    style: GoogleFonts.mukta(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 15,
                                    color: _brandRed,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  if (!isWide) {
                    return Column(
                      children: [
                        _buildExpertCard(height: 340),
                        const SizedBox(height: 12),
                        problemGrid,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: _buildExpertCard(height: 416),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 7,
                        child: problemGrid,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpertCard({required double height}) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Expert Guidance Background Artwork (transparent PNG, no box/shadow behind)
          Positioned.fill(
            child: Image.network(
              _expertCardBgUrl,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, _, _) => Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF5F5), Color(0xFFFEE2E2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),

            // Card Content
            Padding(
              padding: EdgeInsets.fromLTRB(
                widget.isMobile ? 16 : 22,
                widget.isMobile ? 16 : 22,
                widget.isMobile ? 14 : 20,
                widget.isMobile ? 14 : 18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: widget.isMobile ? 200 : 265,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "Not sure what's\n",
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 20 : 26,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              height: 1.12,
                            ),
                          ),
                          TextSpan(
                            text: 'affecting your crop?',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 20 : 26,
                              fontWeight: FontWeight.w800,
                              color: _brandRed,
                              height: 1.12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: widget.isMobile ? 10 : 14),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          size: 18,
                          color: _brandRed,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 205,
                        child: Text(
                          'Get expert guidance from our agri experts.',
                          style: GoogleFonts.mukta(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!widget.isMobile) ...[
                    const SizedBox(height: 18),
                    _buildExpertBullet(Icons.eco_outlined, 'Crop Problem Guidance'),
                    const SizedBox(height: 10),
                    _buildExpertBullet(
                      Icons.inventory_2_outlined,
                      'Product Selection Help',
                    ),
                    const SizedBox(height: 10),
                    _buildExpertBullet(
                      Icons.science_outlined,
                      'Usage & Application Support',
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: _ExpertCtaButton(
                          label: 'Chat on WhatsApp',
                          icon: Icons.chat_rounded,
                          iconColor: const Color(0xFF16A34A),
                          onTap: () => _launchExternal(
                            'https://wa.me/919098544263?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20need%20help%20with%20a%20crop%20problem.',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ExpertCtaButton(
                          label: 'Call an Expert',
                          icon: Icons.call_outlined,
                          iconColor: _brandRed,
                          onTap: () => _launchExternal('tel:+919098544263'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildExpertBullet(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _brandRed.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: _brandRed),
          const SizedBox(width: 8),
          Text(
            text,
            style: GoogleFonts.mukta(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProblemsGrid(
    List<StoreSubCollection> items, {
    required int crossAxisCount,
    double cardHeight = 201.0,
    double spacing = 14.0,
  }) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += crossAxisCount) {
      final slice = items.skip(i).take(crossAxisCount).toList();
      rows.add(
        Row(
          children: [
            for (int j = 0; j < crossAxisCount; j++) ...[
              if (j > 0) SizedBox(width: spacing),
              Expanded(
                child: j < slice.length
                    ? _DiseaseProblemCard(
                        sub: slice[j],
                        meta: _classifyProblem(slice[j]),
                        imageUrl: (slice[j].image?.trim().isNotEmpty ?? false)
                            ? slice[j].image!.trim()
                            : _fallbackImageFor(slice[j]),
                        cardHeight: cardHeight,
                        enableHover: !widget.isMobile,
                        onTap: () => widget.onSelectProblem(slice[j]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
      if (i + crossAxisCount < items.length) {
        rows.add(SizedBox(height: spacing));
      }
    }
    return Column(children: rows);
  }
}

class _ExpertCtaButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _ExpertCtaButton({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 13,
                color: Color(0xFFC81E1E),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiseaseProblemCard extends StatefulWidget {
  final StoreSubCollection sub;
  final ({String categoryId, String tagLabel, IconData icon, Color color}) meta;
  final String imageUrl;
  final double cardHeight;
  final bool enableHover;
  final VoidCallback onTap;

  const _DiseaseProblemCard({
    required this.sub,
    required this.meta,
    required this.imageUrl,
    this.cardHeight = 201.0,
    required this.enableHover,
    required this.onTap,
  });

  @override
  State<_DiseaseProblemCard> createState() => _DiseaseProblemCardState();
}

class _DiseaseProblemCardState extends State<_DiseaseProblemCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final activeHover = widget.enableHover && _isHovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (widget.enableHover && e.kind == PointerDeviceKind.mouse) {
          setState(() => _isHovered = true);
        }
      },
      onExit: (_) {
        if (_isHovered) setState(() => _isHovered = false);
      },
      child: GestureDetector(
        onTap: () {
          if (_isHovered) setState(() => _isHovered = false);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: widget.cardHeight,
          transform: Matrix4.translationValues(0, activeHover ? -3 : 0, 0),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: activeHover
                  ? _brandRed.withValues(alpha: 0.35)
                  : const Color(0xFFEDE7DE),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: activeHover ? 0.09 : 0.04),
                blurRadius: activeHover ? 16 : 8,
                offset: Offset(0, activeHover ? 6 : 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: double.infinity,
                    child: widget.imageUrl.isNotEmpty
                        ? AppProductImage(
                            imageUrl: widget.imageUrl,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            fallbackIcon: widget.meta.icon,
                          )
                        : Container(
                            color: const Color(0xFFF1F5F9),
                            child: Icon(
                              widget.meta.icon,
                              size: 36,
                              color: widget.meta.color,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.sub.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111827),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: activeHover
                          ? _brandRed
                          : const Color(0xFFFFF1F2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: activeHover ? Colors.white : _brandRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
