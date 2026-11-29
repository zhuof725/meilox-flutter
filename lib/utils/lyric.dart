import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// 一行歌词。支持 LRC（行级）与 YRC（逐字）。
class LyricLine {
  LyricLine({
    required this.start,
    required this.text,
    this.end,
    this.translation = '',
    this.romanization = '',
    this.words = const [],
  });

  final Duration start;
  Duration? end;
  final String text;
  String translation;
  String romanization;
  final List<LyricWord> words;

  bool get isKaraoke => words.isNotEmpty;

  /// 当前播放位置下这一行已唱到的比例（0~1）
  double progress(Duration pos) {
    if (!isKaraoke || words.isEmpty) return 0;
    for (var i = words.length - 1; i >= 0; i--) {
      final w = words[i];
      if (pos >= w.start) {
        if (pos >= w.end) return 1;
        return (i + (pos - w.start).inMilliseconds / math.max(1, w.end.inMilliseconds - w.start.inMilliseconds)) / words.length;
      }
    }
    return 0;
  }
}

class LyricWord {
  LyricWord(this.start, this.end, this.text);
  final Duration start;
  final Duration end;
  final String text;
}

class LyricData {
  LyricData({required this.lines, this.hasKaraoke = false, this.offset = Duration.zero});

  final List<LyricLine> lines;
  final bool hasKaraoke;
  final Duration offset;

  bool get isEmpty => lines.isEmpty;

  /// 当前行索引（-1 表示还没开始）
  int indexAt(Duration pos) {
    final p = pos + offset;
    var lo = 0, hi = lines.length - 1, ans = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].start <= p) {
        ans = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return ans;
  }

  static LyricData empty() => LyricData(lines: const []);

  /// 解析：优先逐字（yrc），否则 LRC；叠加翻译、罗马音。
  static LyricData parse({String lrc = '', String tlyric = '', String yrc = '', String roman = ''}) {
    final translations = _parseLrcMap(tlyric);
    final romans = _parseLrcMap(roman);

    if (yrc.trim().isNotEmpty) {
      final lines = <LyricLine>[];
      for (final raw in const LineSplitter().convert(yrc)) {
        final m = RegExp(r'^\[(\d+),(\d+)\](.*)$').firstMatch(raw.trim());
        if (m == null) continue;
        final start = int.parse(m.group(1)!);
        final dur = int.parse(m.group(2)!);
        final words = <LyricWord>[];
        var cursor = start;
        for (final wm in RegExp(r'\((\d+),(\d+),\d+\)([^()]*)').allMatches(m.group(3)!)) {
          final ws = int.parse(wm.group(1)!);
          final wd = int.parse(wm.group(2)!);
          final txt = wm.group(3)!;
          if (txt.trim().isEmpty) {
            cursor = ws + wd;
            continue;
          }
          words.add(LyricWord(Duration(milliseconds: ws), Duration(milliseconds: ws + wd), txt));
          cursor = ws + wd;
        }
        final text = words.map((w) => w.text).join();
        if (text.trim().isEmpty) continue;
        lines.add(LyricLine(
          start: Duration(milliseconds: start),
          end: Duration(milliseconds: start + (dur > 0 ? dur : 4000)),
          text: text,
          words: words,
          translation: translations[_roundKey(start)] ?? '',
          romanization: romans[_roundKey(start)] ?? '',
        ));
      }
      if (lines.isNotEmpty) {
        _attachTranslations(lines, translations, romans);
        return LyricData(lines: lines, hasKaraoke: true);
      }
    }

    final lines = <LyricLine>[];
    for (final raw in const LineSplitter().convert(lrc)) {
      final m = RegExp(r'^\[(\d+):(\d+)[.:](\d+)\](.*)$').firstMatch(raw.trim());
      if (m == null) continue;
      final ms = int.parse(m.group(1)!) * 60000 + int.parse(m.group(2)!) * 1000 + int.parse(m.group(3)!.padRight(3, '0').substring(0, 3));
      final text = m.group(4)!.trim();
      if (text.isEmpty) continue;
      lines.add(LyricLine(
        start: Duration(milliseconds: ms),
        text: text,
        translation: translations[_roundKey(ms)] ?? '',
        romanization: romans[_roundKey(ms)] ?? '',
      ));
    }
    for (var i = 0; i < lines.length; i++) {
      lines[i].end = i + 1 < lines.length ? lines[i + 1].start : lines[i].start + const Duration(seconds: 5);
    }
    if (lines.isEmpty) return LyricData.empty();
    _attachTranslations(lines, translations, romans);
    return LyricData(lines: lines);
  }

  static void _attachTranslations(List<LyricLine> lines, Map<int, String> t, Map<int, String> r) {
    for (final l in lines) {
      if (l.translation.isEmpty) l.translation = t[_roundKey(l.start.inMilliseconds)] ?? '';
      if (l.romanization.isEmpty) l.romanization = r[_roundKey(l.start.inMilliseconds)] ?? '';
    }
  }

  static int _roundKey(int ms) => (ms ~/ 100) * 100;

  static Map<int, String> _parseLrcMap(String lrc) {
    final map = <int, String>{};
    if (lrc.trim().isEmpty) return map;
    for (final raw in const LineSplitter().convert(lrc)) {
      final m = RegExp(r'^\[(\d+):(\d+)[.:](\d+)\](.*)$').firstMatch(raw.trim());
      if (m == null) continue;
      final ms = int.parse(m.group(1)!) * 60000 + int.parse(m.group(2)!) * 1000 + int.parse(m.group(3)!.padRight(3, '0').substring(0, 3));
      final text = m.group(4)!.trim();
      if (text.isNotEmpty) map[_roundKey(ms)] = (map[_roundKey(ms)] == null || map[_roundKey(ms)]!.isEmpty) ? text : map[_roundKey(ms)]!;
    }
    return map;
  }
}
