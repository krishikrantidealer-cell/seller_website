import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/product_api_service.dart';
import '../../data/services/technical_name_api_service.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/web_footer.dart';
import '../category/category_detail_view.dart';

class TechnicalSearchView extends StatefulWidget {
  final String? initialQuery;

  const TechnicalSearchView({super.key, this.initialQuery});

  @override
  State<TechnicalSearchView> createState() => _TechnicalSearchViewState();
}

class _TechnicalSearchViewState extends State<TechnicalSearchView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  final Set<String> _expandedLetters = {'A'};

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/technical');
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _searchQuery = initial;
      _searchController.text = initial;
    }
    ProductController.instance.addListener(_onProductsUpdated);
    TechnicalNameController.instance.addListener(_onProductsUpdated);
    if (ProductController.instance.products.isEmpty &&
        !ProductController.instance.hasLoadedFromApi) {
      ProductController.instance.fetchProducts();
    }
    if (!TechnicalNameController.instance.hasLoadedFromApi) {
      TechnicalNameController.instance.fetchTechnicalNames();
    }
  }

  void _onProductsUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  List<TechnicalItem> get _allTechnicals {
    final apiItems = TechnicalNameController.instance.items;
    final List<TechnicalItem> items = List<TechnicalItem>.from(
      apiItems.isNotEmpty ? apiItems : TechnicalItem.sampleTechnicalItems,
    );
    final seenNames = items.map((t) => t.name.trim().toLowerCase()).toSet();

    for (final p in ProductController.instance.products) {
      final tech = p.technicalName.trim();
      if (tech.isEmpty) continue;
      final lowerTech = tech.toLowerCase();
      final alreadyCovered = seenNames.any(
        (existing) => existing.contains(lowerTech) || lowerTech.contains(existing),
      );
      if (!alreadyCovered) {
        seenNames.add(lowerTech);
        items.add(
          TechnicalItem(
            name: tech,
            category: p.category.isNotEmpty ? p.category : 'Agricultural Input',
          ),
        );
      }
    }
    return items;
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/technical');
    ProductController.instance.removeListener(_onProductsUpdated);
    TechnicalNameController.instance.removeListener(_onProductsUpdated);
    _searchController.dispose();
    super.dispose();
  }

  List<TechnicalItem> get _filteredTechnicals {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _allTechnicals;
    return _allTechnicals
        .where((item) => item.name.toLowerCase().contains(q))
        .toList();
  }

  Map<String, List<TechnicalItem>> get _groupedByLetter {
    final Map<String, List<TechnicalItem>> groups = {};
    for (final item in _filteredTechnicals) {
      final letter = item.firstLetter;
      groups.putIfAbsent(letter, () => []).add(item);
    }
    final sortedKeys = groups.keys.toList()..sort();
    final Map<String, List<TechnicalItem>> sortedMap = {};
    for (final key in sortedKeys) {
      final list = groups[key]!
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      sortedMap[key] = list;
    }
    return sortedMap;
  }

  void _onSelectTechnical(TechnicalItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailView(
          initialCategoryId: 'all',
          initialTechnicalName: item.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupedByLetter;
    final hasQuery = _searchQuery.trim().isNotEmpty;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const QuickCartDrawer(),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TopInfoBar(),
                MainNavHeader(
                  onCartTap: () {
                    _scaffoldKey.currentState?.openEndDrawer();
                  },
                  onSearch: (q) {
                    setState(() {
                      _searchQuery = q;
                      _searchController.text = q;
                    });
                  },
                ),
                if (MediaQuery.sizeOf(context).width >= 768)
                  CategoryRibbon(
                    selectedCategoryId: 'all',
                    onCategorySelected: (catId, subcategory) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CategoryDetailView(
                            initialCategoryId: catId,
                            initialSubcategory: subcategory,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isMobile = constraints.maxWidth < 768;

                      return Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 14 : 24,
                          vertical: isMobile ? 16 : 28,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTitleRow(context, isMobile),
                                SizedBox(height: isMobile ? 14 : 20),
                                _buildSearchInput(isMobile),
                                SizedBox(height: isMobile ? 14 : 20),
                                if (grouped.isEmpty)
                                  _buildEmptyState()
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: grouped.length,
                                    separatorBuilder: (_, _) =>
                                        SizedBox(height: isMobile ? 8 : 10),
                                    itemBuilder: (context, index) {
                                      final letter = grouped.keys.elementAt(index);
                                      final items = grouped[letter]!;
                                      final isExpanded = hasQuery ||
                                          _expandedLetters.contains(letter);

                                      return _buildLetterAccordionCard(
                                        letter: letter,
                                        items: items,
                                        isExpanded: isExpanded,
                                        isMobile: isMobile,
                                      );
                                    },
                                  ),
                                SizedBox(height: isMobile ? 24 : 48),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const WebFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleRow(BuildContext context, bool isMobile) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.maybePop(context),
          borderRadius: BorderRadius.circular(20),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(
              Icons.arrow_back,
              size: 22,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Search By Technical Name',
          style: GoogleFonts.mukta(
            fontSize: isMobile ? 20 : 24,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchInput(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        style: GoogleFonts.mukta(
          fontSize: isMobile ? 14 : 15,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Search technical names...',
          hintStyle: GoogleFonts.mukta(
            fontSize: isMobile ? 14 : 15,
            color: AppColors.textMuted,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.textMuted,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    setState(() {
                      _searchQuery = '';
                      _searchController.clear();
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildLetterAccordionCard({
    required String letter,
    required List<TechnicalItem> items,
    required bool isExpanded,
    required bool isMobile,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (_expandedLetters.contains(letter)) {
                  _expandedLetters.remove(letter);
                } else {
                  _expandedLetters.add(letter);
                }
              });
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 20,
                vertical: isMobile ? 12 : 14,
              ),
              color: AppColors.primaryDarkCrimson,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    letter,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 16 : 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.white,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return InkWell(
                  onTap: () => _onSelectTechnical(item),
                  hoverColor: const Color(0xFFF8FAFC),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 20,
                      vertical: isMobile ? 12 : 14,
                    ),
                    child: Text(
                      item.name,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 14 : 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 36, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(
            'No technical names matched "$_searchQuery"',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
