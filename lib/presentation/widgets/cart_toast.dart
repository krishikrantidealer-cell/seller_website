import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

/// Displays a floating green cart confirmation toast that always auto-dismisses
/// after [duration] (unlike `SnackBarAction`, which pins SnackBars on web when
/// semantics/focus is active).
class CartToast {
  static int _token = 0;

  static void show(
    BuildContext context, {
    required String message,
    required VoidCallback onViewCart,
    Duration duration = const Duration(milliseconds: 2400),
    EdgeInsetsGeometry margin = const EdgeInsets.fromLTRB(16, 0, 84, 16),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final currentToken = ++_token;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryCrimson,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: margin,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onViewCart();
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'VIEW CART',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            InkWell(
              onTap: () => messenger.hideCurrentSnackBar(),
              borderRadius: BorderRadius.circular(999),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );

    // Belt-and-suspenders timer so web accessibility mode never keeps it pinned.
    Future.delayed(duration + const Duration(milliseconds: 150), () {
      if (currentToken == _token) {
        messenger.hideCurrentSnackBar();
      }
    });
  }
}
