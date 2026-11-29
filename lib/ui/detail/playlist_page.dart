import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart';
import '../player/player_view.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/track_row.dart';

/// 歌单 / 榜单 详情页（原项目 PlayList / SourceContentScreen）
///
/// 顶部：返回圆钮 + 居中标题/作者 + 搜索/更多双钮
/// 封面 → 标题 → 作者 → N 首歌曲 → 播放控制（随机 / 播放 / 添加）
/// → 曲目列表（星标 + 序号 + 标题 + ……）
class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key, required this.id, this.title, this.cover});

  final int id;
  final String? title;
  final String? cover;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  Map<String, dynamic>? _data;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await NeteaseApi.instance.playlistDetail(widget.id);
    if (!mounted) return;
    setState(() {
      _data = (d['tracks'] as List).isEmpty ? null : d;
      _error = _data == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final tracks = ((d?['tracks'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final cover = d?['cover'] as String? ?? widget.cover ?? '';
    return Scaffold(
      body: Stack(
        children: [
          d == null
              ? const ColoredBox(color: Colors.transparent)
              : _AccentBackdrop(url: cover),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _DetailTopBar(
                  title: widget.title ?? (d?['name'] as String? ?? ''),
                  subtitle: d?['creator'] as String? ?? '',
                  accent: true,
                ),
                Expanded(
                  child: d == null
                      ? Center(
                          child: _error
                              ? const Text('加载失败', style: TextStyle(color: Colors.white70))
                              : const CircularProgressIndicator(color: Colors.white),
                        )
                      : CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                                child: Column(
                                  children: [
                                    Cover(cover, size: 230, radius: 16),
                                    const SizedBox(height: 22),
                                    Text(
                                      d['name'] as String? ?? '',
                                      textAlign: TextAlign.center,
                                      style: AppType.title2.copyWith(color: Colors.white),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      d['creator'] as String? ?? '',
                                      style: AppType.callout.copyWith(color: Colors.white.withValues(alpha: 0.75)),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${d['trackCount']} 首歌曲',
                                      style: AppType.footnote.copyWith(color: Colors.white.withValues(alpha: 0.55)),
                                    ),
                                    const SizedBox(height: 18),
                                    _PlayBar(
                                      onShuffle: () {
                                        PlayerEngine.instance
                                          ..shuffle = true
                                          ..notifyListeners();
                                        PlayerEngine.instance.playList(tracks, start: math.Random().nextInt(math.max(1, tracks.length)), source: d['name'] as String? ?? '');
                                      },
                                      onPlay: () => PlayerEngine.instance.playList(tracks, source: d['name'] as String? ?? ''),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                ),
                              ),
                            ),
                            SliverList.builder(
                              itemCount: tracks.length,
                              itemBuilder: (context, i) => TrackRow(
                                track: tracks[i],
                                showIndex: i,
                                showStar: false,
                                coverSize: 44,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                                onTap: () => PlayerEngine.instance.playList(tracks, start: i, source: d['name'] as String? ?? ''),
                                onMore: () => showMoreMenu(context, tracks[i]),
                              ),
                            ),
                            const SliverToBoxAdapter(child: SizedBox(height: 140)),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}

/// 歌单页的背景：直接用封面模糊铺底（原项目「多彩页面背景」）
class _AccentBackdrop extends StatelessWidget {
  const _AccentBackdrop({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF241C1C)),
        if (url.isNotEmpty)
          Image.network(url, fit: BoxFit.cover, opacity: const AlwaysStoppedAnimation(0.55), errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), Color(0xAA000000), Color(0xFF0B0B0B)],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// 详情页顶栏：左返回圆钮，中间标题，右双钮（搜索 + ……）
class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.title, this.subtitle = '', this.accent = false});

  final String title;
  final String subtitle;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          _GlassCircle(
            icon: Icons.chevron_left_rounded,
            onTap: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.headline.copyWith(color: accent ? Colors.white : AppColors.label(context), fontSize: 17),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption.copyWith(color: color50(context, accent)),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              _GlassCircle(icon: Icons.search_rounded, onTap: () {}, accent: accent),
              const SizedBox(width: 8),
              _DualGlass(accent: accent, onMore: () => _showPageActions(context, widgetTitle: title)),
            ],
          ),
        ],
      ),
    );
  }

  Color color50(BuildContext c, bool onDark) =>
      onDark ? Colors.white.withValues(alpha: 0.55) : AppColors.secondaryLabel(c);
}

void _showPageActions(BuildContext context, {String widgetTitle = ''}) {}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({required this.icon, required this.onTap, this.accent = false, this.size = 40});

  final IconData icon;
  final VoidCallback onTap;
  final bool accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = accent || Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dark ? Colors.white.withValues(alpha: 0.16) : AppColors.surface(context).withValues(alpha: 0.85),
          border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.06), width: 0.6),
        ),
        child: Icon(icon, size: 22, color: dark ? Colors.white : AppColors.label(context)),
      ),
    );
  }
}

class _DualGlass extends StatelessWidget {
  const _DualGlass({required this.onMore, this.accent = false});

  final VoidCallback onMore;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final dark = accent || Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: dark ? Colors.white.withValues(alpha: 0.16) : AppColors.surface(context).withValues(alpha: 0.85),
        border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.06), width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () {},
            child: SizedBox(
              width: 34,
              height: 40,
              child: Icon(Icons.search_rounded, size: 21, color: dark ? Colors.white : AppColors.label(context)),
            ),
          ),
          GestureDetector(
            onTap: onMore,
            child: SizedBox(
              width: 34,
              height: 40,
              child: Icon(Icons.more_horiz_rounded, size: 21, color: dark ? Colors.white : AppColors.label(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 随机 / 播放 / 添加 三个按钮
class _PlayBar extends StatelessWidget {
  const _PlayBar({required this.onPlay, required this.onShuffle});

  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onShuffle,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.18)),
            child: const Icon(Icons.shuffle_rounded, size: 22, color: Colors.white),
          ),
        ),
        const SizedBox(width: 22),
        GestureDetector(
          onTap: onPlay,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), color: Colors.white),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_arrow_rounded, size: 26, color: Colors.black),
                SizedBox(width: 4),
                Text('播放', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.black)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 22),
        GestureDetector(
          onTap: onPlay,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.18)),
            child: const Icon(Icons.add_rounded, size: 24, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// 排行榜汇总页（发现 → 排行榜）
class RankingsPage extends StatefulWidget {
  const RankingsPage({super.key});

  @override
  State<RankingsPage> createState() => _RankingsPageState();
}

class _RankingsPageState extends State<RankingsPage> {
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    NeteaseApi.instance.toplists().then((v) {
      if (mounted) setState(() => _items = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('排行榜'),
        leading: IconButton(icon: const Icon(Icons.chevron_left_rounded, size: 30), onPressed: () => Navigator.pop(context)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 120),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final it = _items[i];
          final update = it['updateFrequency'] as String? ?? '';
          return GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistPage(id: it['id'] as int, title: it['name'] as String?))),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Cover(NeteaseApi.coverFrom(it['coverImgUrl']), size: 64, radius: 8),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it['name'] as String? ?? '', style: AppType.callout.copyWith(color: AppColors.label(context))),
                        const SizedBox(height: 2),
                        Text(update.isNotEmpty ? update : '${formatCount(it['playCount'] ?? 0)}次播放',
                            style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                      ],
                    ),
                  ),
                  Icon(Sf.chevronRight, color: AppColors.secondaryLabel(context)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
