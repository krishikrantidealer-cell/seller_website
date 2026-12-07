import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/payment/fastrr_checkout_gateway.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../orders/my_orders_view.dart';
import '../product_detail/product_detail_view.dart';
import '../shell/main_shell_view.dart';
import '../widgets/app_product_image.dart';

/// Full-page Shopping Cart screen (used on mobile bottom nav and direct Cart navigation).
class CartView extends StatelessWidget {
  final bool embeddedInShell;

  const CartView({super.key, this.embeddedInShell = false});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 768;

    return AnimatedBuilder(
      animation: Listenable.merge([
        CartController.instance,
        LanguageController.instance,
      ]),
      builder: (context, _) {
        final cart = CartController.instance;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 1,
            surfaceTintColor: Colors.white,
            automaticallyImplyLeading: false,
            leading: embeddedInShell
                ? null
                : IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
            titleSpacing: embeddedInShell ? 16 : 0,
            title: Row(
              children: [
                const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primaryCrimson,
                  size: 20,
                ),
                const SizedBox(width: 8),
                TrText(
                  'My Cart',
                  style: GoogleFonts.mukta(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softRose,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TrText(
                    '${cart.totalCount} items',
                    style: GoogleFonts.mukta(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              if (!cart.isEmpty)
                TextButton(
                  onPressed: () => cart.clear(),
                  child: TrText(
                    'Clear',
                    style: GoogleFonts.mukta(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.border),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  _buildFreeShippingBar(cart),
                  Expanded(
                    child: cart.isEmpty
                        ? _buildEmptyState(context)
                        : ListView.separated(
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 20,
                              vertical: 14,
                            ),
                            itemCount: cart.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) => _buildCartCard(
                              context,
                              cart.items[index],
                              cart,
                              isMobile,
                            ),
                          ),
                  ),
                  if (!cart.isEmpty) _buildSummaryFooter(context, cart, isMobile),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFreeShippingBar(CartController cart) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: cart.hasFreeShipping ? AppColors.softRose : AppColors.softRose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                cart.hasFreeShipping
                    ? Icons.check_circle_rounded
                    : Icons.local_shipping_outlined,
                size: 16,
                color: cart.hasFreeShipping
                    ? AppColors.primaryCrimson
                    : AppColors.primaryCrimson,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TrText(
                  cart.hasFreeShipping
                      ? 'Congratulations! You unlocked FREE Pan-India Shipping'
                      : 'Add ₹${cart.amountNeededForFreeShipping.toStringAsFixed(0)} more for FREE Delivery',
                  style: GoogleFonts.mukta(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cart.hasFreeShipping
                        ? AppColors.primaryDarkCrimson
                        : AppColors.primaryCrimson,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: cart.freeShippingProgress,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(
                cart.hasFreeShipping
                    ? AppColors.primaryCrimson
                    : AppColors.primaryCrimson,
              ),
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartCard(
    BuildContext context,
    CartItem item,
    CartController cart,
    bool isMobile,
  ) {
    final discount = item.variant.discountPercent;
    final savings = item.totalMrp - item.totalRate;
    final eyebrow = item.product.vendor.isNotEmpty
        ? item.product.vendor
        : item.product.category;

    void openProduct() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailView(product: item.product),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: openProduct,
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                Container(
                  width: isMobile ? 84 : 96,
                  height: isMobile ? 84 : 96,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFF5F5), Color(0xFFFDE8E8)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF5D0D0)),
                  ),
                  child: AppProductImage(
                    imageUrl: item.product.imageUrl,
                    fallbackUrls: item.product.imageUrls,
                    fit: BoxFit.contain,
                    fallbackIcon: Icons.eco_rounded,
                    fallbackIconSize: 28,
                  ),
                ),
                if (discount > 0)
                  Positioned(
                    top: 5,
                    left: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryCrimson,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$discount% OFF',
                        style: GoogleFonts.mukta(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => cart.removeItem(item.key),
                      borderRadius: BorderRadius.circular(16),
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: openProduct,
                  child: Text(
                    item.product.title,
                    style: GoogleFonts.mukta(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmBackground,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        item.variant.label,
                        style: GoogleFonts.mukta(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '₹${item.variant.displayRate.toStringAsFixed(0)} / pack',
                      style: GoogleFonts.mukta(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '₹${item.totalRate.toStringAsFixed(0)}',
                            style: GoogleFonts.mukta(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryCrimson,
                              height: 1.1,
                            ),
                          ),
                          if (item.totalMrp > item.totalRate)
                            Text(
                              '₹${item.totalMrp.toStringAsFixed(0)}',
                              style: GoogleFonts.mukta(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          if (savings > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softRose,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Save ₹${savings.toStringAsFixed(0)}',
                                style: GoogleFonts.mukta(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDarkCrimson,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () => cart.decrement(item.key),
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              child: Icon(
                                item.quantity == 1
                                    ? Icons.delete_outline_rounded
                                    : Icons.remove_rounded,
                                size: 16,
                                color: item.quantity == 1
                                    ? AppColors.primaryCrimson
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${item.quantity}',
                              style: GoogleFonts.mukta(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => cart.increment(item.key),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(20),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              child: Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: AppColors.primaryCrimson,
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.softRose,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 52,
                color: AppColors.primaryCrimson,
              ),
            ),
            const SizedBox(height: 16),
            TrText(
              'Your Cart is Empty',
              style: GoogleFonts.mukta(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TrText(
              'Explore our certified agricultural nutrition and bio-products to start shopping.',
              textAlign: TextAlign.center,
              style: GoogleFonts.mukta(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                if (embeddedInShell) {
                  MainShellController.instance.selectTab(0);
                } else {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryCrimson,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: TrText(
                'Explore Products',
                style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryFooter(
    BuildContext context,
    CartController cart,
    bool isMobile,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 14 : 20,
        isMobile ? 12 : 16,
        isMobile ? 68 : 20,
        isMobile ? 12 : 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (cart.totalSavings > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.softRose,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.primaryCrimson.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_offer_rounded,
                    size: 14,
                    color: AppColors.primaryCrimson,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TrText(
                      'You are saving ₹${cart.totalSavings.toStringAsFixed(0)} on this order!',
                      style: GoogleFonts.mukta(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkCrimson,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Payable',
                    style: GoogleFonts.mukta(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${cart.subtotal.toStringAsFixed(0)}',
                    style: GoogleFonts.mukta(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryCrimson,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (cart.isEmpty) return;
                    final items = cart.items
                        .map((item) => {
                              'id': item.product.id,
                              'variantId': item.variant.id,
                              'name': item.product.title,
                              'variant': item.variant.label,
                              'price': item.variant.displayRate,
                              'quantity': item.quantity,
                            })
                        .toList();

                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final user = AuthController.instance.currentUser;
                    final result = await FastrrCheckoutGateway.instance
                        .openCheckout(
                      storeKey: '12910235',
                      items: items,
                      totalAmount: cart.subtotal,
                      customerPhone: user?.phoneNumber,
                      customerName: user?.name,
                    );

                    if (!navigator.mounted) return;
                    if (result.success) {
                      cart.clear();
                      if (AuthController.instance.isLoggedIn) {
                        navigator.pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const MyOrdersView(),
                          ),
                        );
                      } else {
                        navigator.popUntil((r) => r.isFirst);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Order placed successfully! Log in with your phone number to view it in My Orders.',
                            ),
                            backgroundColor: AppColors.primaryCrimson,
                          ),
                        );
                      }
                    } else if (result.errorMessage != null &&
                        result.errorMessage!.isNotEmpty &&
                        result.errorMessage != 'Checkout dismissed') {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(result.errorMessage!),
                          backgroundColor: const Color(0xFFB91C1C),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.lock_rounded, size: 16),
                  label: Text(
                    'PROCEED TO BUY',
                    style: GoogleFonts.mukta(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryCrimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
