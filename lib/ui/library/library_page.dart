import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart';
import '../../data/player.dart';
import '../icons.dart';
import '../player/player_view.dart';
import '../theme.dart';
import '../widgets/bottom_bar.dart';
import '../widgets/common.dart';
import '../widgets/track_row.dart';

/// 媒体库（原项目 LibraryScreen：大标题 + 搜索框 + 胶囊分段 + 「播放全部 / 心动模式」卡片 + 歌曲列表）
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, this.onOpenSearch});

  final VoidCallback? onOpenSearch;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  int _tab = 0;
  static const _tabs = ['歌曲', '歌单', '专辑', '下载', '云盘', '历史'];
  List<Map<String, dynamic>> _songs = const [];
  List<Map<String, dynamic>> _playlists = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = NeteaseApi.instance;
    final tops = await api.toplists();
    final ids = tops.take(3).map((e) => e['id'] as int).toList();
    final details = await Future.wait(ids.map((id) => api.playlistDetail(id, n: 60)));
    final songs = <Map<String, dynamic>>[];
    for (final d in details) {
      songs.addAll((d['tracks'] as List).cast<Map<String, dynamic>>());
    }
    final pls = await api.recommendedPlaylists(limit: 20);
    if (!mounted) return;
    setState(() {
      _songs = songs;
      _playlists = pls;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 180),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TopPillButton(showMenu: true, onTap: widget.onOpenSearch, onMenuTap: () {}),
                  ),
                ),
                const SizedBox(height: 18),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: LargeTitle('媒体库')),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GestureDetector(
                    onTap: widget.onOpenSearch,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.isDark(context) ? const Color(0xFF1C1C1E) : const Color(0xFFE9E9EE),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Icon(Sf.search, size: 20, color: AppColors.secondaryLabel(context)),
                          const SizedBox(width: 8),
                          Text('搜索', style: AppType.body.copyWith(color: AppColors.secondaryLabel(context))),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: CapsuleSegmented(items: _tabs, index: _tab, onChanged: (i) => setState(() => _tab = i)),
                ),
                const SizedBox(height: 14),
                if (_tab == 0 || _tab == 5)
                  _PlayAllCard(
                    onPlayAll: () => PlayerEngine.instance.playList(_tab == 5 ? PlayerEngine.instance.history : _songs, source: _tab == 5 ? '最近播放' : '媒体库'),
                  ),
              ],
            ),
          ),
          if (_loading)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else if (_tab == 0 || _tab == 5)
            ...List.generate(
              (_tab == 5 ? PlayerEngine.instance.history : _songs).length,
              (i) {
                final list = _tab == 5 ? PlayerEngine.instance.history : _songs;
                final t = list[i];
                return TrackRow(
                  track: t,
                  onTap: () => PlayerEngine.instance.playList(list, start: i, source: _tab == 5 ? '最近播放' : '媒体库'),
                  onMore: () => showMoreMenu(context, t),
                );
              },
            )
          else if (_tab == 3 || _tab == 4)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Column(
                children: [
                  Icon(_tab == 3 ? Sf.download : Sf.cloud, size: 44, color: AppColors.secondaryLabel(context)),
                  const SizedBox(height: 10),
                  Text(_tab == 3 ? '暂无下载' : '云盘为空', style: AppType.subhead.copyWith(color: AppColors.secondaryLabel(context))),
                ],
              ),
            )
          else
            ..._playlists.map((p) => GestureDetector(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      children: [
                        Cover(NeteaseApi.coverFrom(p['cover'], size: 300), size: 52, radius: 6),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p['name'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: AppType.callout.copyWith(color: AppColors.label(context))),
                              Text('歌单 · ${p['trackCount']} 首', style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                            ],
                          ),
                        ),
                        Icon(Sf.more, size: 20, color: AppColors.secondaryLabel(context)),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

class _PlayAllCard extends StatelessWidget {
  const _PlayAllCard({required this.onPlayAll});
  final VoidCallback onPlayAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _row(Sf.play, '播放全部', AppColors.neteaseRed, onPlayAll, last: false),
          _row(Sf.heart, '心动模式', AppColors.neteaseRed, () {}, last: true),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, Color color, VoidCallback onTap, {required bool last}) {
    return Builder(builder: (context) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: AppColors.separator(context), width: 0.5)),
          ),
          child: Row(
            children: [
              const SizedBox(width: 10),
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(label, style: AppType.body.copyWith(color: AppColors.label(context))))),
              Icon(Sf.chevronRight, color: AppColors.secondaryLabel(context), size: 20),
              const SizedBox(width: 6),
            ],
          ),
        ),
      );
    });
  }
}

/// 供 bottom_bar / 其他页面使用
String miniCover(Map<String, dynamic> t) => NetEaseCover.of(t);
