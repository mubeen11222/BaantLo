import 'dart:async';
import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/margalla_skyline.dart';
import '../widgets/whatsapp_sheet.dart';
import 'add_listing_screen.dart';
import 'auth_screen.dart';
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
  bool _showAuth = false;
  AppTab? _pendingTab;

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
    if (!mounted) return;
    setState(() {
      if (!_appState.isAuthenticated) _waSheetData = null;
    });
  }

  void _openWhatsAppSheet(WhatsAppSheetData data) {
    if (!_appState.isAuthenticated) {
      _requireAuth();
      return;
    }
    if (!hasWhatsAppNumber(data.number)) {
      _showToast('No valid WhatsApp number. Please use in-app chat.');
      return;
    }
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

  void _requireAuth({AppTab? tab}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _pendingTab = tab;
      _showAuth = true;
    });
  }

  void _closeAuth() {
    setState(() {
      _pendingTab = null;
      _showAuth = false;
    });
  }

  void _onAuthSuccess() {
    final tab = _pendingTab;
    _closeAuth();
    if (tab != null) _appState.navigateTab(tab);
    _showToast('Welcome to BaantLo!');
  }

  void _handleSelectTab(AppTab tab) {
    final requiresAuth = tab == AppTab.add || tab == AppTab.chat;
    if (requiresAuth && !_appState.isAuthenticated) {
      _requireAuth(tab: tab);
      return;
    }
    _appState.navigateTab(tab);
  }

  Widget _buildActiveScreen() {
    switch (_appState.screen) {
      case AppScreen.home:
      case AppScreen.category:
        return HomeScreen(
          appState: _appState,
          onListItemTap: () => _handleSelectTab(AppTab.add),
        );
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
          onShowToast: _showToast,
        );
      case AppScreen.add:
        return AddListingScreen(
          appState: _appState,
          onShowToast: _showToast,
        );
      case AppScreen.chat:
        return ChatListScreen(appState: _appState);
      case AppScreen.chatThread:
        return ChatThreadScreen(
          appState: _appState,
          onOpenWhatsApp: _openWhatsAppSheet,
          onShowToast: _showToast,
        );
      case AppScreen.profile:
        if (!_appState.isAuthenticated) {
          return Column(
            children: [
              const MargallaHeading(
                title: 'Your Profile',
                subtitle: 'Jo paas hai, wo baant lo',
                trailing: Icon(
                  Icons.person_outline_rounded,
                  size: 28,
                  color: AppColors.accent,
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: AppColors.mist,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 36,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Guest',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontFamily: 'Fraunces',
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You can browse all listings as a guest.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _requireAuth,
                          child: const Text('Log In or Sign Up'),
                        ),
                        TextButton(
                          onPressed: () => _handleSelectTab(AppTab.home),
                          child: const Text('Browse listings'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        return ProfileScreen(
          appState: _appState,
          onShowToast: _showToast,
        );
    }
  }

  bool get _canNavigateBack =>
      _showAuth ||
      _waSheetData != null ||
      _appState.screen == AppScreen.category ||
      _appState.screen == AppScreen.detail ||
      _appState.screen == AppScreen.chatThread;

  void _handleBack() {
    if (_showAuth) {
      _closeAuth();
    } else if (_waSheetData != null) {
      _closeWhatsAppSheet();
    } else {
      _appState.goBack();
    }
  }

  Widget _buildAppBody() {
    // Keep the current listing, scroll position and rental dates while signing in.
    return Stack(
      fit: StackFit.expand,
      children: [
        Visibility(
          visible: !_showAuth,
          maintainState: true,
          child: _buildMarketplace(),
        ),
        if (_showAuth)
          SafeArea(
            child: AuthScreen(
              onAuthSuccess: _onAuthSuccess,
              onGuestBrowse: _closeAuth,
            ),
          ),
      ],
    );
  }

  Widget _buildMarketplace() {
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
                      key: ValueKey(_appState.screen == AppScreen.category
                          ? AppScreen.home : _appState.screen),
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
            bottom: 27 + MediaQuery.of(context).padding.bottom,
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

          // Top Toast Pill (non-blocking so header actions remain tappable)
          if (_toastMessage != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: IgnorePointer(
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
                        color: AppColors.border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryOpacity(0.12),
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
