import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/home_banner_carousel.dart';
import '../widgets/item_card.dart';
import '../widgets/location_picker.dart';

class _CategoryIconStyle {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  const _CategoryIconStyle({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });
}

class HomeScreen extends StatefulWidget {
  final BaantLoState appState;

  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _logoAsset = 'assets/images/baantlo_logo.png';
  static const Color _logoBorderColor = Color(0xFFE5E1D8);

  static const Map<String, _CategoryIconStyle> _categoryStyles = {
    'cars': _CategoryIconStyle(
      icon: Icons.directions_car_rounded,
      iconColor: Color(0xFF143D30),
      backgroundColor: Color(0xFFE8F1ED),
    ),
    'tools': _CategoryIconStyle(
      icon: Icons.handyman_rounded,
      iconColor: Color(0xFFB45309),
      backgroundColor: Color(0xFFFEF3C7),
    ),
    'devices': _CategoryIconStyle(
      icon: Icons.photo_camera_rounded,
      iconColor: Color(0xFF1D4ED8),
      backgroundColor: Color(0xFFDBEAFE),
    ),
    'audio': _CategoryIconStyle(
      icon: Icons.speaker_rounded,
      iconColor: Color(0xFF6D28D9),
      backgroundColor: Color(0xFFEDE9FE),
    ),
    'camping': _CategoryIconStyle(
      icon: Icons.hiking_rounded,
      iconColor: Color(0xFF047857),
      backgroundColor: Color(0xFFD1FAE5),
    ),
    'ladders': _CategoryIconStyle(
      icon: Icons.home_repair_service_rounded,
      iconColor: Color(0xFF9A3412),
      backgroundColor: Color(0xFFFFEDD5),
    ),
  };

  static const _CategoryIconStyle _defaultCategoryStyle = _CategoryIconStyle(
    icon: Icons.category_rounded,
    iconColor: Color(0xFF143D30),
    backgroundColor: Color(0xFFE8F1ED),
  );

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.appState.searchQuery);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.appState.searchQuery) {
      _searchController.text = widget.appState.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  _CategoryIconStyle _styleForCategory(String categoryId) {
    return _categoryStyles[categoryId] ?? _defaultCategoryStyle;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final filteredItems = state.filteredHomeItems;
    final hasQuery = state.searchQuery.trim().isNotEmpty;

    return Column(
      children: [
        // Sticky Top App Bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _logoBorderColor),
                          ),
                          child: Image.asset(
                            _logoAsset,
                            width: 28,
                            height: 28,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.handshake_rounded,
                              size: 24,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'BaantLo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: -0.4,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Jo paas hai, wo baant lo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.primaryOpacity(0.60),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showLocationPickerSheet(
                        context,
                        currentLocation: state.selectedLocationFilter,
                        includeAllOption: true,
                      );
                      if (picked != null) {
                        state.setLocationFilter(picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 118),
                            child: Text(
                              state.selectedLocationFilter ==
                                      TwinCitiesLocations.allFilterLabel
                                  ? 'Islamabad & RWP'
                                  : state.selectedLocationFilter,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Search Bar
              TextField(
                controller: _searchController,
                onChanged: state.setSearchQuery,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search drills, DSLR, cars, tents...',
                  filled: true,
                  fillColor: AppColors.background,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.primaryOpacity(0.45),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  suffixIcon: hasQuery
                      ? IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.primaryOpacity(0.55),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            state.setSearchQuery('');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: AppColors.secondaryOpacity(0.6),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Scrollable Body
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              // Auto-Scrolling Promo Banner Carousel
              HomeBannerCarousel(
                onListItemTap: () => state.navigateTab(AppTab.add),
                onBrowseNearbyTap: () => state.navigateTab(AppTab.map),
              ),
              const SizedBox(height: 18),

              // Browse Categories (6-item grid with soft-tinted Material icons)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Browse Categories',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'Tap to open',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryOpacity(0.55),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: BaantLoState.categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.86,
                ),
                itemBuilder: (context, index) {
                  final cat = BaantLoState.categories[index];
                  final count = state.countItemsInCategory(cat.id);
                  final style = _styleForCategory(cat.id);

                  return Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => state.openCategory(cat.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: style.backgroundColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                style.icon,
                                size: 22,
                                color: style.iconColor,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  cat.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$count ${count == 1 ? 'ad' : 'ads'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primaryOpacity(0.55),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Trending Near You / Search Results
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasQuery ? 'Search Results' : 'Trending Near You',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => state.navigateTab(AppTab.map),
                    child: const Text(
                      'See on Map',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.isLoadingItems && filteredItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (state.itemsError != null && filteredItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        state.itemsError!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryOpacity(0.75),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: state.loadItems,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (filteredItems.isEmpty)
                const EmptyItemsCard()
              else
                ...filteredItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RentalItemCard(
                      item: item,
                      category: state.getCategoryMeta(item.category),
                      onTap: () => state.openItemDetail(
                        item.id,
                        fromScreen: AppScreen.home,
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
