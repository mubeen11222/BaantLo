import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/category_filters.dart';
import '../widgets/item_card.dart';
import '../widgets/load_error.dart';
import '../widgets/location_picker.dart';
import '../widgets/margalla_skyline.dart';

class HomeScreen extends StatefulWidget {
  final BaantLoState appState;
  final VoidCallback onListItemTap;

  const HomeScreen({
    super.key,
    required this.appState,
    required this.onListItemTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _search = TextEditingController(text: widget.appState.searchQuery);
  final _scroll = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_search.text != widget.appState.searchQuery) {
      _search.text = widget.appState.searchQuery;
    }
  }

  Future<void> _pickArea() async {
    FocusScope.of(context).unfocus();
    final area = await showLocationPickerSheet(
      context,
      currentLocation: widget.appState.selectedLocationFilter,
      includeAllOption: true,
    );
    if (mounted && area != null) widget.appState.setLocationFilter(area);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final category = state.screen == AppScreen.category;
    final results = category
        ? state.sortedCategoryItems
        : state.filteredHomeItems;
    final hasQuery = state.searchQuery.trim().isNotEmpty;
    final heading = hasQuery
        ? 'Search results'
        : category
        ? state.getCategoryMeta(state.selectedCategoryId).name
        : 'Near you';
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inset = width < 360 ? 12.0 : 20.0;
        final columns = width < 310 || textScale > 1.4 ? 1 : 2;
        final cardWidth = (width - inset * 2 - (columns - 1) * 14) / columns;
        final photoHeight = (cardWidth * .93).clamp(116.0, 210.0);
        return RefreshIndicator(
          onRefresh: state.loadItems,
          child: CustomScrollView(
            key: const PageStorageKey('marketplace'),
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: _HomeHeader(
                  controller: _search,
                  appState: state,
                  inset: inset,
                  onArea: _pickArea,
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset - 3, 12, inset - 3, 0),
                sliver: SliverToBoxAdapter(
                  child: CategoryFilters(appState: state),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 10, inset, 6),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          heading,
                          style: const TextStyle(
                            fontSize: 21,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _SortPicker(state: state),
                    ],
                  ),
                ),
              ),
              if (state.isLoadingItems && results.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (state.itemsError != null)
                SliverToBoxAdapter(
                  child: LoadError(
                    subject: 'nearby rentals',
                    retry: state.loadItems,
                  ),
                )
              else if (results.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  sliver: const SliverToBoxAdapter(child: EmptyItemsCard()),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 18,
                      mainAxisExtent: photoHeight + 24 + 57 * textScale,
                    ),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      return RentalItemCard(
                        item: item,
                        distanceKm: state.distanceKm(item),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          state.openItemDetail(
                            item.id,
                            fromScreen: category
                                ? AppScreen.category
                                : AppScreen.home,
                          );
                        },
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () => state.navigateTab(AppTab.map),
                        child: const Text('See on Map'),
                      ),
                      TextButton(
                        onPressed: widget.onListItemTap,
                        child: const Text('Earn from idle items →'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final TextEditingController controller;
  final BaantLoState appState;
  final double inset;
  final VoidCallback onArea;
  const _HomeHeader({
    required this.controller,
    required this.appState,
    required this.inset,
    required this.onArea,
  });

  @override
  Widget build(BuildContext context) {
    final area = appState.selectedLocationFilter;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final height = (w * .47).clamp(172.0, 211.0);
        return Stack(
          children: [
            Container(
              height: height,
              width: double.infinity,
              color: AppColors.primary,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: w * .4,
                    child: const MargallaSkyline(),
                  ),
                  Positioned(
                    top: 10,
                    left: inset,
                    right: inset,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text.rich(
                                TextSpan(
                                  text: 'Baant',
                                  children: [
                                    TextSpan(
                                      text: 'Lo',
                                      style: TextStyle(color: AppColors.accent),
                                    ),
                                  ],
                                ),
                                style: TextStyle(
                                  color: AppColors.cream,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          flex: 1,
                          child: InkWell(
                            onTap: onArea,
                            borderRadius: BorderRadius.circular(22),
                            child: SizedBox(
                              height: 44,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 17,
                                    color: AppColors.cream,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      area == TwinCitiesLocations.allFilterLabel
                                          ? 'Islamabad & RWP'
                                          : area,
                                      style: const TextStyle(
                                        color: AppColors.cream,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.cream,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: inset,
                    top: 60,
                    bottom: 42,
                    width: w * .43,
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        const TextSpan(
                          text: 'Aaj kya\n',
                          children: [
                            TextSpan(
                              text: 'chahiye?',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontFamily: 'Fraunces',
                          fontSize: (w * .10).clamp(32.0, 42.0),
                          height: 1,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.3,
                          color: AppColors.cream,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(inset, height - 25, inset, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryOpacity(.10),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: controller,
                  onChanged: appState.setSearchQuery,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search cars, drills, cameras…',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: AppColors.muted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                      size: 23,
                    ),
                    suffixIcon: controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              controller.clear();
                              appState.setSearchQuery('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 16,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: AppColors.border),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(
                        color: AppColors.secondary,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SortPicker extends StatelessWidget {
  final BaantLoState state;
  const _SortPicker({required this.state});
  static const labels = {
    CategorySort.nearest: 'Nearest',
    CategorySort.lowest: 'Lowest price',
    CategorySort.top: 'Top rated',
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<CategorySort>(
      tooltip: 'Sort rentals',
      initialValue: state.categorySort,
      onSelected: state.setCategorySort,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        for (final entry in labels.entries)
          PopupMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      child: SizedBox(
        height: 44,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.swap_vert_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 3),
            Text(
              labels[state.categorySort]!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
