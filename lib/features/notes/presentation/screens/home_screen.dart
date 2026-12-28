import 'dart:async';

import 'package:epheproject/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import '../../../../core/services/ad_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../bloc/folders_bloc.dart';
import '../bloc/notes_bloc.dart';
import '../pages/notes_list_page.dart';
import '../pages/folders_page.dart';
import '../pages/graph_page.dart';
import '../pages/settings_page.dart';
import '../widgets/notes_ad_view.dart';

/// Ana ekran - Bottom navigation ile sayfa yönetimi
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final _ads = AdService();

  @override
  void initState() {
    super.initState();
    _ads.addListener(_onAdsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_ads.start());
    });
  }

  void _onAdsChanged() => setState(() {});

  @override
  void dispose() {
    _ads.dispose();
    super.dispose();
  }

  bool _hasBannerContent(BuildContext context) {
    switch (_selectedIndex) {
      case 0:
      case 2:
        return context.select((NotesBloc bloc) {
          final state = bloc.state;
          return state is NotesLoaded && state.notes.isNotEmpty;
        });
      case 1:
        return context.select((FoldersBloc bloc) {
          final state = bloc.state;
          return state is FoldersLoaded && state.folders.isNotEmpty;
        });
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = context.watch<ThemeCubit>().isDark;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                NotesListPage(ads: _ads, isActive: _selectedIndex == 0),
                const FoldersPage(),
                const GraphPage(),
                SettingsPage(ads: _ads),
              ],
            ),
          ),
          if (_ads.canShowAds &&
              _hasBannerContent(context) &&
              MediaQuery.viewInsetsOf(context).bottom == 0)
            SafeArea(
              top: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 320) {
                    return const SizedBox.shrink();
                  }
                  return NotesAdView.banner(_ads);
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(isDark ? 40 : 20),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: GNav(
              rippleColor: AppColors.primary.withAlpha(50),
              hoverColor: AppColors.primary.withAlpha(30),
              gap: 6,
              activeColor: Colors.white,
              iconSize: 22,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              duration: const Duration(milliseconds: 400),
              tabBackgroundColor: AppColors.primary,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              tabs: [
                GButton(icon: CupertinoIcons.doc_text, text: l10n.notes),
                GButton(icon: CupertinoIcons.folder, text: l10n.folders),
                GButton(icon: CupertinoIcons.graph_circle, text: l10n.graph),
                GButton(icon: CupertinoIcons.settings, text: l10n.settings),
              ],
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
            ),
          ),
        ),
      ),
    );
  }
}
