import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/adhan_audio.dart';
import 'package:sajdaway/prayer_reminders.dart';

class _Output extends Fake implements AudioPlayer {
  @override
  PlayerState state = PlayerState.stopped;
  int starts = 0;
  Source? lastSource;
  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    lastSource = source;
    starts++;
    state = PlayerState.playing;
  }

  @override
  Future<void> stop() async {
    state = PlayerState.stopped;
  }

  @override
  Future<void> pause() async {
    state = PlayerState.paused;
  }

  @override
  Future<void> resume() async {
    state = PlayerState.playing;
  }
}

void main() {
  test('Le lecteur ouvre la piste de la voix choisie', () async {
    final output = _Output();
    final audio = AdhanAudio(player: output);
    await audio.play(audio.inline, ReminderTone.full, AdhanVoice.aaqib);
    expect((output.lastSource as AssetSource).path, 'audio/adhan_aaqib.mp3');
  });
  test(
    'Un aperçu fermé tardivement ne coupe pas un rappel et un double événement ne redémarre pas le son',
    () async {
      final output = _Output();
      final audio = AdhanAudio(player: output);
      final preview = Object();
      await audio.play(preview, ReminderTone.full);
      await Future.wait([
        audio.play(audio.inline, ReminderTone.full),
        audio.stop(preview),
        audio.play(audio.inline, ReminderTone.full),
      ]);
      expect(output.starts, 2);
      expect(audio.owner.value, audio.inline);
      await audio.toggle(audio.inline);
      expect(output.state, PlayerState.paused);
      await audio.toggle(audio.inline);
      expect(output.state, PlayerState.playing);
      await audio.stop(audio.inline);
      expect(audio.owner.value, isNull);
    },
  );
}
