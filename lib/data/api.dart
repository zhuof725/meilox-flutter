import 'dart:convert';
import 'dart:io';

/// 网易云音乐公开接口客户端。
///
/// 参考 MeiloX 的 `MeiloX-Netease-Source` 插件：所有业务请求都走
/// `https://music.163.com/api/*`（web 通道、需要 Referer）。
/// `interface*.music.163.com` 那套需要 eapi 加密，这里在移动端保持轻量，
/// 直接用 web 端点 + 可选 Cookie 登录态。
class NeteaseApi {
  NeteaseApi._();
  static final NeteaseApi instance = NeteaseApi._();

  static const _base = 'https://music.163.com';

  /// 登录后写入 `MUSIC_U=...; __csrf=...`。为空时是匿名访问。
  String cookie = '';

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12)
    ..userAgent = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
        'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36';

  final Map<String, _CacheEntry> _cache = {};

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final uri = Uri.parse('$_base$path').replace(queryParameters: query);
    final key = uri.toString();
    final cached = _cache[key];
    if (cached != null && !cached.expired) return cached.data;
    try {
      final req = await _client.getUrl(uri);
      req.headers.set('Referer', 'https://music.163.com');
      req.headers.set('Accept', 'application/json, text/plain, */*');
      if (cookie.isNotEmpty) req.headers.set(HttpHeaders.cookieHeader, cookie);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body);
      _cache[key] = _CacheEntry(data, DateTime.now().add(const Duration(minutes: 10)));
      return data;
    } catch (_) {
      if (cached != null) return cached.data;
      return <String, dynamic>{'code': -1, 'message': 'network error'};
    }
  }

  Future<dynamic> _post(String path, Map<String, String> form) async {
    final uri = Uri.parse('$_base$path');
    try {
      final req = await _client.postUrl(uri);
      req.headers.set('Referer', 'https://music.163.com');
      req.headers.set('Content-Type', 'application/x-www-form-urlencoded');
      if (cookie.isNotEmpty) req.headers.set(HttpHeaders.cookieHeader, cookie);
      req.write(form.entries
          .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
          .join('&'));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      // 抓取 MUSIC_U / __csrf
      final set = res.headers['set-cookie'];
      if (set != null && set.isNotEmpty) {
        final map = <String, String>{};
        for (final raw in set) {
          final first = raw.split(';').first;
          final i = first.indexOf('=');
          if (i > 0) map[first.substring(0, i).trim()] = first.substring(i + 1).trim();
        }
        if (map.containsKey('MUSIC_U')) {
          cookie = map.entries.map((e) => '${e.key}=${e.value}').join('; ');
        }
      }
      return jsonDecode(body);
    } catch (e) {
      return <String, dynamic>{'code': -1, 'message': '$e'};
    }
  }

  // ── 目录 ────────────────────────────────────────────────────────────

  /// 排行榜列表（飙升 / 新歌 / 原创 / 热歌 ...）。
  Future<List<Map<String, dynamic>>> toplists() async {
    final r = await _get('/api/toplist');
    final list = (r['list'] as List?) ?? const [];
    return list.cast<Map<String, dynamic>>();
  }

  /// 歌单 / 榜单详情，带完整曲目（`n` 最多 1000）。
  Future<Map<String, dynamic>> playlistDetail(int id, {int n = 1000}) async {
    final r = await _get('/api/v3/playlist/detail', {
      'id': '$id',
      'n': '$n',
      's': '8',
    });
    final playlist = (r['playlist'] as Map<String, dynamic>?) ?? const {};
    final privileges = <int, Map<String, dynamic>>{};
    for (final p in (r['privileges'] as List?) ?? const []) {
      if (p is Map) privileges[(p['id'] as num).toInt()] = p.cast<String, dynamic>();
    }
    final tracks = <Map<String, dynamic>>[];
    for (final t in (playlist['tracks'] as List?) ?? const []) {
      if (t is Map) tracks.add(toTrack(t.cast<String, dynamic>(), privileges[(t['id'] as num?)?.toInt()]));
    }
    return {
      'id': playlist['id'],
      'name': playlist['name'] ?? '',
      'cover': coverFrom(playlist['coverImgUrl']),
      'description': playlist['description'] ?? '',
      'creator': (playlist['creator'] as Map?)?['nickname'] ?? '网易云音乐',
      'creatorAvatar': (playlist['creator'] as Map?)?['avatarUrl'] ?? '',
      'trackCount': playlist['trackCount'] ?? tracks.length,
      'playCount': playlist['playCount'] ?? 0,
      'subscribedCount': playlist['subscribedCount'] ?? 0,
      'updateTime': playlist['updateTime'],
      'tracks': tracks,
    };
  }

  /// 「推荐歌单」：登录后为个性化推荐，匿名时为通用推荐。
  Future<List<Map<String, dynamic>>> recommendedPlaylists({int limit = 12}) async {
    final r = await _get('/api/personalized/playlist', {...{ 'limit': '$limit', 'total': 'true'}});
    final list = (r['result'] as List?) ?? const [];
    return list.map((e) => {
          'id': e['id'],
          'name': e['name'] ?? '',
          'cover': coverFrom(e['picUrl']),
          'playCount': e['playCount'] ?? 0,
          'trackCount': e['trackCount'] ?? 0,
          'copywriter': e['copywriter'] ?? '',
        }).toList().cast<Map<String, dynamic>>();
  }

  /// 分类精品歌单（发现页「浏览类别」点进去用）。
  Future<List<Map<String, dynamic>>> categoryPlaylists(String cat, {int limit = 12}) async {
    final r = await _get('/api/playlist/highquality/list', {
      'cat': cat,
      'limit': '$limit',
      'total': 'true',
      'lasttime': '0',
    });
    final list = (r['playlists'] as List?) ?? const [];
    return list.map((e) => {
          'id': e['id'],
          'name': e['name'] ?? '',
          'cover': coverFrom(e['coverImgUrl']),
          'playCount': e['playCount'] ?? 0,
          'trackCount': e['trackCount'] ?? 0,
        }).toList().cast<Map<String, dynamic>>();
  }

  /// 每日推荐歌曲（需要登录）。
  Future<List<Map<String, dynamic>>> dailySongs() async {
    final r = await _get('/api/v1/discovery/recommend/songs');
    final list = (r['recommend'] as List?) ?? const [];
    return list.map((e) => toTrack((e as Map).cast<String, dynamic>())).toList();
  }

  /// 最新音乐。
  Future<List<Map<String, dynamic>>> newSongs({int limit = 12}) async {
    final r = await _get('/api/personalized/newsong', {'limit': '$limit'});
    final list = (r['result'] as List?) ?? const [];
    return list.map((e) {
      final song = (e as Map)['song'] as Map? ?? e;
      return toTrack(song.cast<String, dynamic>());
    }).toList();
  }

  /// 私人漫游 / 心动模式（匿名时返回热门）。
  Future<List<Map<String, dynamic>>> personalFm() async {
    final r = await _get('/api/v1/radio/get');
    final list = (r['data'] as List?) ?? const [];
    if (list.isNotEmpty) {
      return list.map((e) => toTrack((e as Map).cast<String, dynamic>())).toList();
    }
    final hot = await toplists();
    if (hot.isEmpty) return const [];
    final detail = await playlistDetail((hot.first['id'] as num).toInt(), n: 30);
    return (detail['tracks'] as List).cast<Map<String, dynamic>>();
  }

  // ── 搜索 ────────────────────────────────────────────────────────────

  /// type: 1 单曲 / 10 专辑 / 100 艺人 / 1000 歌单
  Future<Map<String, dynamic>> search(String keyword, {int type = 1, int limit = 30, int offset = 0}) async {
    final r = await _get('/api/cloudsearch/pc', {
      's': keyword,
      'type': '$type',
      'limit': '$limit',
      'offset': '$offset',
      'total': 'true',
    });
    return (r['result'] as Map<String, dynamic>?) ?? const {};
  }

  // ── 详情 ────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> albumDetail(int id) async {
    final r = await _get('/api/v1/album/$id');
    final songs = ((r['songs'] as List?) ?? const []).map((e) => toTrack((e as Map).cast<String, dynamic>())).toList();
    final album = (r['album'] as Map?) ?? const {};
    return {
      'id': id,
      'name': album['name'] ?? (songs.isNotEmpty ? songs.first['album'] : ''),
      'cover': coverFrom(album['picUrl']),
      'description': album['description'] ?? '',
      'publishTime': album['publishTime'],
      'artist': (album['artist'] as Map?)?['name'] ?? (songs.isNotEmpty ? songs.first['artist'] : ''),
      'artistId': (album['artist'] as Map?)?['id'],
      'tracks': songs,
    };
  }

  Future<Map<String, dynamic>> artistDetail(int id) async {
    final r = await _get('/api/v1/artist/$id');
    final artist = (r['artist'] as Map?) ?? const {};
    final hot = await _get('/api/v1/artist/songs', {
      'id': '$id',
      'limit': '20',
      'offset': '0',
      'order': 'hot',
    });
    final albums = await _get('/api/artist/albums/$id', {'limit': '12', 'offset': '0', 'total': 'true'});
    return {
      'id': id,
      'name': artist['name'] ?? '',
      'cover': coverFrom(artist['cover'] ?? artist['picUrl']),
      'briefDesc': artist['briefDesc'] ?? '',
      'albumSize': artist['albumSize'] ?? 0,
      'musicSize': artist['musicSize'] ?? 0,
      'tracks': ((hot['songs'] as List?) ?? const [])
          .map((e) => toTrack((e as Map).cast<String, dynamic>()))
          .toList(),
      'albums': ((albums['hotAlbums'] as List?) ?? const [])
          .map((e) => {
                'id': e['id'],
                'name': e['name'] ?? '',
                'cover': coverFrom(e['picUrl']),
                'publishTime': e['publishTime'],
                'size': e['size'] ?? 0,
              })
          .toList(),
    };
  }

  /// 歌词：返回 (lrc, tlyric, yrc)
  Future<Map<String, String>> lyric(int songId) async {
    final r = await _get('/api/song/lyric', {
      'id': '$songId',
      'lv': '1',
      'kv': '1',
      'tv': '-1',
      'yv': '1',
    });
    return {
      'lrc': (r['lrc'] as Map?)?['lyric'] ?? '',
      'tlyric': (r['tlyric'] as Map?)?['lyric'] ?? '',
      'yrc': (r['yrc'] as Map?)?['lyric'] ?? '',
      'klyric': (r['klyric'] as Map?)?['lyric'] ?? '',
    };
  }

  /// 评论（热评优先）。
  Future<List<Map<String, dynamic>>> comments(String threadId, {int limit = 20}) async {
    final r = await _get('/api/v1/resource/comments/R_SO_4_$threadId', {
      'limit': '$limit',
      'offset': '0',
      'total': 'false',
    });
    final list = ((r['hotComments'] as List?) ?? const []) + ((r['comments'] as List?) ?? const []);
    return list.map((e) => {
          'user': (e['user'] as Map?)?['nickname'] ?? '',
          'avatar': (e['user'] as Map?)?['avatarUrl'] ?? '',
          'content': e['content'] ?? '',
          'likedCount': e['likedCount'] ?? 0,
          'time': e['time'],
        }).toList().cast<Map<String, dynamic>>();
  }

  // ── 播放 ────────────────────────────────────────────────────────────

  /// 直链。免登录时官方通道只对可免费播放的歌曲返回音频。
  /// 返回 null 表示该曲需要付费 / 版权受限。
  Future<String?> songUrl(int songId, {String level = 'exhigh'}) async {
    final r = await _get('/api/song/enhance/player/url/v1', {
      'ids': '[$songId]',
      'level': level,
      'encodeType': 'flac',
    });
    final data = (r['data'] as List?) ?? const [];
    if (data.isEmpty) return null;
    return data.first['url'] as String?;
  }

  // ── 账号 ────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> account() async {
    final r = await _get('/api/nuser/account/get');
    final profile = r['profile'] as Map?;
    if (profile == null) return null;
    return {
      'userId': profile['userId'],
      'nickname': profile['nickname'] ?? '',
      'avatar': profile['avatarUrl'] ?? '',
      'level': r['level'],
      'listenSongs': r['listenSongs'] ?? profile['listenSongs'] ?? 0,
      'follows': profile['follows'] ?? 0,
      'followeds': profile['followeds'] ?? 0,
    };
  }

  Future<List<Map<String, dynamic>>> userPlaylists(int uid) async {
    final r = await _get('/api/user/playlist', {'uid': '$uid', 'limit': '100'});
    final list = (r['playlist'] as List?) ?? const [];
    return list.map((e) => {
          'id': e['id'],
          'name': e['name'] ?? '',
          'cover': coverFrom(e['coverImgUrl']),
          'trackCount': e['trackCount'] ?? 0,
        }).toList().cast<Map<String, dynamic>>();
  }

  /// 扫码登录第一步：拿 unikey。
  Future<String?> qrUnikey() async {
    final r = await _post('/api/login/qrcode/unikey', {'type': '1'});
    return r['unikey'] as String?;
  }

  /// 轮询扫码状态：800 过期 / 801 等待扫码 / 802 待确认 / 803 成功
  Future<int> qrCheck(String key) async {
    final r = await _get('/api/login/qrcode/client/login', {'key': key, 'type': '1'});
    return (r['code'] as num?)?.toInt() ?? -1;
  }

  // ── 工具 ────────────────────────────────────────────────────────────

  static String coverFrom(dynamic url, {int size = 400}) {
    if (url == null) return '';
    var u = url.toString();
    if (u.isEmpty) return '';
    if (u.startsWith('http://')) u = u.replaceFirst('http://', 'https://');
    if (u.contains('?')) u = u.split('?').first;
    return '$u?param=$size}y$size';
  }

  static Map<String, dynamic> toTrack(Map<String, dynamic> t, [Map<String, dynamic>? privilege]) {
    final artists = (t['ar'] ?? t['artists']) as List?;
    final album = t['al'] ?? t['album'];
    final dt = t['dt'] ?? t['duration'] ?? 0;
    final st = privilege?['st'];
    return {
      'id': (t['id'] as num?)?.toInt() ?? 0,
      'name': t['name'] ?? '',
      'alias': (t['alia'] ?? t['alias'] ?? const []).isNotEmpty ? (t['alia'] ?? t['alias']).first : '',
      'artist': (artists ?? const []).map((a) => a['name'].toString()).join(', '),
      'artistIds': (artists ?? const []).map((a) => a['id']).toList(),
      'album': (album as Map?)?['name'] ?? '',
      'albumId': (album as Map?)?['id'],
      'cover': coverFrom((album as Map?)?['picUrl'] ?? (album as Map?)?['pic_str']),
      'duration': (dt as num).toInt(),
      'fee': t['fee'] ?? 0,
      'mv': t['mv'] ?? 0,
      'playable': st == null ? true : (st as num) >= 0,
      'pop': t['pop'] ?? t['popularity'] ?? 0,
    };
  }
}

class _CacheEntry {
  _CacheEntry(this.data, this.expiry);
  final dynamic data;
  final DateTime expiry;
  bool get expired => DateTime.now().isAfter(expiry);
}
