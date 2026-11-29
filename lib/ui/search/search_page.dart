import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart';
import '../detail/detail_pages.dart';
import '../detail/playlist_page.dart';
import '../player/player_view.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/track_row.dart';

/// 搜索页（原项目 SearchResultScreen）
///
/// 顶部：搜索胶囊（取消 / 清除）+ 分页胶囊（单曲/歌手/专辑/歌单）
/// 默认态：搜索发现（最近播放 / 热门推荐 / 浏览类别）
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initial = ''});

  final String initial;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  int _type = 0;
  bool _loading = false;
  Map<String, dynamic> _result = const {};
  String _keyword = '';

  static const _types = ['单曲', '歌手', '专辑', '歌单'];
  static const _typeValues = [1, 100, 10, 1000];

  @override
  void initState() {
    super.initState();
    if (widget.initial.isNotEmpty) {
      _controller.text = widget.initial;
      Future.microtask(_search);
    } else {
      Future.microtask(() => _focus.requestFocus());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final kw = _controller.text.trim();
    if (kw.isEmpty) return;
    setState(() {
      _loading = true;
      _keyword = kw;
      _focus.unfocus();
    });
    final r = await NeteaseApi.instance.search(kw, type: _typeValues[_type]);
    if (!mounted) return;
    setState(() {
      _result = r;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFEDEDF0),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Icon(Sf.search, size: 19, color: AppColors.secondaryLabel(context)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            focusNode: _focus,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _search(),
                            style: AppType.body.copyWith(color: AppColors.label(context)),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: '搜索',
                              hintStyle: AppType.body.copyWith(color: AppColors.secondaryLabel(context)),
                            ),
                          ),
                        ),
                        if (_controller.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _controller.clear();
                              setState(() {});
                            },
                            child: Icon(Sf.close, size: 18, color: AppColors.secondaryLabel(context)),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: Text('取消', style: AppType.body.copyWith(color: AppColors.label(context))),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CapsuleSegmented(
                items: _types,
                index: _type,
                onChanged: (i) {
                  setState(() => _type = i);
                  if (_keyword.isNotEmpty) _search();
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_keyword.isEmpty ? const _SearchDiscovery() : _ResultList(type: _type, data: _result)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({required this.type, required this.data});

  final int type;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    switch (type) {
      case 0:
        final songs = ((data['songs'] as List?) ?? const []).map((s) => NeteaseApi.toTrack((s as Map).cast<String, dynamic>())).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Row(
                children: [
                  Text('单曲', style: AppType.headline.copyWith(color: AppColors.label(context))),
                  const SizedBox(width: 8),
                  Text('${data['songCount'] ?? songs.length}', style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => e.playList(songs, source: '搜索'),
                    child: Row(
                      children: [
                        Icon(Sf.play, size: 20, color: Accent.color.value),
                        Text('全部播放', style: AppType.subhead.copyWith(color: Accent.color.value)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 120),
                itemCount: songs.length,
                itemBuilder: (context, i) => TrackRow(
                  track: songs[i],
                  onTap: () => e.playList(songs, start: i, source: '搜索'),
                  onMore: () => showMoreMenu(context, songs[i]),
                ),
              ),
            ),
          ],
        );
      case 1:
        final artists = (data['artists'] as List?) ?? const [];
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.82,
          ),
          itemCount: artists.length,
          itemBuilder: (context, i) {
            final a = artists[i];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArtistPage(id: a['id'] as int))),
              child: Column(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface(context),
                          image: (a['picUrl'] ?? a['img1v1Url']) == null
                              ? null
                              : DecorationImage(image: NetworkImage(NeteaseApi.coverFrom(a['picUrl'] ?? a['img1v1Url'], size: 300)), fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(a['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.callout.copyWith(color: AppColors.label(context))),
                  Text((a['alias'] as List?)?.isNotEmpty == true ? a['alias'][0] : '艺人',
                      style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                ],
              ),
            );
          },
        );
      case 2:
        final albums = (data['albums'] as List?) ?? const [];
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 18,
            crossAxisSpacing: 14,
            childAspectRatio: 0.76,
          ),
          itemCount: albums.length,
          itemBuilder: (context, i) {
            final a = albums[i];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumPage(id: a['id'] as int))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Cover(NeteaseApi.coverFrom(a['picUrl'], size: 400), radius: 10, size: null, width: double.infinity),
                  const Spacer(),
                  Text(a['name'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.subhead.copyWith(color: AppColors.label(context))),
                  Text((a['artist'] as Map?)?['name'] ?? '', maxLines: 1, style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                ],
              ),
            );
          },
        );
      default:
        final playlists = (data['playlists'] as List?) ?? const [];
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          itemCount: playlists.length,
          itemBuilder: (context, i) {
            final p = playlists[i];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistPage(id: p['id'] as int))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Cover(NeteaseApi.coverFrom(p['coverImgUrl']), size: 56, radius: 8),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.callout.copyWith(color: AppColors.label(context))),
                          Text('${p['trackCount']} 首 · ${formatCount(p['playCount'] ?? 0)} 次播放',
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
        );
    }
  }
}

/// 搜索发现：最近播放 / 热门推荐歌曲 / 浏览类别
class _SearchDiscovery extends StatelessWidget {
  const _SearchDiscovery();

  @override
  Widget build(BuildContext context) {
    final e = PlayerEngine.instance;
    return AnimatedBuilder(
      animation: e,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            if (e.history.isNotEmpty) ...[
              const SectionHeader('最近播放'),
              ...e.history.take(3).map((t) => TrackRow(
                    track: t,
                    onTap: () => e.playList(e.history, start: e.history.indexOf(t), source: '最近播放'),
                  )),
            ],
            const SectionHeader('热门推荐'),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: NeteaseApi.instance.newSongs(limit: 6),
              builder: (context, snap) {
                final list = snap.data ?? const [];
                return Column(
                  children: list.take(3).map((t) => TrackRow(track: t, onTap: () => e.playList(list, start: list.indexOf(t), source: '热门推荐'))).toList(),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
