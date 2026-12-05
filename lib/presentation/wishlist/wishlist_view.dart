import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/wishlist_state.dart';
import '../cart/cart_view.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/product_card.dart';
import '../shell/main_shell_view.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';
import '../product_detail/product_detail_view.dart';

/// Screen displaying farmer's saved / liked wishlist products with quick add-to-cart.
class WishlistView extends StatefulWidget {
  final bool embeddedInShell;

  const WishlistView({super.key, this.embeddedInShell = false});

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    if (!widget.embeddedInShell) {
      WebUrlHelper.pushRoute('/wishlist');
    }
  }

  @override
  void dispose() {
    if (!widget.embeddedInShell) {
      WebUrlHelper.popRoute('/wishlist');
    }
    super.dispose();
  }

  void _confirmClearWishlist() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: AppColors.primaryCrimson, size: 24),
            const SizedBox(width: 8),
            TrText(
              'Clear Wishlist?',
              style: GoogleFonts.mukta(fontWeight: FontWeight.w700, fontSize: 17),
            ),
          ],
        ),
        content: TrText(
          'Are you sure you want to remove all saved products from your wishlist?',
          style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: TrText(
              'Cancel',
              style: GoogleFonts.mukta(color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              WishlistController.instance.clear();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: TrText('Wishlist cleared', style: GoogleFonts.mukta()),
                  backgroundColor: AppColors.primaryDarkCrimson,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryCrimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: TrText('Clear All', style: GoogleFonts.mukta(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _openCart() {
    final isMobile = MediaQuery.sizeOf(context).width < 768;
    if (isMobile) {
      if (widget.embeddedInShell) {
        MainShellController.instance.selectTab(1);
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartView()),
        );
      }
    } else {
      _scaffoldKey.currentState?.openEndDrawer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF9FAFB),
      endDrawer: const QuickCartDrawer(),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top information strip
            const TopInfoBar(),

            // Main navigation header
            MainNavHeader(
              onCartTap: _openCart,
            ),

            // Main content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1680),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: AnimatedBuilder(
                    animation: WishlistController.instance,
                    builder: (context, _) {
                      final wishlist = WishlistController.instance;
                      final items = wishlist.items;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Breadcrumb row
                          _buildBreadcrumbs(context),
                          const SizedBox(height: 16),

                          // Header row: Title + Item Count + Actions
                          _buildHeaderRow(context, items.length),
                          const SizedBox(height: 20),

                          // Content: Empty State vs Products Grid
                          if (items.isEmpty)
                            _buildEmptyState(context)
                          else
                            _buildWishlistGrid(context, items),

                          const SizedBox(height: 48),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),

            // Storefront footer
            const WebFooter(),
          ],
        ),
      ),
    );
  }

  void _goHome(BuildContext context) {
    if (widget.embeddedInShell) {
      MainShellController.instance.selectTab(0);
    } else {
      Navigator.pop(context);
    }
  }

  Widget _buildBreadcrumbs(BuildContext context) {
    final hideBack = widget.embeddedInShell;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (!hideBack) ...[
            InkWell(
              onTap: () => Navigator.pop(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 16, color: AppColors.primaryCrimson),
                  const SizedBox(width: 4),
                  Text(
                    LanguageController.instance.tr('back'),
                    style: GoogleFonts.mukta(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 8),
          ],
          InkWell(
            onTap: () => _goHome(context),
            child: Text(
              LanguageController.instance.tr('nav_home'),
              style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          TrText(
            'My Wishlist',
            style: GoogleFonts.mukta(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context, int count) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        final titleWidget = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.softRose,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: AppColors.primaryCrimson,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TrText(
                    'My Wishlist',
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 18 : 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  TrText(
                    count == 1 ? '1 product saved' : '$count products saved',
                    style: GoogleFonts.mukta(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        );

        final clearButton = count > 0
            ? OutlinedButton.icon(
                onPressed: _confirmClearWishlist,
                icon: const Icon(Icons.delete_outline_rounded, size: 14),
                label: TrText(
                  isMobile ? 'Clear' : 'Clear Wishlist',
                  style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryCrimson,
                  side: const BorderSide(color: AppColors.primaryCrimson, width: 1.1),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              )
            : const SizedBox.shrink();

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(child: titleWidget),
            if (count > 0) clearButton,
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: const BoxDecoration(
                color: AppColors.softRose,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border_rounded,
                size: 48,
                color: AppColors.primaryCrimson,
              ),
            ),
            const SizedBox(height: 20),
            TrText(
              'Your Wishlist is Empty',
              style: GoogleFonts.mukta(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: TrText(
                'Explore top-performing seeds, crop protection, fertilizers, and farm equipment. Tap the heart icon on any product to save it here for fast access and reordering.',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _goHome(context),
              icon: const Icon(Icons.storefront_rounded, size: 18),
              label: TrText(
                'Explore Store',
                style: GoogleFonts.mukta(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryCrimson,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistGrid(BuildContext context, List<ProductItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        int crossAxisCount = 5;
        double childAspectRatio = 0.65;
        double spacing = 14;
        if (width < 600) {
          crossAxisCount = 2;
          childAspectRatio = 0.58;
          spacing = 10;
        } else if (width < 850) {
          crossAxisCount = 3;
          childAspectRatio = 0.62;
          spacing = 12;
        } else if (width < 1180) {
          crossAxisCount = 4;
          childAspectRatio = 0.64;
          spacing = 14;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: childAspectRatio,
          ),
          itemBuilder: (context, index) {
            final product = items[index];
            return ProductCard(
              product: product,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailView(product: product),
                  ),
                );
              },
              onAddToCart: (p, v) {
                CartToast.show(
                  context,
                  message: 'Added ${p.title} (${v.label}) to cart!',
                  onViewCart: _openCart,
                );
              },
              onBuyNow: (_, _) => _openCart(),
            );
          },
        );
      },
    );
  }
}

