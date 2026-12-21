import 'dart:async';
import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/whatsapp_sheet.dart';
import 'add_listing_screen.dart';
import 'auth_screen.dart';
import 'category_screen.dart';
import 'chat_list_screen.dart';
import 'chat_thread_screen.dart';
import 'home_screen.dart';
import 'item_detail_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final BaantLoState _appState = BaantLoState();
  WhatsAppSheetData? _waSheetData;
  String? _toastMessage;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _appState.removeListener(_onStateChanged);
    _appState.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _openWhatsAppSheet(WhatsAppSheetData data) {
    setState(() => _waSheetData = data);
  }

  void _closeWhatsAppSheet() {
    setState(() => _waSheetData = null);
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toastMessage = message);
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  void _requireAuth() {
    _showToast('Please sign in to continue.');
    setState(() {
      _appState.isGuestMode = false;
    });
  }

  void _handleSelectTab(AppTab tab) {
    final requiresAuth =
        tab == AppTab.add || tab == AppTab.chat || tab == AppTab.profile;
    if (requiresAuth && !_appState.isAuthenticated) {
      _requireAuth();
      return;
    }
    _appState.navigateTab(tab);
  }

  Widget _buildActiveScreen() {
    switch (_appState.screen) {
      case AppScreen.home:
        return HomeScreen(appState: _appState);
      case AppScreen.category:
        return CategoryScreen(appState: _appState);
      case AppScreen.detail:
        return ItemDetailScreen(
          appState: _appState,
          onOpenWhatsApp: _openWhatsAppSheet,
          onShowToast: _showToast,
          onRequireAuth: _requireAuth,
        );
      case AppScreen.map:
        return MapScreen(
          appState: _appState,
          onOpenWhatsApp: _openWhatsAppSheet,
        );
      case AppScreen.add:
        if (!_appState.isAuthenticated) {
          return AuthScreen(
            onAuthSuccess: () => _showToast('Welcome to BaantLo!'),
          );
        }
        return AddListingScreen(
          appState: _appState,
          onShowToast: _showToast,
        );
      case AppScreen.chat:
        if (!_appState.isAuthenticated) {
          return AuthScreen(
            onAuthSuccess: () => _showToast('Welcome to BaantLo!'),
          );
        }
        return ChatListScreen(appState: _appState);
      case AppScreen.chatThread:
        if (!_appState.isAuthenticated) {
          return AuthScreen(
            onAuthSuccess: () => _showToast('Welcome to BaantLo!'),
          );
        }
        return ChatThreadScreen(
          appState: _appState,
          onOpenWhatsApp: _openWhatsAppSheet,
          onShowToast: _showToast,
        );
      case AppScreen.profile:
        if (!_appState.isAuthenticated) {
          return AuthScreen(
            onAuthSuccess: () => _showToast('Welcome to BaantLo!'),
          );
        }
        return ProfileScreen(
          appState: _appState,
          onShowToast: _showToast,
        );
    }
  }

  bool get _canNavigateBack =>
      _waSheetData != null ||
      _appState.screen == AppScreen.category ||
      _appState.screen == AppScreen.detail ||
      _appState.screen == AppScreen.chatThread;

  void _handleBack() {
    if (_waSheetData != null) {
      _closeWhatsAppSheet();
    } else {
      _appState.goBack();
    }
  }

  Widget _buildAppBody() {
    if (!_appState.isAuthenticated && !_appState.isGuestMode) {
      return SafeArea(
        child: AuthScreen(
          onAuthSuccess: () => _showToast('Welcome to BaantLo!'),
          onGuestBrowse: _appState.enterGuestMode,
        ),
      );
    }

    return Container(
      color: AppColors.background,
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: KeyedSubtree(
                      key: ValueKey(_appState.screen),
                      child: _buildActiveScreen(),
                    ),
                  ),
                ),
              ),
              BaantLoBottomNav(
                activeTab: _appState.activeTab,
                unreadChats: _appState.totalUnreadChats,
                onSelectTab: _handleSelectTab,
              ),
            ],
          ),

          // Raised Center '+' FAB positioned over the bottom nav bar
          Positioned(
            bottom: 26 + MediaQuery.of(context).padding.bottom,
            left: 0,
            right: 0,
            child: Center(
              child: CenterRentOutFab(
                onTap: () => _handleSelectTab(AppTab.add),
              ),
            ),
          ),

          // WhatsApp Handoff Bottom Sheet
          if (_waSheetData != null)
            Positioned.fill(
              child: WhatsAppHandoffSheet(
                data: _waSheetData!,
                onClose: _closeWhatsAppSheet,
                onShowToast: _showToast,
              ),
            ),

          // Top Toast Pill
          if (_toastMessage != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.24),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _toastMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_canNavigateBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _canNavigateBack) {
          _handleBack();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 520;
          if (!isDesktop) {
            return Scaffold(
              body: _buildAppBody(),
            );
          }

          // Responsive centered phone-width container for Chrome desktop & wide screens
          final maxH = constraints.maxHeight;
          final verticalPadding = maxH > 720 ? 20.0 : 8.0;
          final availableH = (maxH - verticalPadding * 2).clamp(320.0, 860.0);
          return Scaffold(
            backgroundColor: AppColors.outerCanvas,
            body: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: verticalPadding,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 440,
                    maxHeight: availableH,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: AppColors.frameBezel,
                        width: 6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryOpacity(0.20),
                          blurRadius: 32,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildAppBody(),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
