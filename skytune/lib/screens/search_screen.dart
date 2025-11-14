import 'package:flutter/material.dart';
import 'dart:ui'; // For ImageFilter
import 'package:permission_handler/permission_handler.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import '../services/favorite_manager.dart';
import '../services/queue_manager.dart';

class SearchScreen extends StatefulWidget {
  final AudioPlayer audioPlayer; // Add audio player parameter

  const SearchScreen({super.key, required this.audioPlayer});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<SongModel> _searchResults = [];
  List<SongModel> _allSongs = [];
  final FavoriteManager _favoriteManager =
      FavoriteManager(); // Add favorite manager
  final QueueManager _queueManager = QueueManager(); // Add queue manager
  bool _isSearching = false;
  final OnAudioQuery _audioQuery = OnAudioQuery();

  @override
  void initState() {
    super.initState();
    _loadAllSongs();
    _searchController.addListener(() {
      _performSearch(_searchController.text);
    });
  }

  Future<void> _loadAllSongs() async {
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

  Future<void> _playSong(SongModel song) async {
    try {
      // Check if the file exists
      if (song.data == null || song.data.isEmpty) {
        throw Exception('Song file path is empty or null');
      }

      // Play the song using the shared audio player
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

  void _performSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // Simulate search delay
    Future.delayed(Duration(milliseconds: 300), () {
      final results = _allSongs.where((song) {
        final title = (song.title ?? '').toLowerCase();
        final artist = (song.artist ?? '').toLowerCase();
        final search = query.toLowerCase();
        return title.contains(search) || artist.contains(search);
      }).toList();

      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      // Back button
                      IconButton(
                        icon: Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                      const SizedBox(width: 8),
                      // Search field
                      Expanded(
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Search songs, artists...',
                              hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.7)),
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Search results
                Expanded(
                  child: _isSearching
                      ? Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : _searchResults.isEmpty &&
                              _searchController.text.isNotEmpty
                          ? Center(
                              child: Text(
                                'No results found',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 16),
                              ),
                            )
                          : _searchController.text.isEmpty
                              ? _buildSuggestions()
                              : _buildSearchResults(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    // Show recent searches or popular suggestions
    final suggestions = [
      // Removed sample suggestions
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggestions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // Removed sample suggestions
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final song = _searchResults[index];
        return _buildSongTile(song);
      },
    );
  }

  Widget _buildSongTile(SongModel song) {
    // Change parameter to SongModel
    final isFavorite = _isSongInFavorites(song);

    return GestureDetector(
      onTap: () async {
        // Play the song first and wait for it to start
        try {
          // Check if the file exists
          if (song.data == null || song.data.isEmpty) {
            throw Exception('Song file path is empty or null');
          }

          await widget.audioPlayer.setFilePath(song.data);
          await widget.audioPlayer.play();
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
      child: Container(
        constraints: const BoxConstraints(
            minHeight: 60), // Use constraints instead of fixed height
        margin: const EdgeInsets.only(bottom: 8),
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title ?? 'Unknown Title', // Use song.title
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
            ),

            // 3-dot menu button
            IconButton(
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
                          300, // Increased height to accommodate all options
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
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () async {
                                      Navigator.pop(context);
                                      // Play the song using the shared audio player
                                      try {
                                        // Check if the file exists
                                        if (song.data == null ||
                                            song.data.isEmpty) {
                                          throw Exception(
                                              'Song file path is empty or null');
                                        }

                                        await widget.audioPlayer
                                            .setFilePath(song.data);
                                        await widget.audioPlayer.play();
                                        // Update the play state in the parent screen
                                        // We can't directly update the parent state here
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Error playing song: ${e.toString().split(':').first}'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                  ListTile(
                                    leading: Icon(Icons.queue_music,
                                        color: Colors.white),
                                    title: Text('Add to Queue',
                                        style: TextStyle(color: Colors.white)),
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
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () {
                                      Navigator.pop(context);
                                      if (isFavorite) {
                                        _removeSongFromFavorites(song);
                                      } else {
                                        _addSongToFavorites(song);
                                      }
                                    },
                                  ),
                                  ListTile(
                                    leading:
                                        Icon(Icons.edit, color: Colors.white),
                                    title: Text('Edit Song',
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () {
                                      Navigator.pop(context);
                                      // Show edit dialog
                                      _showEditDialog(
                                          context,
                                          song.title ?? 'Unknown Title',
                                          song.artist ?? 'Unknown Artist');
                                    },
                                  ),
                                  ListTile(
                                    leading:
                                        Icon(Icons.delete, color: Colors.white),
                                    title: Text('Delete Song',
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () {
                                      Navigator.pop(context);
                                      // Show delete confirmation
                                      _showDeleteConfirmation(context,
                                          song.title ?? 'Unknown Title');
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
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, String title, String artist) {
    TextEditingController titleController = TextEditingController(text: title);
    TextEditingController artistController =
        TextEditingController(text: artist);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            color: Colors.grey[900],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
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
                Text(
                  'Edit Song',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Title',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: artistController,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Artist',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[700],
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        // Handle save
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, String title) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text('Delete Song', style: TextStyle(color: Colors.white)),
          content: Text('Are you sure you want to delete "$title"?',
              style: TextStyle(color: Colors.white)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () {
                // Handle delete
                Navigator.pop(context);
              },
              child: Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}
