import 'package:flutter/material.dart';
import 'dart:ui'; // For ImageFilter
import '../widgets/mini_player.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import '../services/favorite_manager.dart';
import '../services/queue_manager.dart';

class HomeScreen extends StatefulWidget {
  final AudioPlayer audioPlayer; // Add audio player instance

  const HomeScreen({super.key, required this.audioPlayer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0; // 0 = All Songs, 1 = Favorites, 2 = Playlist
  late PageController _pageController;
  bool _isPlaying = false; // Track if a song is currently playing
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final FavoriteManager _favoriteManager =
      FavoriteManager(); // Add favorite manager
  final QueueManager _queueManager = QueueManager(); // Add queue manager

  // Lists to store songs
  List<SongModel> _allSongs = [];
  List<SongModel> _playlistSongs = [];

  // Playlist management
  List<Playlist> _playlists = [];

  // Add a variable to store the currently playing song
  SongModel? _currentSong;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _requestPermissionsAndLoadSongs();

    // Listen to player state changes
    widget.audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissionsAndLoadSongs() async {
    // Request audio permission
    var status = await Permission.audio.request();

    if (status == PermissionStatus.granted) {
      // Load songs from device
      await _loadSongsFromDevice();
    } else {
      // Show a message to the user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permission denied. Cannot access music library.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadSongsFromDevice() async {
    try {
      // Get all songs from device
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      // Filter out auto-backup and auto-playlist files
      final filteredSongs = songs.where((song) {
        final title = song.title?.toLowerCase() ?? '';
        final data = song.data.toLowerCase();

        // Filter out backup files
        if (title.contains('backup') || title.contains('autobackup')) {
          return false;
        }

        // Filter out playlist files
        if (title.contains('playlist') || title.contains('autoplaylist')) {
          return false;
        }

        // Filter out files from backup directories
        if (data.contains('/backup/') ||
            data.contains('\\backup\\') ||
            data.contains('/.backup/') ||
            data.contains('\\.backup\\')) {
          return false;
        }

        // Filter out temporary files
        if (data.endsWith('.tmp') || data.endsWith('.temp')) {
          return false;
        }

        return true;
      }).toList();

      setState(() {
        _allSongs = filteredSongs;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading songs: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onCategorySelected(int index) {
    setState(() {
      _currentIndex = index;
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  // Method to update play state
  void _updatePlayState(bool isPlaying, [SongModel? song]) {
    setState(() {
      _isPlaying = isPlaying;
      if (song != null) {
        _currentSong = song;
        // Set the queue to all songs and jump to the selected song
        _queueManager.setQueue(_allSongs);
        final index = _allSongs.indexOf(song);
        if (index != -1) {
          _queueManager.jumpToIndex(index);
        }
        // Play the song
        _playSong(song);
      }
    });
  }

  Future<void> _playSong(SongModel song) async {
    try {
      // Check if the file exists
      if (song.data == null || song.data.isEmpty) {
        throw Exception('Song file path is empty or null');
      }

      // Play the song directly with the audio player
      await widget.audioPlayer.setFilePath(song.data);
      await widget.audioPlayer.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Error playing song: ${e.toString().split(':').first}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Favorite management methods
  void _addSongToFavorites(SongModel song) {
    setState(() {
      _favoriteManager.addSong(song);
    });
  }

  void _removeSongFromFavorites(SongModel song) {
    setState(() {
      _favoriteManager.removeSong(song);
    });
  }

  bool _isSongInFavorites(SongModel song) {
    return _favoriteManager.isSongInFavorites(song);
  }

  // Playlist management methods
  void _createPlaylist(String name) {
    setState(() {
      _playlists.add(Playlist(name: name, songs: []));
    });
  }

  void _addSongToPlaylist(int playlistIndex, SongModel song) {
    setState(() {
      _playlists[playlistIndex].songs.add(song);
    });
  }

  void _removeSongFromPlaylist(int playlistIndex, SongModel song) {
    setState(() {
      _playlists[playlistIndex].songs.remove(song);
    });
  }

  void _deletePlaylist(int playlistIndex) {
    setState(() {
      _playlists.removeAt(playlistIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Background image with glass translucent effect
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/background/background2.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
              child: Container(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
          // Content
          SafeArea(
            child: Column(
              children: [
                // Top bar with search and menu icons (reduced padding)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // App title
                      const Text(
                        'SkyTune',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      // Search and menu icons
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.search,
                              color: Colors.white.withOpacity(0.9),
                              size: 28,
                            ),
                            onPressed: () {
                              // Navigate to search screen
                              Navigator.pushNamed(context, '/search');
                            },
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(
                              Icons.settings,
                              color: Colors.white.withOpacity(0.9),
                              size: 28,
                            ),
                            onPressed: () {
                              // Navigate to settings screen
                              Navigator.pushNamed(context, '/settings');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Category selection (All Songs, Favorites, Playlist)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      _buildCategoryButton('All Songs', 0),
                      const SizedBox(width: 12),
                      _buildCategoryButton('Favorites', 1),
                      const SizedBox(width: 12),
                      _buildCategoryButton('Playlist', 2),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Content area with page view
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    children: [
                      // All Songs tab
                      _buildSongsList(_allSongs),
                      // Favorites tab
                      _buildSongsList(_favoriteManager.favoriteSongs),
                      // Playlist tab
                      _buildPlaylistView(),
                    ],
                  ),
                ),

                // Mini player (only show when a song is playing)
                if (_currentSong != null)
                  MiniPlayer(
                    currentSong: _currentSong,
                    audioPlayer: widget.audioPlayer, // Pass the audio player
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryButton(String label, int index) {
    return GestureDetector(
      onTap: () => _onCategorySelected(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          color: _currentIndex == index
              ? Colors.white.withOpacity(0.2)
              : Colors.white.withOpacity(0.1),
          border: Border.all(
            color: _currentIndex == index
                ? Colors.white.withOpacity(0.4)
                : Colors.white.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight:
                _currentIndex == index ? FontWeight.bold : FontWeight.normal,
            color: Colors.white.withOpacity(0.9),
          ),
        ),
      ),
    );
  }

  Widget _buildSongsList(List<SongModel> songs) {
    if (songs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.music_note,
              size: 48,
              color: Colors.white.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No songs found',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add music to your device to get started',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _requestPermissionsAndLoadSongs,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        final isFavorite = _isSongInFavorites(song);

        return GlassSongTile(
          title: song.title ?? 'Unknown Title',
          song: song,
          audioPlayer: widget.audioPlayer,
          onPlay: (song) => _updatePlayState(true, song),
          onAddToFavorites: _addSongToFavorites,
          onRemoveFromFavorites: _removeSongFromFavorites,
          isFavorite: isFavorite,
          onTap: () async {
            // Play the song first and wait for it to start
            try {
              // Check if the file exists
              if (song.data == null || song.data.isEmpty) {
                throw Exception('Song file path is empty or null');
              }

              await widget.audioPlayer.setFilePath(song.data);
              await widget.audioPlayer.play();
              // Update the play state
              _updatePlayState(true, song);
              // Then navigate to Now Playing screen with the selected song
              if (mounted) {
                Navigator.pushNamed(
                  context,
                  '/now_playing',
                  arguments: song, // Pass the selected song
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Error playing song: ${e.toString().split(':').first}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
        );
      },
    );
  }

  Widget _buildPlaylistView() {
    return Column(
      children: [
        // Create playlist button
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: _showCreatePlaylistDialog,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Create Playlist',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        // Playlist list
        Expanded(
          child: _playlists.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.playlist_play,
                        size: 48,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No playlists yet',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create your first playlist to get started',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: _playlists.length,
                  itemBuilder: (context, index) {
                    return _buildPlaylistTile(_playlists[index], index);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPlaylistTile(Playlist playlist, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: Colors.white.withOpacity(0.1),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withOpacity(0.2),
          ),
          child: Icon(
            Icons.playlist_play,
            color: Colors.white.withOpacity(0.7),
            size: 30,
          ),
        ),
        title: Text(
          playlist.name,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          '${playlist.songs.length} songs',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        trailing: IconButton(
          icon: Icon(Icons.more_vert, color: Colors.white),
          onPressed: () => _showPlaylistOptions(index),
        ),
        onTap: () => _showPlaylistSongs(index),
      ),
    );
  }

  void _showCreatePlaylistDialog() {
    TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text('Create Playlist', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: nameController,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Playlist Name',
              labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  _createPlaylist(nameController.text);
                  Navigator.pop(context);
                }
              },
              child: Text('Create', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _showPlaylistOptions(int playlistIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            color: Colors.grey[900],
          ),
          child: Column(
            children: [
              Container(
                height: 4,
                width: 40,
                margin: EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
              ListTile(
                leading: Icon(Icons.edit, color: Colors.white),
                title: Text('Rename', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showRenamePlaylistDialog(playlistIndex);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete, color: Colors.white),
                title: Text('Delete', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _deletePlaylist(playlistIndex);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRenamePlaylistDialog(int playlistIndex) {
    TextEditingController nameController =
        TextEditingController(text: _playlists[playlistIndex].name);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text('Rename Playlist', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: nameController,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Playlist Name',
              labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  setState(() {
                    _playlists[playlistIndex].name = nameController.text;
                  });
                  Navigator.pop(context);
                }
              },
              child: Text('Save', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _showPlaylistSongs(int playlistIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            color: Colors.grey[900],
          ),
          child: Column(
            children: [
              Container(
                height: 4,
                width: 40,
                margin: EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _playlists[playlistIndex].name,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Expanded(
                child: _playlists[playlistIndex].songs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.music_note,
                              size: 48,
                              color: Colors.white.withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No songs in this playlist',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        itemCount: _playlists[playlistIndex].songs.length,
                        itemBuilder: (context, index) {
                          final song = _playlists[playlistIndex].songs[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              color: Colors.white.withOpacity(0.1),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1.5,
                              ),
                            ),
                            child: ListTile(
                              title: Text(
                                song.title ?? 'Unknown Title',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.delete, color: Colors.white),
                                onPressed: () {
                                  _removeSongFromPlaylist(playlistIndex, song);
                                },
                              ),
                              onTap: () {
                                // Play the song
                                _updatePlayState(true, song);
                                Navigator.pop(
                                    context); // Close the bottom sheet
                                // Navigate to Now Playing screen with the selected song
                                Navigator.pushNamed(
                                  context,
                                  '/now_playing',
                                  arguments: song,
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _showAddSongsToPlaylistDialog(playlistIndex);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Add Songs'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddSongsToPlaylistDialog(int playlistIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            color: Colors.grey[900],
          ),
          child: Column(
            children: [
              Container(
                height: 4,
                width: 40,
                margin: EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Add Songs to ${_playlists[playlistIndex].name}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: _allSongs.length,
                  itemBuilder: (context, index) {
                    final song = _allSongs[index];
                    final bool isAlreadyInPlaylist =
                        _playlists[playlistIndex].songs.contains(song);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        color: Colors.white.withOpacity(0.1),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          song.title ?? 'Unknown Title',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isAlreadyInPlaylist
                            ? Icon(Icons.check, color: Colors.green)
                            : null,
                        onTap: isAlreadyInPlaylist
                            ? null
                            : () {
                                _addSongToPlaylist(playlistIndex, song);
                                Navigator.pop(context);
                              },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Custom glassmorphism widgets
class GlassContainer extends StatelessWidget {
  final double? width;
  final double? height;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const GlassContainer({
    super.key,
    this.width,
    this.height,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: Colors.white.withOpacity(0.1), // Semi-transparent
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: child,
    );
  }
}

class GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const GlassButton({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 40, // Reduced from 50 to 40
        height: 40, // Reduced from 50 to 40
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          color: Colors.white.withOpacity(0.1),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 20, // Reduced from 24 to 20
        ),
      ),
    );
  }
}

class GlassCollectionCard extends StatelessWidget {
  final String title;
  final String songs;

  const GlassCollectionCard({
    super.key,
    required this.title,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: Colors.white.withOpacity(0.1),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Album art placeholder
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withOpacity(0.2),
            ),
            child: Icon(
              Icons.album,
              color: Colors.white.withOpacity(0.7),
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          Text(
            songs,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class GlassSongTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final SongModel song;
  final AudioPlayer audioPlayer;
  final Function(SongModel) onPlay;
  final Function(SongModel) onAddToFavorites;
  final Function(SongModel) onRemoveFromFavorites;
  final bool isFavorite;

  const GlassSongTile({
    super.key,
    required this.title,
    required this.onTap,
    required this.song,
    required this.audioPlayer,
    required this.onPlay,
    required this.onAddToFavorites,
    required this.onRemoveFromFavorites,
    required this.isFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
            minHeight: 60), // Use constraints instead of fixed height
        margin: const EdgeInsets.only(bottom: 8), // Add spacing between songs
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 8), // Add vertical padding
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          color: Colors.white.withOpacity(0.1),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // Song info
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // 3-dot menu button with proper constraints
            ConstrainedBox(
              constraints: BoxConstraints.tightFor(width: 40, height: 40),
              child: IconButton(
                icon: Icon(
                  Icons.more_vert,
                  color: Colors.white,
                  size: 24,
                ),
                onPressed: () {
                  // Show menu options
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (BuildContext context) {
                      return Container(
                        height:
                            250, // Increased height to accommodate all options
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(32)),
                          color: Colors.grey[900],
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 4,
                              width: 40,
                              margin: EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: Colors.white.withOpacity(0.3),
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ListTile(
                                      leading: Icon(Icons.play_arrow,
                                          color: Colors.white),
                                      title: Text('Play',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      onTap: () {
                                        Navigator.pop(context);
                                        onPlay(song);
                                      },
                                    ),
                                    ListTile(
                                      leading: Icon(Icons.queue_music,
                                          color: Colors.white),
                                      title: Text('Add to Queue',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      onTap: () {
                                        Navigator.pop(context);
                                      },
                                    ),
                                    ListTile(
                                      leading: Icon(
                                          isFavorite
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: Colors.white),
                                      title: Text(
                                          isFavorite
                                              ? 'Remove from Favorites'
                                              : 'Add to Favorites',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      onTap: () {
                                        Navigator.pop(context);
                                        if (isFavorite) {
                                          onRemoveFromFavorites(song);
                                        } else {
                                          onAddToFavorites(song);
                                        }
                                      },
                                    ),
                                    ListTile(
                                      leading:
                                          Icon(Icons.edit, color: Colors.white),
                                      title: Text('Edit Song',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      onTap: () {
                                        Navigator.pop(context);
                                        // Show edit dialog
                                        // _showEditDialog(context, title, artist);
                                      },
                                    ),
                                    ListTile(
                                      leading: Icon(Icons.delete,
                                          color: Colors.white),
                                      title: Text('Delete Song',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      onTap: () {
                                        Navigator.pop(context);
                                        // Show delete confirmation
                                        // _showDeleteConfirmation(context, title);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Playlist model
class Playlist {
  String name;
  List<SongModel> songs;

  Playlist({required this.name, required this.songs});
}
