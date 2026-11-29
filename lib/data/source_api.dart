import 'dart:convert';
import 'dart:io';

import 'api_key.dart';

/// 「聆澜音源」播放直链服务（LX Music 音源脚本同款接口）。
///
/// 原版 MeiloX 用插件里的加密 transport 从网易云官方取地址；本复刻为了让
/// 所有歌曲都能完整播放，走同一个社区音源服务。密钥用 `--dart-define=LXD_API_KEY=...`
/// 注入，不写进仓库。
class SourceApi {
  SourceApi._();
  static final SourceApi instance = SourceApi._();

  static const String _apiUrl = String.fromEnvironment(
    'LXD_API_URL',
    defaultValue: 'https://source.shiqianjiang.cn/api',
  );
  /// 优先 `--dart-define`，否则用个人构建内置的个人密钥。
  static String get _apiKey => const String.fromEnvironment('LXD_API_KEY').isNotEmpty
      ? const String.fromEnvironment('LXD_API_KEY')
      : kBuiltinSourceKey;

  static bool get configured => _apiKey.isNotEmpty;

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15);
  final Map<String, _Url> _cache = {};

  /// 音质档位：128k / 320k / flac / flac24bit / hires / atmos / master
  Future<String?> resolve(int songId, {String quality = '320k'}) async {
    if (!configured) return null;
    final key = '$songId/$quality';
    final hit = _cache[key];
    if (hit != null && !hit.expired) return hit.url;
    try {
      final uri = Uri.parse('$_apiUrl/music/url').replace(queryParameters: {
        'source': 'wy',
        'songId': '$songId',
        'quality': quality,
      });
      final req = await _client.getUrl(uri);
      req.headers.set('X-API-Key', _apiKey);
      req.headers.set('User-Agent', 'Mozilla/5.0');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final url = data['url'] as String?;
      if (url == null || url.isEmpty) return null;
      // 直链带 expi 参数，保守按 30 分钟缓存。
      _cache[key] = _Url(url, DateTime.now().add(const Duration(minutes: 30)));
      return url;
    } catch (_) {
      return hit?.url;
    }
  }

  void clear() => _cache.clear();
}

class _Url {
  _Url(this.url, this.expiry);
  final String url;
  final DateTime expiry;
  bool get expired => DateTime.now().isAfter(expiry);
}
