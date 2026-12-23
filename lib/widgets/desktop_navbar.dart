import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';
import 'responsive_layout.dart';

/// Professional desktop/web navigation bar shown when viewport width >= 1024px.
class DesktopNavbar extends StatelessWidget {
  final AppTab activeTab;
  final int unreadChats;
  final bool isAuthenticated;
  final String? userInitials;
  final ValueChanged<AppTab> onSelectTab;

  const DesktopNavbar({
    super.key,
    required this.activeTab,
    required this.unreadChats,
    required this.isAuthenticated,
    this.userInitials,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 68,
      decoration: BoxDecoration(
        color: AppColors.primary,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOpacity(0.16),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxPageWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Row(
              children: [
                // Brand wordmark
                InkWell(
                  onTap: () => onSelectTab(AppTab.home),
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 28),

                // Primary nav links
                _DesktopNavLink(
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  label: 'Explore',
                  isActive: activeTab == AppTab.home,
                  onTap: () => onSelectTab(AppTab.home),
                ),
                const SizedBox(width: 6),
                _DesktopNavLink(
                  icon: Icons.map_outlined,
                  activeIcon: Icons.map_rounded,
                  label: 'Map',
                  isActive: activeTab == AppTab.map,
                  onTap: () => onSelectTab(AppTab.map),
                ),
                const SizedBox(width: 6),
                _DesktopNavLink(
                  icon: Icons.chat_bubble_outline_rounded,
                  activeIcon: Icons.chat_bubble_rounded,
                  label: 'Messages',
                  isActive: activeTab == AppTab.chat,
                  badgeCount: unreadChats,
                  onTap: () => onSelectTab(AppTab.chat),
                ),

                const Spacer(),

                // Rent Out CTA button
                ElevatedButton.icon(
                  onPressed: () => onSelectTab(AppTab.add),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Rent Out an Item'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Profile / Sign In pill
                InkWell(
                  onTap: () => onSelectTab(AppTab.profile),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: activeTab == AppTab.profile
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: activeTab == AppTab.profile
                            ? AppColors.accent
                            : Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.cream,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: isAuthenticated &&
                                  (userInitials?.isNotEmpty ?? false)
                              ? Text(
                                  userInitials!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_outline_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isAuthenticated ? 'Profile' : 'Log In',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopNavLink extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final int badgeCount;
  final VoidCallback onTap;

  const _DesktopNavLink({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? AppColors.accent : AppColors.cream;
    return Material(
      color: isActive
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(isActive ? activeIcon : icon, size: 18, color: fg),
                  if (badgeCount > 0)
                    Positioned(
                      top: -6,
                      right: -8,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
