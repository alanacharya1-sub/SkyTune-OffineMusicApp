import 'package:flutter/material.dart';
import 'dart:ui'; // For ImageFilter
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import '../services/queue_manager.dart';

class NowPlayingScreen extends StatefulWidget {
  final SongModel? song; // Add song parameter
  final AudioPlayer audioPlayer; // Add audio player parameter

  const NowPlayingScreen({super.key, this.song, required this.audioPlayer});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double _progressValue = 0.35; // 35% progress for demo
  bool _isPlaying = false;
  double _volume = 0.8;
  bool _isFavorite = false;
  final QueueManager _queueManager = QueueManager(); // Add queue manager

  @override
  void initState() {
    super.initState();
    _initAudioPlayer();
  }

  @override
  void dispose() {
    // Don't dispose the audio player here as it's shared with the main app
    super.dispose();
  }

  Future<void> _initAudioPlayer() async {
    if (widget.song != null) {
      try {
        await widget.audioPlayer.setFilePath(widget.song!.data);
        await widget.audioPlayer.play();

        setState(() {
          _isPlaying = true;
        });

        // Listen to player state changes
        widget.audioPlayer.playerStateStream.listen((state) {
          if (mounted) {
            setState(() {
              _isPlaying = state.playing;
            });
          }
        });

        // Listen to progress changes
        widget.audioPlayer.positionStream.listen((duration) {
          if (mounted && widget.audioPlayer.duration != null) {
            final totalDuration = widget.audioPlayer.duration;
            if (totalDuration != null && totalDuration.inMilliseconds > 0) {
              final progress =
                  duration.inMilliseconds / totalDuration.inMilliseconds;
              if (mounted) {
                setState(() {
                  _progressValue = progress.clamp(0.0, 1.0);
                });
              }
            }
          }
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error playing song: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_isPlaying) {
        await widget.audioPlayer.pause();
      } else {
        await widget.audioPlayer.play();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error controlling playback: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _skipToNext() async {
    try {
      final nextSong = _queueManager.next();
      if (nextSong != null) {
        // Update the widget with the new song
        if (mounted) {
          setState(() {
            // Navigate to the new song
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/now_playing',
              (route) => route.isFirst,
              arguments: nextSong,
            );
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error skipping to next: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _skipToPrevious() async {
    try {
      final previousSong = _queueManager.previous();
      if (previousSong != null) {
        // Update the widget with the new song
        if (mounted) {
          setState(() {
            // Navigate to the new song
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/now_playing',
              (route) => route.isFirst,
              arguments: previousSong,
            );
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error skipping to previous: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _seekTo(double progress) async {
    try {
      final totalDuration = widget.audioPlayer.duration;
      if (totalDuration != null) {
        final seekPosition = Duration(
            milliseconds: (totalDuration.inMilliseconds * progress).toInt());
        await widget.audioPlayer.seek(seekPosition);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error seeking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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
                // Top bar
                _buildTopBar(),

                // Spacer to push content to center
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Album art
                        _buildAlbumArt(),

                        const SizedBox(height: 30),

                        // Song info
                        _buildSongInfo(),

                        const SizedBox(height: 20),

                        // Progress bar
                        _buildProgressBar(),

                        const SizedBox(height: 30),

                        // Playback controls
                        _buildPlaybackControls(),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // Bottom shadow
                _buildBottomShadow(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button
          TransparentButton(
            icon: Icons.arrow_back,
            onPressed: () {
              Navigator.of(context).pop();
            },
            size: 40,
          ),

          // Title
          Text(
            'Now Playing',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          // More options button
          TransparentButton(
            icon: Icons.more_vert,
            onPressed: () {
              _showOptionsMenu();
            },
            size: 40,
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumArt() {
    return Container(
      width: 250,
      height: 250,
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.2), // Semi-transparent
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: QueryArtworkWidget(
          id: widget.song?.id ?? 0,
          type: ArtworkType.AUDIO,
          artworkQuality: FilterQuality.high,
          artworkFit: BoxFit.cover,
          size: 250,
          keepOldArtwork: true,
          nullArtworkWidget: Icon(
            Icons.music_note,
            size: 80,
            color: Colors.white.withOpacity(0.7),
          ),
          errorBuilder: (context, error, stackTrace) {
            // Log the error for debugging
            print('Error loading artwork: $error');
            return Container(
              color: Colors.transparent,
              child: Icon(
                Icons.music_note,
                size: 80,
                color: Colors.white.withOpacity(0.7),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSongInfo() {
    return Column(
      children: [
        Text(
          widget.song?.title ?? 'Unknown Title',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          // Progress bar
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 5,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
              activeTrackColor: Color(0xFFE94057), // Pink
              inactiveTrackColor: Colors.white.withOpacity(0.2),
              thumbColor: Colors.white,
              overlayColor: Colors.white.withOpacity(0.3),
            ),
            child: Slider(
              value: _progressValue,
              onChanged: (value) {
                setState(() {
                  _progressValue = value;
                });
                _seekTo(value);
              },
            ),
          ),

          // Time labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(widget.audioPlayer.position),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
              Text(
                _formatDuration(widget.audioPlayer.duration ?? Duration.zero),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildPlaybackControls() {
    return Column(
      children: [
        // Favorite button (moved to be centered)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Favorite button
              TransparentButton(
                icon: _isFavorite ? Icons.favorite : Icons.favorite_border,
                onPressed: () {
                  setState(() {
                    _isFavorite = !_isFavorite;
                  });
                },
                size: 40,
              ),
            ],
          ),
        ),

        const SizedBox(height: 15),

        // Main playback controls
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Previous button
            TransparentButton(
              icon: Icons.skip_previous,
              onPressed: _skipToPrevious,
              size: 50,
            ),

            // Play/Pause button
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isPlaying
                    ? Colors.red.withOpacity(0.7) // Red when playing
                    : Colors.white.withOpacity(0.2), // White when paused
                border: Border.all(
                  color: _isPlaying
                      ? Colors.red.withOpacity(0.7)
                      : Colors.white.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: IconButton(
                icon: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 30,
                ),
                onPressed: _togglePlayPause,
              ),
            ),

            // Next button
            TransparentButton(
              icon: Icons.skip_next,
              onPressed: _skipToNext,
              size: 50,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomShadow() {
    return Container(
      height: 20,
    );
  }

  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: 320, // Increased from 300 to 320 to fix overflow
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
                leading: Icon(Icons.queue_music, color: Colors.white),
                title:
                    Text('Add to Queue', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  // Handle add to queue
                },
              ),
              ListTile(
                leading: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: Colors.white),
                title: Text(
                    _isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() {
                    _isFavorite = !_isFavorite;
                  });
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.share, color: Colors.white),
                title: Text('Share', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  // Handle share
                },
              ),
              ListTile(
                leading: Icon(Icons.equalizer, color: Colors.white),
                title: Text('Equalizer', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  // Handle equalizer
                },
              ),
              ListTile(
                leading: Icon(Icons.info, color: Colors.white),
                title: Text('Song Info', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  // Handle song info
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class TransparentButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final double size;

  const TransparentButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.2), // Semi-transparent
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          color: Colors.white,
          size: size * 0.4,
        ),
        onPressed: onPressed,
      ),
    );
  }
}
