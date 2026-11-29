import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart';
import '../detail/playlist_page.dart';
import '../search/search_page.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../icons.dart';
import '../widgets/track_row.dart';

/// 首页（原项目 SourceFeedScreen("首页", FeedKind.HOME)）
///
/// 结构：
/// 1. 右上角药丸；
/// 2. 大标题「首页」；
/// 3. 问候语（早上好）+ 横向大卡片（每日推荐 / 心动模式）；
/// 4. 推荐歌单（横滑）；
/// 5. 「专属你的『xx』精选」3 首歌；
/// 6. 「根据你喜爱的歌曲推荐」3 首歌。
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onOpenSearch, this.onOpenDaily});

  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenDaily;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  List<Map<String, dynamic>> _playlists = const [];
  List<Map<String, dynamic>> _newsongs = const [];
  List<Map<String, dynamic>> _daily = const [];
  List<Map<String, dynamic>> _toplist = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = NeteaseApi.instance;
    final results = await Future.wait([
      api.recommendedPlaylists(limit: 12),
      api.newSongs(limit: 12),
      api.dailySongs(),
      api.toplists(),
    ]);
    if (!mounted) return;
    setState(() {
      _playlists = results[0] as List<Map<String, dynamic>>;
      _newsongs = results[1] as List<Map<String, dynamic>>;
      _daily = results[2] as List<Map<String, dynamic>>;
      _toplist = results[3] as List<Map<String, dynamic>>;
      _loading = false;
    });
  }

  Future<void> _playDaily() async {
    final e = PlayerEngine.instance;
    if (_daily.isNotEmpty) {
      await e.playList(_daily, source: '每日推荐');
      return;
    }
    if (_toplist.isEmpty) return;
    final id = _toplist.first['id'] as int;
    final detail = await NeteaseApi.instance.playlistDetail(id);
    await e.playList((detail['tracks'] as List).cast<Map<String, dynamic>>(), source: detail['name'] as String? ?? '');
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TopPillButton(onTap: widget.onOpenSearch),
                  ),
                ),
                const SizedBox(height: 18),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: LargeTitle('首页')),
                const SizedBox(height: 26),
                SectionHeader(greeting(), chevron: false),
                SizedBox(
                  height: 268,
                  child: _loading
                      ? _HeroSkeleton()
                      : ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          physics: const BouncingScrollPhysics(),
                          children: [
                            _HeroCard(
                              cover: _daily.isNotEmpty ? (_daily.first['cover'] as String? ?? '') : '',
                              label: '每日推荐',
                              labelIcon: Sf.calendar,
                              title: '今日限定好歌推荐',
                              onTap: _playDaily,
                            ),
                            const SizedBox(width: 12),
                            _HeroCard(
                              cover: _newsongs.isNotEmpty ? (_newsongs.first['cover'] as String? ?? '') : '',
                              label: '心动模式',
                              labelIcon: Sf.heart,
                              title: '红心歌曲和相似推荐',
                              onTap: () async {
                                final e = PlayerEngine.instance;
                                if (_newsongs.isNotEmpty) await e.playList(_newsongs, source: '心动模式');
                              },
                            ),
                            const SizedBox(width: 12),
                            _HeroCard(
                              cover: _toplist.isNotEmpty ? NeteaseApi.coverFrom(_toplist.first['coverImgUrl']) : '',
                              label: '排行榜',
                              labelIcon: Sf.equalizer,
                              title: _toplist.isNotEmpty ? (_toplist.first['name'] as String? ?? '排行榜') : '排行榜',
                              onTap: () {
                                if (_toplist.isEmpty) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => PlaylistPage(id: _toplist.first['id'] as int)),
                                );
                              },
                            ),
                          ],
                        ),
                ),
                SectionHeader('推荐歌单', onTap: () {}),
              ],
            ),
          ),
          SizedBox(
            height: 232,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: _playlists.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final p = _playlists[i];
                      return PlaylistCard(
                        item: p,
                        width: 150,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PlaylistPage(id: p['id'] as int)),
                        ),
                      );
                    },
                  ),
          ),
          if (_daily.isNotEmpty) ...[
            SectionHeader('专属你的「${_daily.first['alias'] as String? ?? '每日'}」精选'),
            TrackListBlock(
              tracks: _daily.take(3).toList(),
              onPlay: (i) => PlayerEngine.instance.playList(_daily, start: i, source: '每日推荐'),
            ),
          ],
          if (_newsongs.isNotEmpty) ...[
            SectionHeader('根据你喜爱的歌曲推荐'),
            TrackListBlock(
              tracks: _newsongs.take(3).toList(),
              onPlay: (i) => PlayerEngine.instance.playList(_newsongs, start: i, source: '新歌推荐'),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}


/// 首页顶部的大卡（每日推荐 / 心动模式 / 排行榜）
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.cover,
    required this.label,
    required this.labelIcon,
    required this.title,
    this.onTap,
  });

  final String cover;
  final String label;
  final IconData labelIcon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Cover(cover, radius: 0, size: null),
            // 底部压暗
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 1.0],
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.62)],
                  ),
                ),
              ),
            ),
            // 白色高光描边
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(labelIcon, size: 14, color: Colors.white.withValues(alpha: 0.9)),
                      const SizedBox(width: 5),
                      Text(label, style: AppType.footnote.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    style: AppType.headline.copyWith(color: Colors.white, fontSize: 18, height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 发现页（原项目 FindMusicScreen）：搜索框 + 浏览类别色块
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const categories = [
    ('排行榜', Icons.format_list_bulleted_rounded, Color(0xFF8E7CF5)),
    ('播客', Icons.radio_rounded, Color(0xFFE8727D)),
    ('华语', Icons.music_note_rounded, Color(0xFF63C7BF)),
    ('欧美', Icons.explore_rounded, Color(0xFF5B9BE0)),
    ('日语', Icons.auto_awesome_rounded, Color(0xFFF09CC0)),
    ('韩语', Icons.auto_awesome_rounded, Color(0xFF9B7BE0)),
    ('粤语', Icons.music_note_rounded, Color(0xFFE9A85C)),
    ('流行', Icons.play_arrow_rounded, Color(0xFFF2B84B)),
    ('摇滚', Icons.bolt_rounded, Color(0xFF7A869A)),
    ('民谣', Icons.park_rounded, Color(0xFF8DB54C)),
    ('电子', Icons.graphic_eq_rounded, Color(0xFF54B6D6)),
    ('说唱', Icons.mic_rounded, Color(0xFFB0763C)),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 180),
      physics: const BouncingScrollPhysics(),
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchPage())),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface(context),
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
        ),
        const SizedBox(height: 12),
        const LargeTitle('发现'),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            for (final c in categories)
              _CategoryTile(
                name: c.$1,
                icon: c.$2,
                color: c.$3,
                onTap: c.$1 == '排行榜'
                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RankingsPage()))
                    : () {},
              ),
          ],
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.name, required this.icon, required this.color, required this.onTap});

  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, Color.lerp(color, Colors.black, 0.12)!],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -6,
              top: -4,
              child: Icon(icon, size: 74, color: Colors.white.withValues(alpha: 0.28)),
            ),
            Positioned(
              left: 14,
              bottom: 12,
              child: Text(name, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 首页顶部大卡的骨架屏（原项目 HomeShimmer）
class _HeroSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Container(
            width: 200,
            decoration: BoxDecoration(
              color: AppColors.surface(context).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ],
      ],
    );
  }
}
