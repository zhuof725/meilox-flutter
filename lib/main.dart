import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/api.dart';
import 'ui/home/home_page.dart';
import 'ui/library/library_page.dart';
import 'ui/player/player_view.dart';
import 'ui/search/search_page.dart';
import 'ui/settings/settings_page.dart';
import 'ui/theme.dart';
import 'ui/widgets/bottom_bar.dart';
import 'ui/widgets/glass.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MeiloXApp());
}

class MeiloXApp extends StatefulWidget {
  const MeiloXApp({super.key});

  @override
  State<MeiloXApp> createState() => _MeiloXAppState();
}

class _MeiloXAppState extends State<MeiloXApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString('theme_mode') ?? 'light';
      if (!mounted) return;
      GlassQuality.enabled.value = p.getBool('liquid_glass') ?? true;
      setState(() {
        _themeMode = switch (v) { 'dark' => ThemeMode.dark, 'system' => ThemeMode.system, _ => ThemeMode.light };
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: Accent.color,
      builder: (context, accent, _) {
        return MaterialApp(
          title: 'MeiloX',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: _themeMode,
          home: RootShell(
            themeMode: _themeMode,
            onThemeMode: (m) => setState(() => _themeMode = m),
          ),
        );
      },
    );
  }
}

/// 主壳：4 个主页 + 悬浮胶囊 tab 栏 + 迷你播放器
class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.themeMode, required this.onThemeMode});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeMode;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  void _openSearch() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: [
                HomePage(onOpenSearch: _openSearch),
                const ExplorePage(),
                LibraryPage(onOpenSearch: _openSearch),
                SettingsPage(themeMode: widget.themeMode, onThemeMode: widget.onThemeMode, onOpenSearch: _openSearch),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MiniPlayer(),
                    const SizedBox(height: 10),
                    FloatingTabBar(
                      index: _index,
                      onChanged: (i) => setState(() => _index = i),
                      onSearch: _openSearch,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
