import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart' hide RepeatMode;
import '../../data/player.dart' as core;
import '../widgets/common.dart';
import '../icons.dart';
import '../widgets/track_row.dart';
import '../../utils/lyric.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets/cover_blur.dart';

/// 全屏播放器（原项目 BottomSheetPlayer / Apple Music 风格）。
///
/// 结构：模糊封面背景 → 顶部把手 + 歌曲条（封面/标题/艺人/收藏/更多）
/// → 中间歌词（点击封面切成歌词）→ 进度 + 音质徽标 → 播放控制 → 底部工具栏。
/// 向上滑出迷你播放器之外的「继续播放」列表（原项目的 player sheet 展开态）。
void openPlayer(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => const PlayerScreen(),
      transitionsBuilder: (_, animation, secondary, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
          child: child,
        );
      },
    ),
  );
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with SingleTickerProviderStateMixin {
  final _engine = PlayerEngine.instance;
  late final TextEditingController _queueTitle;
  int _mode = 0; // 0 = 歌词, 1 = 队列
  LyricData _lyric = LyricData.empty();
  int _lyricSong = -1;
  bool _loadingLyric = false;
  final _scroll = ScrollController();
  int _lastIndex = -1;
  late final TabController _tab = TabController(length: 2, vsync: this)..addListener(() => setState(() => _mode = _tab.index));

  @override
  void initState() {
    super.initState();
    _queueTitle = TextEditingController(text: '继续播放');
    _engine.addListener(_onChange);
    _loadLyric();
  }

  @override
  void dispose() {
    _engine.removeListener(_onChange);
    _queueTitle.dispose();
    _tab.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChange() {
    if (!mounted) return;
    if (_engine.currentId != _lyricSong) _loadLyric();
    setState(() {});
  }

  Future<void> _loadLyric() async {
    final id = _engine.currentId;
    if (id == null) return;
    _lyricSong = id;
    _loadingLyric = true;
    try {
      final r = await NeteaseApi.instance.lyric(id);
      final roman = await _romanize(r['lrc'] ?? '');
      if (!mounted || _lyricSong != id) return;
      setState(() {
        _lyric = LyricData.parse(lrc: r['lrc'] ?? '', tlyric: r['tlyric'] ?? '', yrc: r['yrc'] ?? '', roman: roman);
        _loadingLyric = false;
        _lastIndex = -1;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingLyric = false);
    }
  }

  /// 罗马音：服务端没有 Kv 时留空
  Future<String> _romanize(String lrc) async => '';

  void _followLyric(int index) {
    if (index == _lastIndex || !_scroll.hasClients) return;
    _lastIndex = index;
    // 每行高度约 ~(字号 30 * 1.35) + 间距
    final target = (index.clamp(0, math.max(0, _lyric.lines.length - 1)) * kLyricLineHeight) - 160;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final track = _engine.current;
    if (track == null) {
      return const Scaffold(backgroundColor: Colors.black, body: Center(child: Text('暂无播放', style: TextStyle(color: Colors.white))));
    }
    final cover = track['cover'] as String? ?? '';
    final bright = track['coverBrightness'] as double? ?? 0.4;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CoverBlurBackground(url: cover, darken: 0.35),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                _TopTrackBar(track: track),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _tab.animateTo((_mode + 1) % 2),
                    child: IndexedStack(
                      index: _mode,
                      children: [
                        _LyricView(
                          key: ValueKey(_lyricSong),
                          lyric: _lyric,
                          loading: _loadingLyric,
                          scroll: _scroll,
                          onIndex: _followLyric,
                        ),
                        _QueueList(onBack: () => _tab.animateTo(0)),
                      ],
                    ),
                  ),
                ),
                _ProgressBar(track: track),
                _Controls(track: track),
                const SizedBox(height: 6),
                _BottomToolbar(mode: _mode, onMode: (i) => _tab.animateTo(i)),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const kLyricLineHeight = 92.0;

class _TopTrackBar extends StatelessWidget {
  const _TopTrackBar({required this.track});

  final Map<String, dynamic> track;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    final liked = e.isLiked(track['id'] as int?);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
      child: Row(
        children: [
          Cover(track['cover'] as String? ?? '', size: 64, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track['name'] as String? ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.headline.copyWith(color: Colors.white, fontSize: 19),
                ),
                const SizedBox(height: 2),
                Text(
                  track['artist'] as String? ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.subhead.copyWith(color: Colors.white.withValues(alpha: 0.72)),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              e.toggleLike(track['id'] as int);
            },
            icon: Icon(liked ? Sf.starFilled : Sf.star, color: Colors.white, size: 24),
          ),
          IconButton(
            onPressed: () => showMoreMenu(context, track),
            icon: const Icon(Sf.more, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.track});
  final Map<String, dynamic> track;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    return StreamBuilder<Duration>(
      stream: e.positionStream,
      builder: (context, snap) {
        final total = e.duration;
        final pos = _drag != null ? Duration(milliseconds: (_drag! * total.inMilliseconds).round()) : (snap.data ?? e.position);
        final frac = total.inMilliseconds == 0 ? 0.0 : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, c) => GestureDetector(
                  onHorizontalDragStart: (d) => setState(() => _drag = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0)),
                  onHorizontalDragUpdate: (d) => setState(() => _drag = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0)),
                  onHorizontalDragEnd: (_) {
                    if (_drag != null) {
                      e.seek(Duration(milliseconds: (_drag! * total.inMilliseconds).round()));
                      setState(() => _drag = null);
                    }
                  },
                  onTapDown: (d) {
                    final f = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                    e.seek(Duration(milliseconds: (f * total.inMilliseconds).round()));
                  },
                  child: SizedBox(
                    height: 22,
                    child: Center(
                      child: Stack(
                        children: [
                          Container(height: 4, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(2))),
                          FractionallySizedBox(
                            widthFactor: frac,
                            child: Container(height: 4, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2))),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(formatDuration(pos.inMilliseconds), style: AppType.caption.copyWith(color: Colors.white.withValues(alpha: 0.8))),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(6)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Sf.waveform, size: 12, color: Colors.white),
                        const SizedBox(width: 3),
                        Text(qualityLabel(e.quality), style: AppType.caption2.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text('-${formatDuration(math.max(0, total.inMilliseconds - pos.inMilliseconds))}',
                      style: AppType.caption.copyWith(color: Colors.white.withValues(alpha: 0.8))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

String qualityLabel(String q) => switch (q) {
      '128k' => '标准',
      '320k' => '高品质',
      'flac' => '无损',
      'flac24bit' => 'Hi-Res',
      'hires' => 'Hi-Res',
      'atmos' => '高清环绕声',
      'master' => '超清母带',
      _ => '高品质',
    };

class _Controls extends StatelessWidget {
  const _Controls({required this.track});
  final Map<String, dynamic> track;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundBtn(icon: Sf.backward, size: 36, iconSize: 36, onTap: e.previous),
          GestureDetector(
            onTap: e.togglePlay,
            child: Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              child: e.resolving
                  ? const SizedBox(width: 30, height: 30, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                  : Icon(e.isPlaying ? Sf.pause : Sf.play, size: 62, color: Colors.white),
            ),
          ),
          _RoundBtn(icon: Sf.forward, size: 36, iconSize: 36, onTap: e.next),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.size, required this.onTap, this.iconSize, this.color});
  final IconData icon;
  final double size;
  final double? iconSize;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: iconSize ?? size * 0.6, color: color ?? Colors.white),
      ),
    );
  }
}

class _BottomToolbar extends StatelessWidget {
  const _BottomToolbar({required this.mode, required this.onMode});
  final int mode;
  final ValueChanged<int> onMode;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundBtn(
            icon: mode == 0 ? Sf.lyricsFilled : Sf.lyrics,
            size: 44,
            iconSize: 24,
            onTap: () => onMode(0),
          ),
          GestureDetector(
            onTap: e.toggleShuffle,
            child: Icon(Sf.shuffle, size: 24, color: e.shuffle ? Accent.color.value : Colors.white),
          ),
          GestureDetector(
            onTap: e.cycleRepeat,
            child: Icon(
              e.repeat == core.RepeatMode.one ? Sf.repeatOne : Sf.repeatAll,
              size: 24,
              color: e.repeat == core.RepeatMode.off ? Colors.white.withValues(alpha: 0.5) : Colors.white,
            ),
          ),
          GestureDetector(
            onTap: () => onMode(1),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mode == 1 ? Colors.white.withValues(alpha: 0.22) : Colors.transparent,
              ),
              child: const Icon(Sf.queue, size: 22, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _LyricView extends StatelessWidget {
  const _LyricView({super.key, required this.lyric, required this.loading, required this.scroll, required this.onIndex});

  final LyricData lyric;
  final bool loading;
  final ScrollController scroll;
  final ValueChanged<int> onIndex;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2)));
    }
    if (lyric.isEmpty) {
      return Center(child: Text('暂无歌词', style: AppType.headline.copyWith(color: Colors.white38)));
    }
    final e = PlayerEngine.instance;
    return StreamBuilder<Duration>(
      stream: e.positionStream,
      builder: (context, snap) {
        final pos = snap.data ?? e.position;
        final idx = lyric.indexAt(pos);
        WidgetsBinding.instance.addPostFrameCallback((_) => onIndex(idx));
        return ListView.builder(
          controller: scroll,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 140, bottom: 160),
          itemCount: lyric.lines.length,
          itemBuilder: (context, i) {
            final line = lyric.lines[i];
            final active = i == idx;
            final passed = i < idx;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (line.romanization.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        _spaceLetters(line.romanization),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: active ? 0.66 : 0.3),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  _KaraokeLine(line: line, active: active, passed: passed, pos: pos),
                  if (line.translation.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        line.translation,
                        style: TextStyle(
                          fontSize: active ? 17 : 15,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          color: Colors.white.withValues(alpha: active ? 0.86 : 0.34),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static String _spaceLetters(String s) => s;
}

/// 逐字歌词（原项目 PlayerKaraokeLineText：已唱部分渐变增亮 + 焦点行放大上浮）
class _KaraokeLine extends StatelessWidget {
  const _KaraokeLine({required this.line, required this.active, required this.passed, required this.pos});

  final LyricLine line;
  final bool active;
  final bool passed;
  final Duration pos;

  @override
  Widget build(BuildContext context) {
    final baseSize = active ? 29.0 : 27.0;
    final base = TextStyle(
      fontSize: baseSize,
      height: 1.28,
      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
      letterSpacing: -0.2,
    );
    final brightness = Colors.white.withValues(alpha: active ? 1.0 : (passed ? 0.62 : 0.34));
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 260),
      style: base.copyWith(color: brightness),
      child: line.isKaraoke && active
          ? RichText(
              text: TextSpan(
                style: base.copyWith(color: Colors.white.withValues(alpha: 0.42)),
                children: [
                  for (final w in line.words)
                    TextSpan(
                      text: w.text,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: pos >= w.start ? 1 : 0.42),
                        shadows: pos >= w.start && pos < w.end
                            ? [Shadow(color: Colors.white.withValues(alpha: 0.55), blurRadius: 18)]
                            : null,
                      ),
                    ),
                ],
              ),
            )
          : Text(line.text, style: base.copyWith(color: brightness)),
    );
  }
}

class _QueueList extends StatelessWidget {
  const _QueueList({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 4),
          child: Row(
            children: [
              Text('继续播放', style: AppType.title3.copyWith(color: Colors.white)),
              const SizedBox(width: 8),
              Icon(Sf.chevronRight, size: 20, color: Colors.white54),
              const Spacer(),
              if (e.queueSource.isNotEmpty)
                Text('来自 ${e.queueSource}', style: AppType.caption.copyWith(color: Colors.white54)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 40),
            itemCount: e.queue.length,
            itemBuilder: (context, i) {
              final t = e.queue[i];
              final playing = i == e.index;
              return GestureDetector(
                onTap: () => e.playList(e.queue, start: i, source: e.queueSource),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                  child: Row(
                    children: [
                      Cover(t['cover'] as String? ?? '', size: 46, radius: 6),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t['name'] as String? ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.callout.copyWith(color: playing ? Accent.color.value : Colors.white),
                            ),
                            Text(
                              t['artist'] as String? ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.caption.copyWith(color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                      Icon(Sf.line3, size: 18, color: Colors.white38),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 更多操作菜单（原项目 PlayerNavigationMenu / 更多操作）
void showMoreMenu(BuildContext context, Map<String, dynamic> track) {
  final e = PlayerEngine.instance;
  final liked = e.isLiked(track['id'] as int?);
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final dark = Theme.of(ctx).brightness == Brightness.dark;
      return Container(
        margin: const EdgeInsets.fromLTRB(9, 0, 9, 12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF7F7FA),
          borderRadius: BorderRadius.circular(28),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(width: 36, height: 5, decoration: BoxDecoration(color: AppColors.separator(ctx), borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 10),
              Text('更多操作', style: AppType.headline.copyWith(color: AppColors.label(ctx))),
              const SizedBox(height: 10),
              Container(
                margin: const EdgeInsets.fromLTRB(9, 0, 9, 16),
                decoration: BoxDecoration(
                  color: AppColors.surface(ctx),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    _menuTile(ctx, Sf.addToPlaylist, '添加到歌单', AppColors.neteaseRed),
                    _menuTile(ctx, liked ? Sf.heartFilled : Sf.heart, liked ? '取消收藏' : '收藏歌曲', AppColors.neteaseRed, onTap: () {
                      e.toggleLike(track['id'] as int);
                      Navigator.pop(ctx);
                    }),
                    _menuTile(ctx, Sf.queue, '查看播放队列', AppColors.neteaseRed),
                    _menuTile(ctx, Sf.comment, '查看评论', AppColors.neteaseRed),
                    _menuTile(ctx, Sf.download, '下载', AppColors.neteaseRed),
                    _menuTile(ctx, Sf.share, '分享', AppColors.neteaseRed),
                    _menuTile(ctx, Sf.wiki, '歌曲百科', AppColors.neteaseRed),
                    _menuTile(ctx, Sf.floatingLyrics, '悬浮窗歌词', AppColors.neteaseRed, last: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _menuTile(BuildContext c, IconData icon, String label, Color color, {bool last = false, VoidCallback? onTap}) {
  return GestureDetector(
    onTap: onTap ?? () {},
    behavior: HitTestBehavior.opaque,
    child: Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: AppColors.separator(c), width: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppType.body.copyWith(color: AppColors.label(c)))),
          Icon(Sf.chevronRight, size: 20, color: AppColors.secondaryLabel(c)),
        ],
      ),
    ),
  );
}
