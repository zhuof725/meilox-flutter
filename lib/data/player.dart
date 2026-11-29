import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/api.dart';
import '../data/source_api.dart';

enum PlayRepeat { off, all, one }

/// 全局播放状态（相当于 MeiloX 的 PlayerConnection + QueueManager）。
class PlayerEngine extends ChangeNotifier {
  PlayerEngine._();
  static final PlayerEngine instance = PlayerEngine._();

  final AudioPlayer player = AudioPlayer();
  final List<Map<String, dynamic>> queue = [];
  int _index = -1;
  int fromIndex = 0;

  /// 队列来源（歌单/专辑名），显示在播放器的「继续播放 · 来自 …」。
  String queueSource = '';
  bool shuffle = false;
  PlayRepeat repeat = PlayRepeat.all;
  String quality = '320k';

  final List<Map<String, dynamic>> history = [];
  final Set<int> liked = {};

  String? _url;
  bool _resolving = false;

  int get index => _index;
  Map<String, dynamic>? get current => (_index >= 0 && _index < queue.length) ? queue[_index] : null;
  int? get currentId => current?['id'] as int?;
  bool get isPlaying => player.playing;
  bool get resolving => _resolving;
  Duration get position => player.position;
  Duration get duration => player.duration ?? Duration(milliseconds: (current?['duration'] as int?) ?? 0);

  /// 当前歌曲是否成功拿到音频（付费/版权受限时为 false）。
  bool get playable => _url != null;
  String? get error => (_lastError == null || _timeoutCancelled) ? null : _lastError;
  String? _lastError;

  Stream<Duration> get positionStream => player.positionStream;
  /// just_audio 的 PlayerState 与 Flutter 的 PlayerState 同名，外部用 playerStateStream 自行监听。
  Stream<Object?> get playerStateStream => player.playerStateStream;
  Stream<Duration?> get durationStream => player.durationStream;

  static const _timeout = Duration(seconds: 10);
  bool _timeoutCancelled = false;
  Timer? _fallbackTimer;

  PlayerEngine() {
    player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) _onCompleted();
      notifyListeners();
    });
  }

  /// 让底栏 / 迷你播放器等共享监听者重新构建。
  void notify() => notifyListeners();

  void setQuality(String q) {
    quality = q;
    SourceApi.instance.clear();
    if (current != null) _load(currentId!, restart: true);
  }

  /// 播放整个列表，从 [start] 开始。
  Future<void> playList(List<Map<String, dynamic>> tracks, {int start = 0, String source = ''}) async {
    queue
      ..clear()
      ..addAll(tracks);
    if (queue.isEmpty) return;
    fromIndex = start;
    queueSource = source;
    if (shuffle) {
      final first = queue.removeAt(start);
      queue.shuffle(Random());
      queue.insert(0, first);
      _index = 0;
    } else {
      _index = start;
    }
    await _load(currentId!, restart: true);
  }

  /// 插队播放单曲。
  Future<void> playTrack(Map<String, dynamic> track, {String source = ''}) async {
    final existing = queue.indexWhere((t) => t['id'] == track['id']);
    if (existing >= 0) {
      _index = existing;
    } else {
      queue.insert(_index < 0 ? 0 : _index + 1, track);
      _index = _index < 0 ? 0 : _index + 1;
    }
    queueSource = source.isEmpty ? queueSource : source;
    await _load(track['id'] as int, restart: true);
  }

  Future<void> next() async {
    if (queue.isEmpty) return;
    if (repeat == PlayRepeat.one) return _load(currentId!, restart: true);
    if (_index + 1 >= queue.length) {
      if (repeat == PlayRepeat.off) {
        await player.pause();
        return;
      }
      _index = 0;
    } else {
      _index++;
    }
    await _load(currentId!, restart: true);
  }

  Future<void> previous() async {
    if (queue.isEmpty) return;
    if (player.position.inSeconds > 3) {
      await player.seek(Duration.zero);
      return;
    }
    _index = _index <= 0 ? queue.length - 1 : _index - 1;
    await _load(currentId!, restart: true);
  }

  Future<void> togglePlay() async {
    if (current == null) return;
    if (_url == null) {
      await _load(currentId!, restart: true);
      return;
    }
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> seek(Duration d) => player.seek(d);

  void toggleLike(int id) {
    if (!liked.remove(id)) liked.add(id);
    notifyListeners();
  }

  bool isLiked(int? id) => id != null && liked.contains(id);

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    // off → all → one → off
    repeat = PlayRepeat.values[(repeat.index + 1) % PlayRepeat.values.length];
    player.setLoopMode(repeat == PlayRepeat.one ? LoopMode.one : LoopMode.off);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (queue.length <= 1) return;
    final wasCurrent = index == _index;
    queue.removeAt(index);
    if (index < _index) _index--;
    if (wasCurrent) _load(currentId!, restart: true);
    notifyListeners();
  }

  Future<void> _onCompleted() async {
    if (repeat == PlayRepeat.one) {
      await player.seek(Duration.zero);
      await player.play();
      return;
    }
    // 列表循环/顺序
    if (_index + 1 < queue.length || repeat == PlayRepeat.all) {
      await next();
    } else {
      await player.pause();
    }
  }

  Future<void> _load(int songId, {bool restart = false}) async {
    _resolving = true;
    _url = null;
    _lastError = null;
    _timeoutCancelled = false;
    notifyListeners();

    final track = current;
    if (track != null && history.lastOrNull?['id'] != songId) {
      history.insert(0, track);
      if (history.length > 100) history.removeLast();
    }

    String? url = await SourceApi.instance.resolve(songId, quality: quality);
    url ??= await NeteaseApi.instance.songUrl(songId, level: 'exhigh');
    if (_index < 0 || currentId != songId) return; // 用户已经切歌

    _url = url;
    if (url == null) {
      _resolving = false;
      _lastError = '该歌曲暂时无法播放';
      notifyListeners();
      return;
    }
    try {
      await player.setUrl(url);
      _resolving = false;
      if (restart) await player.play();
    } catch (e) {
      _resolving = false;
      _lastError = '播放失败';
    }
    notifyListeners();
  }
}

extension _LastOrNull<T> on List<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
