import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/player.dart';
import '../icons.dart';
import '../player/player_view.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// 设置页（原项目 SettingScreen + 各子页）
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.themeMode, required this.onThemeMode, required this.onOpenSearch});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeMode;
  final VoidCallback? onOpenSearch;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _dynamicAccent = true;
  bool _reduceGlass = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _dynamicAccent = p.getBool('dynamic_accent') ?? true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 180),
      physics: const BouncingScrollPhysics(),
      children: [
        SafeArea(
          bottom: false,
          child: const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LargeTitle('设置'),
          ),
        ),
        const SizedBox(height: 18),
        _Group(title: '应用', children: [
          _NavRow(icon: Icons.palette_rounded, color: const Color(0xFF5B8DEF), label: '外观', onTap: () => _push(const AppearancePage())),
          _NavRow(icon: Icons.tune_rounded, color: const Color(0xFF8E8E93), label: '通用', onTap: () => _push(const GeneralPage())),
          _NavRow(icon: Icons.music_note_rounded, color: const Color(0xFFFF3B30), label: '播放设置', onTap: () => _push(const PlaybackPage())),
          _NavRow(icon: Icons.text_fields_rounded, color: const Color(0xFFE4B93A), label: '歌词', onTap: () => _push(const LyricsSettingsPage())),
          _NavRow(icon: Icons.download_rounded, color: const Color(0xFF34C759), label: '下载', onTap: () => _push(const SimpleSettingsPage(title: '下载设置', items: ['下载音质', '仅 Wi-Fi 下载', '自动缓存'], values: ['高品质', '已开启', '开启']))),
          _NavRow(icon: Icons.storage_rounded, color: const Color(0xFFAF52DE), label: '存储管理', onTap: () => _push(const SimpleSettingsPage(title: '存储管理', items: ['图片缓存', '音乐缓存', '清理所有可重建缓存'], values: ['512 MB', '2 GB', '']))),
        ]),
        const SizedBox(height: 18),
        _Group(title: '扩展', children: [
          _NavRow(icon: Icons.podcasts_rounded, color: const Color(0xFFAF52DE), label: '音源管理', value: '网易云音乐', onTap: () => _push(const SourcePage())),
        ]),
        const SizedBox(height: 18),
        _Group(title: '信息', children: [
          _NavRow(icon: Icons.info_outline_rounded, color: const Color(0xFF5B8DEF), label: '关于', value: '1.0.0', onTap: () => _push(const AboutPage())),
        ]),
      ],
    );
  }

  void _push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class _Group extends StatelessWidget {
  const _Group({required this.children, this.title});
  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Text(title!, style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
          ),
        Container(
          decoration: BoxDecoration(color: AppColors.surface(context), borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 52),
                    child: Divider(height: 0.5, thickness: 0.5, color: AppColors.separator(context)),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.color, required this.label, this.value, this.onTap});
  final IconData icon;
  final Color color;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            const SizedBox(width: 14),
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: AppType.body.copyWith(color: AppColors.label(context)))),
            if (value != null) Text(value!, style: AppType.body.copyWith(color: AppColors.secondaryLabel(context))),
            const SizedBox(width: 6),
            Icon(Sf.chevronRight, size: 20, color: AppColors.secondaryLabel(context).withValues(alpha: 0.6)),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.label, required this.value, required this.onChanged, this.subtitle});
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppType.body.copyWith(color: AppColors.label(context))),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: AppType.caption.copyWith(color: AppColors.secondaryLabel(context))),
                  ),
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: Accent.color.value),
        ],
      ),
    );
  }
}

class _PageScaffold extends StatelessWidget {
  const _PageScaffold({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left_rounded, size: 30, color: AppColors.label(context)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(title, style: AppType.headline.copyWith(color: AppColors.label(context))),
        centerTitle: true,
        actions: [
          if (trailing != null) trailing!,
          const SizedBox(width: 8),
        ],
      ),
      body: child,
    );
  }
}

/// 外观（原项目 AppearanceSettings）
class AppearancePage extends StatefulWidget {
  const AppearancePage({super.key});
  @override
  State<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends State<AppearancePage> {
  String _theme = '跟随系统';
  String _playerStyle = 'Apple Music';
  bool _originalCover = false;
  String _progressStyle = '直线';

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '外观',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _Group(title: '主题', children: [
            _ChoiceRow(label: '主题', value: _theme, options: const ['跟随系统', '浅色', '深色'], onChanged: (v) => setState(() => _theme = v)),
            _SwitchRow(label: '歌曲动态主题色', subtitle: '根据当前歌曲封面动态更换强调色', value: true, onChanged: (v) {}),
          ]),
          const SizedBox(height: 18),
          _Group(title: '液态玻璃', children: [
            ValueListenableBuilder<bool>(
              valueListenable: GlassQuality.enabled,
              builder: (context, on, _) => _SwitchRow(
                label: '启用液态玻璃折射',
                subtitle: '关闭后只保留模糊材质（低端机可省电、滚动更稳）。',
                value: on,
                onChanged: (v) => GlassQuality.enabled.value = v,
              ),
            ),
            _SwitchRow(label: '降低透明度', subtitle: 'Apple 无障碍设置：玻璃变得更不透明、对比更强。', value: false, onChanged: (v) {}),
          ]),
          const SizedBox(height: 18),
          _Group(title: '歌单', children: [
            _ChoiceRow(label: '歌单封面样式', value: '组合图片', options: const ['歌单封面', '第一首歌曲封面', '组合图片'], onChanged: (v) {}),
            _SwitchRow(label: '显示歌单表头', subtitle: '在大屏设备上显示歌曲表格表头。', value: true, onChanged: (v) {}),
          ]),
          const SizedBox(height: 18),
          _Group(title: '播放器', children: [
            _ChoiceRow(label: '播放器样式', value: _playerStyle, options: const ['Apple Music', '经典'], onChanged: (v) => setState(() => _playerStyle = v)),
            _SwitchRow(label: '播放页保持屏幕常亮', value: true, onChanged: (v) {}),
            _SwitchRow(label: '加载原图封面', subtitle: '可用时请求完整分辨率封面。', value: _originalCover, onChanged: (v) => setState(() => _originalCover = v)),
            _ChoiceRow(label: '进度条样式', value: _progressStyle, options: const ['直线', '动态波浪'], onChanged: (v) => setState(() => _progressStyle = v)),
            _ChoiceRow(label: '平板切换动画', value: '3D 翻转', options: const ['3D 翻转', '淡入淡出', '无'], onChanged: (v) {}),
          ]),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.label, required this.value, required this.options, required this.onChanged});

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showMenu(context),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 50,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: Text(label, style: AppType.body.copyWith(color: AppColors.label(context)))),
              Text(value, style: AppType.body.copyWith(color: Accent.color.value)),
              Icon(Icons.unfold_more_rounded, size: 16, color: Accent.color.value),
            ],
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => Center(
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: 240,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface(ctx).withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: options
                  .map((o) => GestureDetector(
                        onTap: () {
                          onChanged(o);
                          Navigator.pop(ctx);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          height: 48,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: o == value ? Icon(Sf.check, size: 18, color: AppColors.label(ctx)) : null,
                              ),
                              Text(o, style: AppType.body.copyWith(color: AppColors.label(ctx))),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class GeneralPage extends StatefulWidget {
  const GeneralPage({super.key});
  @override
  State<GeneralPage> createState() => _GeneralPageState();
}

class _GeneralPageState extends State<GeneralPage> {
  bool _restore = true;
  bool _clipboard = true;

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '通用',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _Group(title: '启动与导航', children: [
            _SwitchRow(label: '启动时继续上次页面', subtitle: '启动后回到最近使用的主标签页。', value: _restore, onChanged: (v) => setState(() => _restore = v)),
            _ChoiceRow(label: '默认启动页面', value: '首页', options: const ['首页', '发现', '媒体库'], onChanged: (v) {}),
          ]),
          const SizedBox(height: 18),
          _Group(title: '剪贴板', children: [
            _SwitchRow(label: '识别网易云链接', subtitle: '启动后读取一次剪贴板。', value: _clipboard, onChanged: (v) => setState(() => _clipboard = v)),
          ]),
        ],
      ),
    );
  }
}

class PlaybackPage extends StatefulWidget {
  const PlaybackPage({super.key});
  @override
  State<PlaybackPage> createState() => _PlaybackPageState();
}

class _PlaybackPageState extends State<PlaybackPage> {
  bool _loop = true;
  bool _mix = false;
  bool _restore = true;

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '播放设置',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _Group(title: '播放行为', children: [
            _SwitchRow(label: '循环播放', value: _loop, onChanged: (v) => setState(() => _loop = v)),
            _SwitchRow(label: '允许与其他应用同时播放', value: _mix, onChanged: (v) => setState(() => _mix = v)),
            _SwitchRow(label: '恢复上次播放进度', value: _restore, onChanged: (v) => setState(() => _restore = v)),
          ]),
          const SizedBox(height: 18),
          _Group(title: '音乐质量', children: [
            _ChoiceRow(
              label: '首选音质',
              value: qualityLabel(PlayerEngine.instance.quality),
              options: const ['标准', '高品质', '无损', 'Hi-Res', '高清环绕声', '超清母带'],
              onChanged: (v) {
                final q = switch (v) {
                  '标准' => '128k',
                  '无损' => 'flac',
                  'Hi-Res' => 'flac24bit',
                  '高清环绕声' => 'atmos',
                  '超清母带' => 'master',
                  _ => '320k',
                };
                PlayerEngine.instance.setQuality(q);
                setState(() {});
              },
            ),
          ]),
        ],
      ),
    );
  }
}

class LyricsSettingsPage extends StatefulWidget {
  const LyricsSettingsPage({super.key});
  @override
  State<LyricsSettingsPage> createState() => _LyricsSettingsPageState();
}

class _LyricsSettingsPageState extends State<LyricsSettingsPage> {
  bool _translation = true;
  bool _roman = true;
  bool _glow = true;

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '歌词',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _Group(title: '视觉样式', children: [
            _ChoiceRow(label: '呈现方案', value: 'Apple', options: const ['Apple', 'EVA', 'TextPV', 'Skyline'], onChanged: (v) {}),
          ]),
          const SizedBox(height: 18),
          _Group(title: '内容', children: [
            _SwitchRow(label: '翻译歌词', value: _translation, onChanged: (v) => setState(() => _translation = v)),
            _SwitchRow(label: '罗马音', value: _roman, onChanged: (v) => setState(() => _roman = v)),
          ]),
          const SizedBox(height: 18),
          _Group(title: '动画', children: [
            _SwitchRow(label: '焦点行发光', value: _glow, onChanged: (v) => setState(() => _glow = v)),
            _SwitchRow(label: '焦点行升起', value: true, onChanged: (v) {}),
            _SwitchRow(label: '长音强调', value: true, onChanged: (v) {}),
          ]),
        ],
      ),
    );
  }
}

class SourcePage extends StatelessWidget {
  const SourcePage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '音源管理',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Container(
            decoration: BoxDecoration(color: AppColors.surface(context), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                _NavRow(icon: Icons.download_rounded, color: AppColors.neteaseRed, label: '从文件导入', onTap: () {}),
                const Divider(height: 0.5, indent: 16, endIndent: 16),
                _NavRow(icon: Icons.music_note_rounded, color: AppColors.neteaseRed, label: '网易云音乐', value: '0.1.20 · 已启用', onTap: () {}),
                const Divider(height: 0.5, indent: 16, endIndent: 16),
                _NavRow(icon: Icons.music_note_rounded, color: const Color(0xFF1DB954), label: 'QQ 音乐', value: '0.3.2 · 未安装', onTap: () {}),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Group(title: '设置', children: [
            _NavRow(icon: Icons.explore_rounded, color: const Color(0xFF5B8DEF), label: '默认浏览音源', value: '网易云音乐', onTap: () {}),
            _NavRow(icon: Icons.search_rounded, color: const Color(0xFF5B8DEF), label: '默认搜索音源', value: '网易云音乐', onTap: () {}),
            _SwitchRow(label: '启动时自动启用', value: true, onChanged: (v) {}),
            _SwitchRow(label: '自动切换播放音源', value: false, onChanged: (v) {}),
            _SwitchRow(label: '优先原始音源', value: true, onChanged: (v) {}),
          ]),
        ],
      ),
    );
  }
}

class SimpleSettingsPage extends StatelessWidget {
  const SimpleSettingsPage({super.key, required this.title, required this.items, required this.values});

  final String title;
  final List<String> items;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: title,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _Group(
            children: List.generate(
              items.length,
              (i) => _NavRow(
                icon: Icons.tune_rounded,
                color: const Color(0xFF8E8E93),
                label: items[i],
                value: i < values.length ? values[i] : null,
                onTap: () {},
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: '关于',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), color: AppColors.neteaseRed),
                  child: const Icon(Icons.music_note_rounded, size: 52, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text('MeiloX', style: AppType.title2.copyWith(color: AppColors.label(context))),
                const SizedBox(height: 4),
                Text('版本 1.0.0 (1) · Flutter', style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _Group(children: [
            _NavRow(icon: Icons.code_rounded, color: const Color(0xFF8E8E93), label: 'GitHub 仓库', value: 'zhuof725/meilox-flutter', onTap: () {}),
            _NavRow(icon: Icons.bug_report_rounded, color: const Color(0xFF8E8E93), label: '问题反馈', onTap: () {}),
            _NavRow(icon: Icons.favorite_rounded, color: AppColors.accentRed, label: '开源致谢', onTap: () {}),
          ]),
          const SizedBox(height: 24),
          Text(
            'MeiloX 是非官方个人开源项目，不隶属于网易云音乐或 Apple。\n'
            '界面复刻自 MeiloX（https://github.com/MeiloX/MeiloX），\n'
            '液态玻璃基于 liquid_glass_renderer。',
            textAlign: TextAlign.center,
            style: AppType.caption.copyWith(color: AppColors.secondaryLabel(context), height: 1.5),
          ),
        ],
      ),
    );
  }
}
