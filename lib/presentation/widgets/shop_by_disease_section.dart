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
  static const String _expertCardBgUrl = '$_gcsBase/expert-card.jpg';

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';
  String _query = '';
  bool _isViewAllHovered = false;

  static const _filters = <({String id, String label, IconData? icon})>[
    (id: 'all', label: 'All Problems', icon: null),
    (id: 'insect', label: 'Insect Pests', icon: Icons.bug_report_rounded),
    (id: 'fungal', label: 'Fungal Diseases', icon: Icons.eco_rounded),
    (id: 'bacterial', label: 'Bacterial Diseases', icon: Icons.coronavirus_rounded),
    (id: 'weed', label: 'Weeds', icon: Icons.grass_rounded),
    (id: 'nutrient', label: 'Nutrient Deficiency', icon: Icons.spa_rounded),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

    final filtered = pool.where((sub) {
      final meta = _classifyProblem(sub);
      if (_selectedFilter != 'all' && meta.categoryId != _selectedFilter) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        if (!sub.name.toLowerCase().contains(q) &&
            !meta.tagLabel.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).take(6).toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 24 : 38,
        horizontal: widget.isMobile ? 10 : 20,
      ),
      color: const Color(0xFFFDF8F2),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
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
                                text: 'Protect Your Crops\nfrom ',
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 22 : 30,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF111827),
                                  height: 1.15,
                                ),
                              ),
                              TextSpan(
                                text: 'Common Problems',
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 22 : 30,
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
                  const SizedBox(width: 12),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (e) {
                      if (!widget.isMobile &&
                          e.kind == PointerDeviceKind.mouse) {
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
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.isMobile ? 12 : 16,
                          vertical: widget.isMobile ? 7 : 9,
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
                                fontSize: widget.isMobile ? 12 : 13.5,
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
              ),
              SizedBox(height: widget.isMobile ? 16 : 22),

              // Search & Category Filter Pills Row
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: widget.isMobile ? double.infinity : 270,
                    height: 38,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _query = val.trim()),
                      style: GoogleFonts.mukta(
                        fontSize: 13,
                        color: const Color(0xFF111827),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search disease, pest or crop problem..',
                        hintStyle: GoogleFonts.mukta(
                          fontSize: 12.5,
                          color: const Color(0xFF94A3B8),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 17,
                          color: Color(0xFF64748B),
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 15),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: _brandRed),
                        ),
                      ),
                    ),
                  ),
                  ..._filters.map((f) {
                    final active = _selectedFilter == f.id;
                    return InkWell(
                      onTap: () => setState(() => _selectedFilter = f.id),
                      borderRadius: BorderRadius.circular(24),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active ? _brandRed : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: active
                                ? _brandRed
                                : const Color(0xFFE5E7EB),
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: _brandRed.withValues(alpha: 0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (f.icon != null) ...[
                              Icon(
                                f.icon,
                                size: 14,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFF15803D),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              f.label,
                              style: GoogleFonts.mukta(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              SizedBox(height: widget.isMobile ? 16 : 22),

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
                          crossAxisCount: isWide
                              ? 3
                              : (constraints.maxWidth >= 540 ? 2 : 1),
                        );

                  if (!isWide) {
                    return Column(
                      children: [
                        _buildExpertCard(height: 360),
                        const SizedBox(height: 16),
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
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFFFFF5F5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Expert Guidance Background Artwork
            Positioned.fill(
              child: Image.network(
                _expertCardBgUrl,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                filterQuality: FilterQuality.high,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFF5F5), Color(0xFFFEE2E2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),

            // Left subtle readability wash so text stays crisp over background
            Positioned(
              left: 0,
              top: 0,
              bottom: 70,
              width: 260,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFFFF7F7).withValues(alpha: 0.92),
                      const Color(0xFFFFF7F7).withValues(alpha: 0.0),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // Card Content
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 225,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "Not sure what's\n",
                            style: GoogleFonts.mukta(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              height: 1.15,
                            ),
                          ),
                          TextSpan(
                            text: 'affecting your crop?',
                            style: GoogleFonts.mukta(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _brandRed,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          size: 16,
                          color: _brandRed,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 175,
                        child: Text(
                          'Get expert guidance from our agri experts.',
                          style: GoogleFonts.mukta(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildExpertBullet(Icons.eco_outlined, 'Crop Problem Guidance'),
                  const SizedBox(height: 8),
                  _buildExpertBullet(
                    Icons.inventory_2_outlined,
                    'Product Selection Help',
                  ),
                  const SizedBox(height: 8),
                  _buildExpertBullet(
                    Icons.science_outlined,
                    'Usage & Application Support',
                  ),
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
      ),
    );
  }

  Widget _buildExpertBullet(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _brandRed),
        const SizedBox(width: 7),
        Text(
          text,
          style: GoogleFonts.mukta(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Widget _buildProblemsGrid(
    List<StoreSubCollection> items, {
    required int crossAxisCount,
  }) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += crossAxisCount) {
      final slice = items.skip(i).take(crossAxisCount).toList();
      rows.add(
        Row(
          children: [
            for (int j = 0; j < crossAxisCount; j++) ...[
              if (j > 0) const SizedBox(width: 14),
              Expanded(
                child: j < slice.length
                    ? _DiseaseProblemCard(
                        sub: slice[j],
                        meta: _classifyProblem(slice[j]),
                        imageUrl: (slice[j].image?.trim().isNotEmpty ?? false)
                            ? slice[j].image!.trim()
                            : _fallbackImageFor(slice[j]),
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
        rows.add(const SizedBox(height: 14));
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
  final bool enableHover;
  final VoidCallback onTap;

  const _DiseaseProblemCard({
    required this.sub,
    required this.meta,
    required this.imageUrl,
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
          height: 201,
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
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.meta.icon, size: 11, color: widget.meta.color),
                    const SizedBox(width: 4),
                    Text(
                      widget.meta.tagLabel,
                      style: GoogleFonts.mukta(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: widget.meta.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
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
