import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/dynamic_translation_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/order_models.dart';
import '../../widgets/app_product_image.dart';

/// Semantic status pill shared across My Orders and Order Detail.
class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  final bool compact;

  const OrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: compact ? 13 : 15, color: status.color),
          const SizedBox(width: 5),
          TrText(
            status.displayName,
            style: GoogleFonts.mukta(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
              color: status.color,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact payment mode badge (Prepaid vs COD).
class OrderPaymentBadge extends StatelessWidget {
  final OrderModel order;

  const OrderPaymentBadge({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isCod = order.isCod;
    final bg = isCod ? const Color(0xFFFFF7ED) : const Color(0xFFF0FDF4);
    final fg = isCod ? const Color(0xFFC2410C) : const Color(0xFF15803D);
    final border = isCod ? const Color(0xFFFED7AA) : const Color(0xFFBBF7D0);
    final label = isCod ? 'COD' : (order.isPaid ? 'Paid Online' : 'Prepaid');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: TrText(
        label,
        style: GoogleFonts.mukta(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
          height: 1.2,
        ),
      ),
    );
  }
}

/// Real product photo thumbnail with optional `+N` extra items badge.
class OrderProductThumbnail extends StatelessWidget {
  final String imageUrl;
  final double size;
  final int extraCount;

  const OrderProductThumbnail({
    super.key,
    required this.imageUrl,
    this.size = 68,
    this.extraCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.trim().isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.all(4),
                    child: AppProductImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      width: size - 8,
                      height: size - 8,
                    ),
                  )
                : const Center(
                    child: Icon(
                      Icons.eco_outlined,
                      size: 26,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
          ),
          if (extraCount > 0)
            Positioned(
              right: -5,
              bottom: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryDarkGreen,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  '+$extraCount',
                  style: GoogleFonts.mukta(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opens the live Shiprocket tracking page in a new browser tab.
Future<void> launchShiprocketTracking(BuildContext context, OrderModel order) async {
  final url = order.effectiveTrackingUrl;
  if (url.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TrText(
          'Tracking link will appear automatically once your shipment is handed to the courier.',
          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF334155),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  final uri = Uri.tryParse(url);
  if (uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else if (context.mounted) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tracking link copied to clipboard: $url',
          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.primaryCrimson,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Shared Tax Invoice modal for both My Orders and Order Detail screens.
void showOrderInvoiceDialog(BuildContext context, OrderModel order) {
  final isMobile = MediaQuery.sizeOf(context).width < 600;

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 18 : 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primaryCrimson,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Icon(Icons.eco_rounded, color: Colors.white, size: 17),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'EBS Krishi Dukaan',
                              style: GoogleFonts.mukta(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryCrimson,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        TrText(
                          'Tax Invoice & Order Summary',
                          style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              const SizedBox(height: 14),

              // Order Meta
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _invoiceMetaRow('Invoice No:', 'INV-${order.id}', bold: true),
                    const SizedBox(height: 4),
                    _invoiceMetaRow('Placed On:', order.formattedPlacedDateTime),
                    const SizedBox(height: 4),
                    _invoiceMetaRow('Seller:', order.sellerName),
                    const SizedBox(height: 4),
                    _invoiceMetaRow('Payment Mode:', order.isCod ? 'Cash on Delivery (COD)' : order.paymentMethod),
                    if (order.hasAwb) ...[
                      const SizedBox(height: 4),
                      _invoiceMetaRow('Courier / AWB:', '${order.courierName} • ${order.awbNumber}'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Delivery Address
              TrText(
                'Deliver To',
                style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
              ),
              const SizedBox(height: 3),
              Text(
                order.recipientName,
                style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              if (order.recipientPhone.isNotEmpty)
                Text(
                  order.recipientPhone,
                  style: GoogleFonts.mukta(fontSize: 12, color: AppColors.primaryDarkGreen, fontWeight: FontWeight.w600),
                ),
              Text(
                order.deliveryAddress,
                style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 16),

              // Items Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: TrText('Item', style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      flex: 2,
                      child: TrText('Qty', textAlign: TextAlign.center, style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      flex: 3,
                      child: TrText('Total', textAlign: TextAlign.right, style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              ...order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.product.title, style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600)),
                              Text('Pack: ${item.variant.label} • ₹${item.unitPrice.toStringAsFixed(0)}/unit',
                                  style: GoogleFonts.mukta(fontSize: 10.5, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('${item.quantity}', textAlign: TextAlign.center, style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text('₹${item.totalPrice.toStringAsFixed(0)}',
                              textAlign: TextAlign.right, style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  )),

              const SizedBox(height: 8),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              const SizedBox(height: 10),

              _invoiceTotalRow('Item Subtotal', '₹${order.subtotal.toStringAsFixed(0)}'),
              if (order.discount > 0) ...[
                const SizedBox(height: 4),
                _invoiceTotalRow('Discount / Savings', '-₹${order.discount.toStringAsFixed(0)}', valueColor: AppColors.primaryCrimson),
              ],
              const SizedBox(height: 4),
              _invoiceTotalRow(
                'Delivery Charges',
                order.shippingFee > 0 ? '₹${order.shippingFee.toStringAsFixed(0)}' : 'FREE',
                valueColor: order.shippingFee > 0 ? AppColors.textPrimary : AppColors.primaryCrimson,
              ),
              if (order.taxAmount > 0) ...[
                const SizedBox(height: 4),
                _invoiceTotalRow('GST Included', '₹${order.taxAmount.toStringAsFixed(0)}'),
              ],
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFCBD5E1), height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TrText('Grand Total', style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text(
                    '₹${order.totalAmount.toStringAsFixed(0)}',
                    style: GoogleFonts.mukta(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.primaryCrimson),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(
                          text: 'EBS Invoice INV-${order.id} | Total: ₹${order.totalAmount.toStringAsFixed(0)}',
                        ));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: TrText('Invoice details copied!', style: GoogleFonts.mukta(fontSize: 12.5)),
                            backgroundColor: AppColors.primaryCrimson,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: TrText('Copy Summary', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryCrimson,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: TrText('Done', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _invoiceMetaRow(String label, String value, {bool bold = false}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      TrText(label, style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted)),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: GoogleFonts.mukta(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}

Widget _invoiceTotalRow(String label, String value, {Color? valueColor}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      TrText(label, style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textSecondary)),
      Text(
        value,
        style: GoogleFonts.mukta(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: valueColor ?? AppColors.textPrimary,
        ),
      ),
    ],
  );
}

/// Shared Help & Support bottom sheet with pre-filled WhatsApp message & Helpline.
void showOrderHelpSheet(BuildContext context, OrderModel order) {
  final cleanDigits = AppConstants.helplineNumber.replaceAll(RegExp(r'[^0-9]'), '');
  final waMessage = Uri.encodeComponent(
    'Hello EBS Krishi Dukaan Support, I need help with Order #${order.id}'
    '${order.hasAwb ? ' (AWB: ${order.awbNumber})' : ''}.',
  );

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TrText(
            'Need Help with #${order.id}?',
            style: GoogleFonts.mukta(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          TrText(
            'Our Krishi Support team can help with dispatch updates, address corrections, or crop usage queries.',
            style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _helpActionTile(
            icon: Icons.chat_rounded,
            iconBg: const Color(0xFFDCFCE7),
            iconColor: const Color(0xFF15803D),
            title: 'WhatsApp Support',
            subtitle: 'Chat with Order #${order.id} pre-filled',
            buttonLabel: 'Open Chat',
            onTap: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse('https://wa.me/$cleanDigits?text=$waMessage');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
          const SizedBox(height: 10),
          _helpActionTile(
            icon: Icons.support_agent_rounded,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
            title: 'Call Farmer Helpline',
            subtitle: '${AppConstants.helplineNumber} • 9 AM – 7 PM',
            buttonLabel: 'Call Now',
            onTap: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse('tel:${AppConstants.helplineNumber}');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              }
            },
          ),
        ],
      ),
    ),
  );
}

Widget _helpActionTile({
  required IconData icon,
  required Color iconBg,
  required Color iconColor,
  required String title,
  required String subtitle,
  required String buttonLabel,
  required VoidCallback onTap,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(title, style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TrText(subtitle, style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: iconColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: TrText(buttonLabel, style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}
