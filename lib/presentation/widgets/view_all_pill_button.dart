import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared crimson pill "View All" CTA matching the Shop by Crop section button.
class ViewAllPillButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool isMobile;
  final bool compact;

  const ViewAllPillButton({
    super.key,
    this.label = 'View All',
    required this.onTap,
    this.isMobile = false,
    this.compact = false,
  });

  @override
  State<ViewAllPillButton> createState() => _ViewAllPillButtonState();
}

class _ViewAllPillButtonState extends State<ViewAllPillButton> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _hoverRed = Color(0xFFB91C1C);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = widget.compact
        ? (widget.isMobile ? 14.0 : 18.0)
        : (widget.isMobile ? 22.0 : 26.0);
    final verticalPad = widget.compact
        ? (widget.isMobile ? 7.0 : 8.5)
        : (widget.isMobile ? 10.5 : 12.0);
    final fontSize = widget.compact
        ? (widget.isMobile ? 12.5 : 13.0)
        : (widget.isMobile ? 13.5 : 14.5);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (!widget.isMobile && e.kind == PointerDeviceKind.mouse) {
          setState(() => _isHovered = true);
        }
      },
      onExit: (_) {
        if (_isHovered) setState(() => _isHovered = false);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _isHovered ? -2 : 0, 0),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: verticalPad,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? _hoverRed : _brandRed,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: _brandRed.withValues(alpha: _isHovered ? 0.36 : 0.24),
                blurRadius: _isHovered ? 16 : 10,
                offset: Offset(0, _isHovered ? 6 : 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 7),
              AnimatedSlide(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                offset: _isHovered ? const Offset(0.18, 0) : Offset.zero,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: widget.compact ? 14.5 : 16.0,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
