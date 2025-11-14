import 'package:on_audio_query/on_audio_query.dart';

class QueueManager {
  static final QueueManager _instance = QueueManager._internal();
  List<SongModel> _queue = [];
  int _currentIndex = -1;

  factory QueueManager() {
    return _instance;
  }

  QueueManager._internal();

  List<SongModel> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  SongModel? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _queue.length
          ? _queue[_currentIndex]
          : null;

  void setQueue(List<SongModel> songs, [int initialIndex = 0]) {
    _queue = List.from(songs);
    _currentIndex = initialIndex.clamp(0, _queue.length - 1);
  }

  void addToQueue(SongModel song) {
    _queue.add(song);
    if (_currentIndex == -1) {
      _currentIndex = 0;
    }
  }

  void addToQueueAtPosition(SongModel song, int position) {
    if (position >= 0 && position <= _queue.length) {
      _queue.insert(position, song);
      if (_currentIndex >= position) {
        _currentIndex++;
      }
    }
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      _queue.removeAt(index);
      if (_currentIndex >= index) {
        _currentIndex = (_currentIndex - 1).clamp(-1, _queue.length - 1);
      }
    }
  }

  SongModel? next() {
    if (_queue.isEmpty) return null;

    _currentIndex = (_currentIndex + 1) % _queue.length;
    return _queue[_currentIndex];
  }

  SongModel? previous() {
    if (_queue.isEmpty) return null;

    _currentIndex = (_currentIndex - 1 + _queue.length) % _queue.length;
    return _queue[_currentIndex];
  }

  SongModel? jumpToIndex(int index) {
    if (index >= 0 && index < _queue.length) {
      _currentIndex = index;
      return _queue[_currentIndex];
    }
    return null;
  }

  void clearQueue() {
    _queue.clear();
    _currentIndex = -1;
  }

  bool get hasNext => _queue.isNotEmpty && _queue.length > 1;
  bool get hasPrevious => _queue.isNotEmpty && _queue.length > 1;
}
