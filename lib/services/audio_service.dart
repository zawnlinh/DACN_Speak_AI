import 'package:just_audio/just_audio.dart';

class AudioService {
  final AudioPlayer player = AudioPlayer();

  Future<void> playLesson(String id) async {
    final url =
        'https://speakai-71f81.web.app/audio/$id.mp3';

    await player.setUrl(url);
    await player.play();
  }

  Future<void> stop() async {
    await player.stop();
  }

  void dispose() {
    player.dispose();
  }
}