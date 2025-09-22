import 'package:flutter/material.dart';

class CustomFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? selectedColor;
  final Color? backgroundColor;

  const CustomFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected
              ? (isDark ? Colors.white : Colors.white)
              : (isDark ? Colors.white : Colors.black87),
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      selected: selected,
      onSelected: (value) => onSelected(),
      backgroundColor:
          backgroundColor ??
          (isDark ? Colors.grey.shade800 : Colors.grey.shade100),
      selectedColor: selectedColor ?? theme.colorScheme.primary,
      checkmarkColor: isDark ? Colors.white : Colors.white,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : (isDark ? Colors.grey.shade600 : Colors.grey.shade300),
        width: selected ? 2 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: selected ? 2 : 0,
      shadowColor: Colors.black.withOpacity(0.2),
    );
  }
}
