import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme/app_theme.dart';
import 'listing_icons.dart';

/// Keeping these controls on Home preserves the search and location context.
class CategoryFilters extends StatefulWidget {
  final BaantLoState appState;
  const CategoryFilters({super.key, required this.appState});

  @override
  State<CategoryFilters> createState() => _CategoryFiltersState();
}

class _CategoryFiltersState extends State<CategoryFilters> {
  static const choices = [
    ('', 'All'),
    ('cars', 'Cars'),
    ('tools', 'Tools'),
    ('audio', 'Audio'),
    ('devices', 'Devices'),
    ('camping', 'Camping'),
    ('ladders', 'Home tools'),
  ];
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final selected = state.screen == AppScreen.category
        ? state.selectedCategoryId
        : '';
    final activeIndex = choices.indexWhere((c) => c.$1 == selected);
    Widget chip(int i) {
      final (id, label) = choices[i];
      final icon = id.isEmpty ? null : categoryIconFor(id);
      final active = id == selected;
      final color = active ? AppColors.surface : AppColors.primary;
      return Expanded(
        flex: i == 0 ? 7 : 10,
        child: Semantics(
          selected: active,
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () {
              FocusScope.of(context).unfocus();
              if (id.isEmpty) {
                state.navigateTab(AppTab.home);
              } else {
                state.openCategory(id);
              }
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 3),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: active ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: color, size: 16),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < 3; i++) chip(i),
            chip(!expanded && activeIndex >= 4 ? activeIndex : 3),
            IconButton(
              tooltip: expanded ? 'Fewer categories' : 'More categories',
              constraints: const BoxConstraints.tightFor(width: 40, height: 44),
              icon: Icon(
                expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              color: AppColors.primary,
              onPressed: () => setState(() => expanded = !expanded),
            ),
          ],
        ),
        if (expanded)
          Row(children: [for (int i = 4; i < choices.length; i++) chip(i)]),
      ],
    );
  }
}
