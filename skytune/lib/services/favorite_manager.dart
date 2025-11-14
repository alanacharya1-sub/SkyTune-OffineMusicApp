import 'package:on_audio_query/on_audio_query.dart';

class FavoriteManager {
  static final FavoriteManager _instance = FavoriteManager._internal();
  final List<SongModel> _favoriteSongs = [];

  factory FavoriteManager() {
    return _instance;
  }

  FavoriteManager._internal();

  List<SongModel> get favoriteSongs => List.unmodifiable(_favoriteSongs);

  void addSong(SongModel song) {
    if (!_favoriteSongs.contains(song)) {
      _favoriteSongs.add(song);
    }
  }

  void removeSong(SongModel song) {
    _favoriteSongs.remove(song);
  }

  bool isSongInFavorites(SongModel song) {
    return _favoriteSongs.contains(song);
  }

  void toggleFavorite(SongModel song) {
    if (isSongInFavorites(song)) {
      removeSong(song);
    } else {
      addSong(song);
    }
  }
}
