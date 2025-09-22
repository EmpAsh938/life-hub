import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlobalPopupMenu extends StatelessWidget {
  final List<PopupMenuEntry<String>> items;
  final void Function(String) onSelected;
  final IconData icon;
  final String? tooltip;
  final Widget? child;
  final double? iconSize;

  const GlobalPopupMenu({
    super.key,
    required this.items,
    required this.onSelected,
    this.icon = Icons.more_vert,
    this.tooltip,
    this.child,
    this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (child != null) {
      final Widget nonNullChild = child!;
      return PopupMenuButton<String>(
        onSelected: onSelected,
        itemBuilder: (context) => items.map((item) {
          if (item is PopupMenuItem<String>) {
            return PopupMenuItem<String>(
              value: item.value,
              child: DefaultTextStyle(
                style: GoogleFonts.poppins(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                ),
                child: item.child ?? const SizedBox.shrink(),
              ),
            );
          }
          return item;
        }).toList(),
        tooltip: tooltip,
        color: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 10,
        shadowColor: theme.shadowColor.withOpacity(0.15),
        offset: const Offset(0, 36),
        child: nonNullChild,
      );
    }
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (context) => items.map((item) {
        if (item is PopupMenuItem<String>) {
          return PopupMenuItem<String>(
            value: item.value,
            child: DefaultTextStyle(
              style: GoogleFonts.poppins(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
              child: item.child ?? const SizedBox.shrink(),
            ),
          );
        }
        return item;
      }).toList(),
      tooltip: tooltip,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      shadowColor: theme.shadowColor.withOpacity(0.15),
      offset: const Offset(0, 36),
      icon: Icon(icon, size: iconSize, color: theme.colorScheme.onSurface),
    );
  }
}
