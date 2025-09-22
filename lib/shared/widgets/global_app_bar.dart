import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifehub/features/habits/habits_screen.dart';
import 'package:lifehub/shared/widgets/global_popup_menu.dart';

class GlobalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final bool centerTitle;
  final Widget? titleWidget;
  final bool showNavigationMenu;
  final List<NavigationMenuItem>? navigationItems;
  final Function(String)? onNavigationItemSelected;
  final bool showFilterMenu;
  final List<FilterMenuItem>? filterItems;
  final String? selectedFilter;
  final Function(String)? onFilterChanged;

  const GlobalAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.centerTitle = true,
    this.titleWidget,
    this.showNavigationMenu = false,
    this.navigationItems,
    this.onNavigationItemSelected,
    this.showFilterMenu = false,
    this.filterItems,
    this.selectedFilter,
    this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final List<Widget> appBarActions = [];

    // Add filter menu if enabled
    if (showFilterMenu && filterItems != null && filterItems!.isNotEmpty) {
      appBarActions.add(
        GlobalPopupMenu(
          onSelected: onFilterChanged!,
          items: filterItems!
              .map(
                (item) => PopupMenuItem(
                  value: item.value,
                  child: Row(
                    children: [
                      if (selectedFilter == item.value)
                        const Icon(Icons.check, size: 16),
                      const SizedBox(width: 8),
                      Text(item.label),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  filterItems!
                      .firstWhere(
                        (item) => item.value == selectedFilter,
                        orElse: () => filterItems!.first,
                      )
                      .label,
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      );
    }

    // Add navigation menu if enabled
    if (showNavigationMenu &&
        navigationItems != null &&
        navigationItems!.isNotEmpty) {
      appBarActions.add(
        GlobalPopupMenu(
          onSelected: onNavigationItemSelected!,
          items: navigationItems!
              .map(
                (item) => PopupMenuItem(
                  value: item.value,
                  child: Row(
                    children: [
                      Icon(item.icon, size: 20),
                      const SizedBox(width: 12),
                      Text(item.label),
                    ],
                  ),
                ),
              )
              .toList(),
          child: const Padding(
            padding: EdgeInsets.all(8.0),
            child: Icon(Icons.more_vert),
          ),
        ),
      );
    }

    // Add custom actions
    if (actions != null) {
      appBarActions.addAll(actions!);
    }

    return AppBar(
      title:
          titleWidget ??
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: foregroundColor ?? theme.colorScheme.onSurface,
            ),
          ),
      actions: appBarActions,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      foregroundColor: foregroundColor ?? theme.colorScheme.onSurface,
      elevation: elevation,
      centerTitle: centerTitle,
      iconTheme: IconThemeData(
        color: foregroundColor ?? theme.colorScheme.onSurface,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class NavigationMenuItem {
  final String value;
  final String label;
  final IconData icon;

  const NavigationMenuItem({
    required this.value,
    required this.label,
    required this.icon,
  });
}

class FilterMenuItem {
  final String value;
  final String label;

  const FilterMenuItem({required this.value, required this.label});
}
