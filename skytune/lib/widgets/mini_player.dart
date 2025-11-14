import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import '../services/queue_manager.dart';

class MiniPlayer extends StatefulWidget {
  final SongModel? currentSong; // Add current song parameter
  final AudioPlayer audioPlayer; // Add audio player parameter

  const MiniPlayer({super.key, this.currentSong, required this.audioPlayer});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  bool _isPlaying = false;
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
    // Listen to player state changes
    widget.audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
        });
      }
    });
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
        // Play the next song
        await widget.audioPlayer.setFilePath(nextSong.data);
        await widget.audioPlayer.play();

        // Navigate to Now Playing screen with the next song
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/now_playing',
            (route) => route.isFirst,
            arguments: nextSong,
          );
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
        // Play the previous song
        await widget.audioPlayer.setFilePath(previousSong.data);
        await widget.audioPlayer.play();

        // Navigate to Now Playing screen with the previous song
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/now_playing',
            (route) => route.isFirst,
            arguments: previousSong,
          );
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

  @override
  Widget build(BuildContext context) {
    // Don't show mini player if there's no song
    if (widget.currentSong == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
      child: Container(
        height: 60,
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
            // Song thumbnail
            Container(
              width: 45,
              height: 45,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                // Changed to circular shape
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.2),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: ClipOval(
                child: QueryArtworkWidget(
                  id: widget.currentSong?.id ?? 0,
                  type: ArtworkType.AUDIO,
                  artworkQuality: FilterQuality.high,
                  artworkFit: BoxFit.cover,
                  size: 45,
                  keepOldArtwork: true,
                  nullArtworkWidget: Icon(
                    Icons.music_note,
                    size: 20,
                    color: Colors.white.withOpacity(0.7),
                  ),
                  errorBuilder: (context, error, stackTrace) {
                    // Log the error for debugging
                    print('Error loading mini player artwork: $error');
                    return Icon(
                      Icons.music_note,
                      size: 20,
                      color: Colors.white.withOpacity(0.7),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Song info with tap gesture to open Now Playing
            Expanded(
              child: GestureDetector(
                onTap: () {
                  // Navigate to Now Playing screen with the current song
                  Navigator.pushNamed(
                    context,
                    '/now_playing',
                    arguments: widget.currentSong, // Pass the current song
                  );
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.currentSong?.title ?? 'Unknown Title',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            // Mini player controls (moved to the right side)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.skip_previous,
                    size: 20,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  onPressed: _skipToPrevious,
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: _togglePlayPause,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isPlaying
                          ? Colors.red.withOpacity(0.7)
                          : Colors.white.withOpacity(0.1),
                      border: Border.all(
                        color: _isPlaying
                            ? Colors.red.withOpacity(0.7)
                            : Colors.white.withOpacity(0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(
                    Icons.skip_next,
                    size: 20,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  onPressed: _skipToNext,
                ),
                const SizedBox(width: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
