import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

Future<AudioHandler> initAudioService(AudioPlayer audioPlayer) async {
  return await AudioService.init(
    builder: () => AudioLauncherMediaButtonHandler(audioPlayer: audioPlayer),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.gtmsoftware.audiolauncher',
      androidNotificationChannelName: 'Audio Launcher',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
}

class AudioLauncherMediaButtonHandler extends BaseAudioHandler {
  final AudioPlayer audioPlayer;

  AudioLauncherMediaButtonHandler({required this.audioPlayer});

  @override
  Future<void> play() {
    return tooglePlayPause(audioPlayer);
    
  }

  @override
  Future<void> pause() {
    return tooglePlayPause(audioPlayer);
  }

  @override
  Future<void> skipToNext() {
    return audioPlayer.seekToNext();
  }

  @override
  Future<void> skipToPrevious() {
    return audioPlayer.seekToPrevious();
  }
}

Future<void> tooglePlayPause(AudioPlayer player) async {
  var playerState = await player.playerStateStream.first;
  if (playerState.playing) {
    player.pause();
  } else {
    player.play();
  }
}
