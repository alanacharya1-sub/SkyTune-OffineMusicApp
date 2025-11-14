import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import 'screens/home_screen.dart';
import 'screens/now_playing_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SkyTuneApp());
}

class SkyTuneApp extends StatelessWidget {
  const SkyTuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Create a single instance of the audio player to be shared
    final audioPlayer = AudioPlayer();

    return MaterialApp(
      title: 'SkyTune',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/home': (context) => HomeScreen(audioPlayer: audioPlayer),
        '/now_playing': (context) => NowPlayingScreen(
              song: ModalRoute.of(context)?.settings.arguments as SongModel?,
              audioPlayer: audioPlayer,
            ),
        '/search': (context) => SearchScreen(audioPlayer: audioPlayer),
        '/settings': (context) => const SettingsScreen(),
      },
      // Set transparent theme
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        scaffoldBackgroundColor: Colors.transparent,
        canvasColor: Colors.transparent,
      ),
    );
  }
}
