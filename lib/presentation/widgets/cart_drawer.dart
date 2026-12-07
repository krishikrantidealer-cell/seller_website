import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/payment/fastrr_checkout_gateway.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../orders/my_orders_view.dart';
import 'app_product_image.dart';

class QuickCartDrawer extends StatelessWidget {
  final VoidCallback? onClose;
  final VoidCallback? onCheckout;

  const QuickCartDrawer({
    super.key,
    this.onClose,
    this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CartController.instance,
      builder: (context, _) {
        final cart = CartController.instance;

        final screenWidth = MediaQuery.sizeOf(context).width;

        return Container(
          width: screenWidth < 500 ? screenWidth * 0.92 : 440,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 24,
                offset: Offset(-4, 0),
              ),
            ],
          ),
          child: Column(
            children: [
              // Header
              _buildHeader(context, cart),

              // Free shipping progress bar
              _buildFreeShippingBar(cart),

              // Cart Items List
              Expanded(
                child: cart.isEmpty
                    ? _buildEmptyState(context)
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        itemCount: cart.items.length,
                        separatorBuilder: (context, index) => const Divider(
                          color: AppColors.border,
                          height: 24,
                        ),
                        itemBuilder: (context, index) {
                          final item = cart.items[index];
                          return _buildCartRow(item, cart);
                        },
                      ),
              ),

              // Footer / Bill Summary
              if (!cart.isEmpty) _buildSummaryFooter(context, cart),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, CartController cart) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_bag_outlined, color: AppColors.primaryCrimson, size: 22),
              const SizedBox(width: 10),
              TrText(
                'My Cart',
                style: GoogleFonts.mukta(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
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
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
            onPressed: onClose ?? () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeShippingBar(CartController cart) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: cart.hasFreeShipping ? AppColors.softRose : AppColors.softRose,
      ),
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
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cart.hasFreeShipping
                        ? AppColors.primaryDarkCrimson
                        : AppColors.primaryCrimson,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartRow(CartItem item, CartController cart) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Thumbnail
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.warmBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: AppProductImage(
            imageUrl: item.product.imageUrl,
            fallbackUrls: item.product.imageUrls,
            fit: BoxFit.contain,
            fallbackIcon: Icons.eco_rounded,
            fallbackIconSize: 28,
          ),
        ),
        const SizedBox(width: 14),

        // Product details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product.title,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.warmBackground,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      item.variant.label,
                      style: GoogleFonts.mukta(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Unit pricing
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '₹${item.totalRate.toStringAsFixed(0)}',
                        style: GoogleFonts.mukta(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryCrimson,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (item.totalMrp > item.totalRate)
                        Text(
                          '₹${item.totalMrp.toStringAsFixed(0)}',
                          style: GoogleFonts.mukta(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),

                  // Quantity Stepper
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => cart.decrement(item.key),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '${item.quantity}',
                            style: GoogleFonts.mukta(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => cart.increment(item.key),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                size: 56,
                color: AppColors.primaryCrimson,
              ),
            ),
            const SizedBox(height: 16),
            TrText(
              'Your Cart is Empty',
              style: GoogleFonts.mukta(
                fontSize: 18,
                fontWeight: FontWeight.w700,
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
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onClose ?? () => Navigator.of(context).maybePop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryCrimson,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: TrText(
                'Explore Products',
                style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryFooter(BuildContext context, CartController cart) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          // Savings pill
          if (cart.totalSavings > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softRose,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_rounded, size: 14, color: AppColors.primaryCrimson),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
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

          // Total line
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Payable',
                    style: GoogleFonts.mukta(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${cart.subtotal.toStringAsFixed(0)}',
                    style: GoogleFonts.mukta(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (onCheckout != null) {
                        onCheckout!();
                        return;
                      }
                      Navigator.of(context).maybePop();
                      final cart = CartController.instance;
                      if (cart.isEmpty) return;

                      final items = cart.items.map((item) => {
                        'id': item.product.id,
                        'variantId': item.variant.id,
                        'name': item.product.title,
                        'variant': item.variant.label,
                        'price': item.variant.displayRate,
                        'quantity': item.quantity,
                      }).toList();

                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      final user = AuthController.instance.currentUser;
                      final result = await FastrrCheckoutGateway.instance.openCheckout(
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
                          navigator.push(
                            MaterialPageRoute(builder: (_) => const MyOrdersView()),
                          );
                        } else {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Order placed successfully! Log in with your phone number to view it in My Orders.'),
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
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryCrimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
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
