import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/category_api_service.dart';
import '../../data/services/product_api_service.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/wishlist_state.dart';
import '../../logic/category/category_bloc.dart';
import '../../logic/category/category_state.dart';
import 'app_product_image.dart';
import 'auth_modal.dart';
import '../profile/farmer_profile_view.dart';
import '../orders/my_orders_view.dart';
import '../search/search_results_view.dart';
import '../technical/technical_search_view.dart';
import '../wishlist/wishlist_view.dart';
import '../sell_with_us/sell_with_us_view.dart';
import '../be_a_partner/be_a_partner_view.dart';

class MobileNavigationDrawer extends StatelessWidget {
  final String selectedCategoryId;
  final String? selectedSubcategory;
  final Function(String categoryId, String? subcategory) onCategorySelected;
  final VoidCallback? onAllProductsSelected;

  const MobileNavigationDrawer({
    super.key,
    this.selectedCategoryId = 'all',
    this.selectedSubcategory,
    required this.onCategorySelected,
    this.onAllProductsSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) {
        return Drawer(
      backgroundColor: const Color(0xFFFDFBF7),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Compact Brand Header
            _buildDrawerHeader(context),

            // Scrollable Navigation Body
            Expanded(
              child: Builder(
                builder: (context) {
                  final categoryBloc = context.read<CategoryBloc?>();
                  if (categoryBloc != null) {
                    return BlocBuilder<CategoryBloc, CategoryState>(
                      bloc: categoryBloc,
                      builder: (context, state) {
                        return _buildCategoriesList(context, state.effectiveCategories);
                      },
                    );
                  }
                  return ListenableBuilder(
                    listenable: CategoryController.instance,
                    builder: (context, _) {
                      return _buildCategoriesList(context, CategoryController.instance.categories);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildCategoriesList(BuildContext context, List<CategoryItem> categories) {
    return ListView(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: [
                      // Quick Actions Bar (Orders, Wishlist, Technical, Profile)
                      _buildQuickActionBar(context),

                      // Be a Partner Banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const BeAPartnerView()));
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFECACA)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.handshake_rounded, size: 18, color: AppColors.primaryCrimson),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    LanguageController.instance.tr('be_a_partner'),
                                    style: GoogleFonts.mukta(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryCrimson,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.primaryCrimson),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Sell With Us Banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const SellWithUsView()));
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFECACA)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.storefront_rounded, size: 18, color: Color(0xFF991B1B)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TrText(
                                    'Sell with Us (Seller & Dealer Hub)',
                                    style: GoogleFonts.mukta(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF991B1B)),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Section Header: Categories
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TrText(
                              'CATEGORIES',
                              style: GoogleFonts.mukta(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: TrText(
                                '${categories.length} Categories',
                                style: GoogleFonts.mukta(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // All Products Item
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        child: Material(
                          color: selectedCategoryId == 'all' ? AppColors.softRose : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: selectedCategoryId == 'all'
                                  ? Color(0xFFC81E1E).withValues(alpha: 0.4)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            minLeadingWidth: 26,
                            leading: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: selectedCategoryId == 'all' ? Color(0xFFC81E1E) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Icon(
                                Icons.grid_view_rounded,
                                size: 16,
                                color: selectedCategoryId == 'all' ? Colors.white : Color(0xFFC81E1E),
                              ),
                            ),
                            title: TrText(
                              'All Products',
                              style: GoogleFonts.mukta(
                                fontWeight: selectedCategoryId == 'all' ? FontWeight.w700 : FontWeight.w600,
                                fontSize: 12.5,
                                color: selectedCategoryId == 'all' ? Color(0xFF991B1B) : AppColors.textPrimary,
                              ),
                            ),
                            trailing: selectedCategoryId == 'all'
                                ? const Icon(Icons.check_circle_rounded, color: Color(0xFFC81E1E), size: 16)
                                : const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textMuted),
                            onTap: () {
                              Navigator.pop(context);
                              if (onAllProductsSelected != null) {
                                onAllProductsSelected!();
                              } else {
                                onCategorySelected('all', null);
                              }
                            },
                          ),
                        ),
                      ),

                      // Major Categories Accordions
                      ...categories.map((cat) {
                        final isCatSelected = selectedCategoryId == cat.id;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          child: Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: isCatSelected ? Color(0xFFC81E1E).withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
                                width: isCatSelected ? 1.2 : 1.0,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                key: PageStorageKey('drawer_cat_${cat.id}'),
                                initiallyExpanded: isCatSelected,
                                dense: true,
                                minTileHeight: 38,
                                childrenPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                leading: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isCatSelected ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isCatSelected ? Color(0xFFC81E1E).withValues(alpha: 0.2) : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: (cat.categoryImageUrl != null &&
                                          cat.categoryImageUrl!.trim().isNotEmpty)
                                      ? AppProductImage(
                                          imageUrl: cat.categoryImageUrl!,
                                          width: 22,
                                          height: 22,
                                          fit: BoxFit.cover,
                                          borderRadius: 4,
                                        )
                                      : (cat.icon.isNotEmpty
                                          ? Text(cat.icon, style: const TextStyle(fontSize: 14))
                                          : Icon(
                                              Icons.category_outlined,
                                              size: 14,
                                              color: isCatSelected
                                                  ? Color(0xFFC81E1E)
                                                  : AppColors.textSecondary,
                                            )),
                                ),
                                title: TrText(
                                  cat.name,
                                  style: GoogleFonts.mukta(
                                    fontWeight: isCatSelected ? FontWeight.w700 : FontWeight.w600,
                                    fontSize: 12.5,
                                    color: isCatSelected ? Color(0xFF991B1B) : AppColors.textPrimary,
                                  ),
                                ),
                                children: [
                                  Material(
                                    color: const Color(0xFFF8FAFC),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      child: Column(
                                        children: [
                                          // Quick All in Category button
                                          InkWell(
                                            onTap: () {
                                              Navigator.pop(context);
                                              onCategorySelected(cat.id, null);
                                            },
                                            borderRadius: BorderRadius.circular(6),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: isCatSelected && selectedSubcategory == null
                                                    ? Color(0xFFC81E1E)
                                                    : Colors.white,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: isCatSelected && selectedSubcategory == null
                                                      ? Color(0xFFC81E1E)
                                                      : const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(
                                                    'All in ${cat.name}',
                                                    style: GoogleFonts.mukta(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 11.5,
                                                      color: isCatSelected && selectedSubcategory == null
                                                          ? Colors.white
                                                          : Color(0xFF991B1B),
                                                    ),
                                                  ),
                                                  Icon(
                                                    Icons.arrow_forward_rounded,
                                                    size: 13,
                                                    color: isCatSelected && selectedSubcategory == null
                                                        ? Colors.white
                                                        : Color(0xFFC81E1E),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 4),

                                          // Groups and subcategories (compact rows; only expand if nested subcategories exist)
                                          if (cat.groups.isNotEmpty)
                                            ...cat.groups.map((group) {
                                              if (group.subcategories.isEmpty) {
                                                final isGroupSelected = isCatSelected && selectedSubcategory == group.name;
                                                return InkWell(
                                                  onTap: () {
                                                    Navigator.pop(context);
                                                    onCategorySelected(cat.id, group.name);
                                                  },
                                                  borderRadius: BorderRadius.circular(5),
                                                  child: Container(
                                                    margin: const EdgeInsets.only(bottom: 2),
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                                    decoration: BoxDecoration(
                                                      color: isGroupSelected ? const Color(0xFFFEF2F2) : Colors.white,
                                                      borderRadius: BorderRadius.circular(5),
                                                      border: Border.all(
                                                        color: isGroupSelected
                                                            ? Color(0xFFC81E1E).withValues(alpha: 0.35)
                                                            : const Color(0xFFE2E8F0),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        if (group.icon != null) ...[
                                                          Text(group.icon!, style: const TextStyle(fontSize: 12)),
                                                          const SizedBox(width: 6),
                                                        ],
                                                        Expanded(
                                                          child: Text(
                                                            group.name,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: GoogleFonts.mukta(
                                                              fontSize: 11.5,
                                                              fontWeight: isGroupSelected ? FontWeight.w700 : FontWeight.w600,
                                                              color: isGroupSelected
                                                                  ? Color(0xFF991B1B)
                                                                  : AppColors.textPrimary,
                                                            ),
                                                          ),
                                                        ),
                                                        Icon(
                                                          isGroupSelected ? Icons.check_rounded : Icons.chevron_right_rounded,
                                                          size: 14,
                                                          color: isGroupSelected ? Color(0xFFC81E1E) : const Color(0xFF94A3B8),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }
                                              return Padding(
                                                padding: const EdgeInsets.only(bottom: 3),
                                                child: Material(
                                                  color: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(5),
                                                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                                                  ),
                                                  clipBehavior: Clip.antiAlias,
                                                  child: Theme(
                                                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                                    child: ExpansionTile(
                                                      dense: true,
                                                      minTileHeight: 32,
                                                      childrenPadding: EdgeInsets.zero,
                                                      visualDensity: VisualDensity.compact,
                                                      tilePadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                                      leading: group.icon != null
                                                          ? Text(group.icon!, style: const TextStyle(fontSize: 12))
                                                          : null,
                                                      title: Text(
                                                        group.name,
                                                        style: GoogleFonts.mukta(
                                                          fontSize: 11.5,
                                                          fontWeight: FontWeight.w600,
                                                          color: selectedSubcategory == group.name
                                                              ? Color(0xFF991B1B)
                                                              : AppColors.textPrimary,
                                                        ),
                                                      ),
                                                      children: [
                                                        Container(
                                                          color: const Color(0xFFFAFAFA),
                                                          padding: const EdgeInsets.fromLTRB(12, 2, 8, 4),
                                                          child: Column(
                                                            children: [
                                                              InkWell(
                                                                onTap: () {
                                                                  Navigator.pop(context);
                                                                  onCategorySelected(cat.id, group.name);
                                                                },
                                                                child: Padding(
                                                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                                                  child: Row(
                                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                    children: [
                                                                      Text(
                                                                        'All ${group.name}',
                                                                        style: GoogleFonts.mukta(
                                                                          fontSize: 11,
                                                                          fontWeight: FontWeight.w700,
                                                                          color: Color(0xFFC81E1E),
                                                                        ),
                                                                      ),
                                                                      const Icon(Icons.arrow_forward_rounded, size: 12, color: Color(0xFFC81E1E)),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                              ...group.subcategories.map((sub) {
                                                                final isSubSelected = isCatSelected && selectedSubcategory == sub;
                                                                return InkWell(
                                                                  onTap: () {
                                                                    Navigator.pop(context);
                                                                    onCategorySelected(cat.id, sub);
                                                                  },
                                                                  child: Padding(
                                                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                                                    child: Row(
                                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                      children: [
                                                                        Expanded(
                                                                          child: Text(
                                                                            sub,
                                                                            style: GoogleFonts.mukta(
                                                                              fontSize: 11,
                                                                              fontWeight: isSubSelected ? FontWeight.w700 : FontWeight.w500,
                                                                              color: isSubSelected ? Color(0xFF991B1B) : AppColors.textSecondary,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        Icon(
                                                                          isSubSelected ? Icons.check : Icons.chevron_right_rounded,
                                                                          size: 13,
                                                                          color: isSubSelected ? Color(0xFFC81E1E) : const Color(0xFFCBD5E1),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                );
                                                              }),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            })
                                          else
                                            ...cat.subcategories.map((sub) {
                                              final isSubSelected = isCatSelected && selectedSubcategory == sub;
                                              return InkWell(
                                                onTap: () {
                                                  Navigator.pop(context);
                                                  onCategorySelected(cat.id, sub);
                                                },
                                                borderRadius: BorderRadius.circular(5),
                                                child: Container(
                                                  margin: const EdgeInsets.only(bottom: 2),
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: isSubSelected ? const Color(0xFFFEF2F2) : Colors.white,
                                                    borderRadius: BorderRadius.circular(5),
                                                    border: Border.all(
                                                      color: isSubSelected
                                                          ? Color(0xFFC81E1E).withValues(alpha: 0.35)
                                                          : const Color(0xFFE2E8F0),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          sub,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: GoogleFonts.mukta(
                                                            fontSize: 11.5,
                                                            fontWeight: isSubSelected ? FontWeight.w700 : FontWeight.w500,
                                                            color: isSubSelected ? Color(0xFF991B1B) : AppColors.textSecondary,
                                                          ),
                                                        ),
                                                      ),
                                                      Icon(
                                                        isSubSelected ? Icons.check : Icons.chevron_right_rounded,
                                                        size: 13,
                                                        color: isSubSelected ? Color(0xFFC81E1E) : const Color(0xFFCBD5E1),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            }),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),

                      const SizedBox(height: 10),
                      _buildShopByBrandsSection(context),
                      const SizedBox(height: 16),
                    ],
                  );
  }

  Widget _buildShopByBrandsSection(BuildContext context) {
    final byKey = <String, ({String display, int count})>{};
    for (final p in ProductController.instance.products) {
      final b = (p.brandName.isNotEmpty ? p.brandName : p.vendor).trim();
      if (b.isEmpty) continue;
      final key = b.toLowerCase();
      final prev = byKey[key];
      if (prev == null) {
        byKey[key] = (display: b, count: 1);
      } else {
        final prevIsUpper = prev.display == prev.display.toUpperCase();
        final currIsUpper = b == b.toUpperCase();
        final bestDisplay = (prevIsUpper && !currIsUpper) ? b : prev.display;
        byKey[key] = (display: bestDisplay, count: prev.count + 1);
      }
    }
    final brands = byKey.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final topBrands = brands.take(10).toList();
    if (topBrands.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          childrenPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          leading: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.verified_outlined,
              size: 15,
              color: Color(0xFFC81E1E),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  'Shop by Brands',
                  style: GoogleFonts.mukta(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${topBrands.length}',
                  style: GoogleFonts.mukta(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
          children: [
            Material(
              color: const Color(0xFFF8FAFC),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Column(
                  children: topBrands.map((brand) {
                    return InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SearchResultsView(
                              initialQuery: 'brand:${brand.display}',
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 3),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                brand.display,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.mukta(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '${brand.count}',
                              style: GoogleFonts.mukta(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 14,
                              color: Color(0xFFCBD5E1),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(
        top: topPadding > 0 ? topPadding + 6 : 14,
        bottom: 10,
        left: 14,
        right: 14,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFC81E1E), Color(0xFF991B1B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: SvgPicture.asset(
                        'assets/images/ebs_logo.svg',
                        height: 36,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Text(
                          'EBS Krishi Dukaan',
                          style: GoogleFonts.mukta(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC81E1E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TrText(
                      'Direct Farmer Store • Authentic Inputs',
                      style: GoogleFonts.mukta(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFEE2E2),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                ),
                tooltip: 'Close Menu',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // User Welcome & Status Badge
          AnimatedBuilder(
            animation: AuthController.instance,
            builder: (context, _) {
              final auth = AuthController.instance;
              if (auth.isLoggedIn) {
                final name = auth.currentUser?.name ?? auth.currentUser?.formattedPhone ?? 'Farmer';
                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmerProfileView()));
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_rounded, size: 14, color: Color(0xFFC81E1E)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TrText(
                                'Namaste, $name',
                                style: GoogleFonts.mukta(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              TrText(
                                'Verified Farmer • Tap for profile & orders',
                                style: GoogleFonts.mukta(
                                  color: const Color(0xFFFECACA),
                                  fontSize: 9,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Colors.white70),
                      ],
                    ),
                  ),
                );
              }

              return InkWell(
                onTap: () {
                  Navigator.pop(context);
                  showAuthModal(context);
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.login_rounded, size: 16, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Login / Register with Mobile',
                              style: GoogleFonts.mukta(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Get Kisan discounts & live order tracking',
                              style: GoogleFonts.mukta(
                                color: const Color(0xFFFECACA),
                                fontSize: 9,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'SIGN IN',
                          style: GoogleFonts.mukta(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildQuickActionItem(
              icon: Icons.local_shipping_outlined,
              label: LanguageController.instance.tr('my_orders'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView()));
              },
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: WishlistController.instance,
              builder: (context, _) {
                final count = WishlistController.instance.totalCount;
                return _buildQuickActionItem(
                  icon: Icons.favorite_border_rounded,
                  label: LanguageController.instance.tr('wishlist'),
                  badgeCount: count,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistView()));
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _buildQuickActionItem(
              icon: Icons.science_outlined,
              label: LanguageController.instance.tr('technical'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TechnicalSearchView()));
              },
            ),
          ),
          Expanded(
            child: _buildQuickActionItem(
              icon: Icons.person_outline_rounded,
              label: LanguageController.instance.tr('account'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmerProfileView()));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    int? badgeCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badgeCount != null && badgeCount > 0,
              label: Text(
                '$badgeCount',
                style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppColors.primaryCrimson,
              child: Icon(icon, size: 19, color: Color(0xFF991B1B)),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.mukta(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
