import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/item_card.dart';

class CategoryScreen extends StatelessWidget {
  final BaantLoState appState;

  const CategoryScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final category = appState.getCategoryMeta(appState.selectedCategoryId);
    final items = appState.sortedCategoryItems;

    return Column(
      children: [
        // Sticky Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: appState.goBack,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${category.emoji} ${category.name}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          '${items.length} rental ${items.length == 1 ? 'ad' : 'ads'} in Islamabad',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryOpacity(0.60),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _SortChip(
                      label: 'Nearest',
                      selected: appState.categorySort == CategorySort.nearest,
                      onTap: () => appState.setCategorySort(CategorySort.nearest),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Lowest Price',
                      selected: appState.categorySort == CategorySort.lowest,
                      onTap: () => appState.setCategorySort(CategorySort.lowest),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Top Rated',
                      selected: appState.categorySort == CategorySort.top,
                      onTap: () => appState.setCategorySort(CategorySort.top),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Item List
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              if (items.isEmpty)
                const EmptyItemsCard()
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RentalItemCard(
                      item: item,
                      category: category,
                      onTap: () => appState.openItemDetail(
                        item.id,
                        fromScreen: AppScreen.category,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondary : AppColors.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.secondary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }
}
