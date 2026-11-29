import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/player.dart';
import '../player/player_view.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/track_row.dart';

/// 专辑详情（原项目 AlbumScreen）
class AlbumPage extends StatefulWidget {
  const AlbumPage({super.key, required this.id});
  final int id;

  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends State<AlbumPage> {
  Map<String, dynamic>? _album;

  @override
  void initState() {
    super.initState();
    NeteaseApi.instance.albumDetail(widget.id).then((v) {
      if (mounted) setState(() => _album = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = _album;
    final tracks = ((a?['tracks'] as List?) ?? const []).cast<Map<String, dynamic>>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(title: a?['name'] as String? ?? '', subtitle: a?['artist'] as String? ?? ''),
            Expanded(
              child: a == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 120),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                          child: Column(
                            children: [
                              Cover(a['cover'] as String? ?? '', size: 240, radius: 16),
                              const SizedBox(height: 16),
                              Text(a['name'] as String? ?? '', style: AppType.title3.copyWith(color: AppColors.label(context))),
                              const SizedBox(height: 4),
                              Text(a['artist'] as String? ?? '', style: AppType.subhead.copyWith(color: Accent.color.value)),
                              const SizedBox(height: 2),
                              Text(_date(a['publishTime']), style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () => PlayerEngine.instance.playList(tracks, source: a['name'] as String? ?? ''),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Accent.color.value,
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                                ),
                                icon: const Icon(Sf.play, size: 20),
                                label: const Text('播放'),
                              ),
                            ],
                          ),
                        ),
                        ...List.generate(tracks.length, (i) {
                          return TrackRow(
                            track: tracks[i],
                            forAlbum: true,
                            showStar: false,
                            showIndex: i,
                            onTap: () => PlayerEngine.instance.playList(tracks, start: i, source: a['name'] as String? ?? ''),
                            onMore: () => showMoreMenu(context, tracks[i]),
                          );
                        }),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static String _date(dynamic t) {
    if (t == null) return '';
    final d = DateTime.fromMillisecondsSinceEpoch((t as num).toInt());
    return '${d.year}年${d.month}月${d.day}日';
  }
}

/// 歌手页（原项目 ArtistScreen）
class ArtistPage extends StatefulWidget {
  const ArtistPage({super.key, required this.id});
  final int id;

  @override
  State<ArtistPage> createState() => _ArtistPageState();
}

class _ArtistPageState extends State<ArtistPage> {
  Map<String, dynamic>? _artist;

  @override
  void initState() {
    super.initState();
    NeteaseApi.instance.artistDetail(widget.id).then((v) {
      if (mounted) setState(() => _artist = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = _artist;
    final tracks = ((a?['tracks'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final albums = ((a?['albums'] as List?) ?? const []).cast<Map<String, dynamic>>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(title: a?['name'] as String? ?? '', subtitle: '艺人'),
            Expanded(
              child: a == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 120),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                          child: Column(
                            children: [
                              Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.surface(context),
                                  image: (a['cover'] as String? ?? '').isEmpty
                                      ? null
                                      : DecorationImage(image: NetworkImage(a['cover'] as String), fit: BoxFit.cover),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(a['name'] as String? ?? '', style: AppType.title2.copyWith(color: AppColors.label(context))),
                              const SizedBox(height: 4),
                              Text('${a['musicSize']} 首歌曲 · ${a['albumSize']} 张专辑',
                                  style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context))),
                              if ((a['briefDesc'] as String? ?? '').isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  a['briefDesc'] as String,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.footnote.copyWith(color: AppColors.secondaryLabel(context)),
                                ),
                              ],
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () => PlayerEngine.instance.playList(tracks, source: a['name'] as String? ?? ''),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Accent.color.value,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
                                ),
                                icon: const Icon(Sf.play, size: 20, color: Colors.white),
                                label: const Text('播放热门单曲', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                        const SectionHeader('热门单曲'),
                        ...List.generate(tracks.length, (i) {
                          return TrackRow(
                            track: tracks[i],
                            onTap: () => PlayerEngine.instance.playList(tracks, start: i, source: a['name'] as String? ?? ''),
                            onMore: () => showMoreMenu(context, tracks[i]),
                          );
                        }),
                        const SectionHeader('专辑'),
                        SizedBox(
                          height: 200,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: albums.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, i) {
                              final al = albums[i];
                              return GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlbumPage(id: al['id'] as int))),
                                child: SizedBox(
                                  width: 140,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Cover(al['cover'] as String? ?? '', size: 140, radius: 8),
                                      const SizedBox(height: 6),
                                      Text(al['name'] as String? ?? '', maxLines: 2, overflow: TextOverflow.ellipsis,
                                          style: AppType.footnote.copyWith(color: AppColors.label(context))),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.subtitle = ''});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          _RoundIcon(icon: Icons.chevron_left_rounded, onTap: () => Navigator.maybePop(context)),
          Expanded(
            child: Column(
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.headline.copyWith(color: AppColors.label(context))),
                Text(subtitle, maxLines: 1, style: AppType.caption.copyWith(color: AppColors.secondaryLabel(context))),
              ],
            ),
          ),
          _RoundIcon(icon: Icons.search_rounded, onTap: () {}),
          const SizedBox(width: 8),
          _RoundIcon(icon: Icons.more_horiz_rounded, onTap: () {}),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface(context).withValues(alpha: 0.8),
        ),
        child: Icon(icon, size: 22, color: AppColors.label(context)),
      ),
    );
  }
}

