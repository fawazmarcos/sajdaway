import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'prayer_reminders.dart';

final adhanAudio = AdhanAudio();

/// Preview and actual reminders share one output. A late page disposal must
/// never stop the reminder that took over its audio session.
class AdhanAudio {
  AdhanAudio({AudioPlayer? player}) : _providedPlayer = player;
  final AudioPlayer? _providedPlayer;
  late final player = _providedPlayer ?? AudioPlayer();
  final owner = ValueNotifier<Object?>(null);
  final inline = Object();
  Future<void> _tail = Future.value();

  Future<void> _serial(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> play(
    Object requester,
    ReminderTone tone, [
    AdhanVoice voice = AdhanVoice.classic,
  ]) => _serial(() async {
    if (requester == inline &&
        owner.value == inline &&
        player.state == PlayerState.playing) {
      return;
    }
    if (owner.value != null) await player.stop();
    owner.value = requester;
    try {
      Source source;
      if (tone == ReminderTone.short) {
        final bytes = await rootBundle.load(
          'android/app/src/main/res/raw/${voice.excerpt}.wav',
        );
        source = BytesSource(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          mimeType: 'audio/wav',
        );
      } else {
        source = AssetSource('audio/${voice.track}');
      }
      await player.play(
        source,
        ctx: AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
        ),
      );
    } catch (_) {
      owner.value = null;
      rethrow;
    }
  });

  Future<void> toggle(Object requester) => _serial(() async {
    if (owner.value != requester) return;
    if (player.state == PlayerState.playing) {
      await player.pause();
    } else if (player.state == PlayerState.paused) {
      await player.resume();
    }
  });

  Future<void> stop(Object requester) => _serial(() async {
    if (owner.value == requester) {
      await player.stop();
      owner.value = null;
    }
  });
}

class AdhanPlaybackBar extends StatelessWidget {
  const AdhanPlaybackBar({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Object?>(
    valueListenable: adhanAudio.owner,
    builder: (_, owner, _) {
      if (owner != adhanAudio.inline) return const SizedBox.shrink();
      return StreamBuilder<PlayerState>(
        stream: adhanAudio.player.onPlayerStateChanged,
        initialData: adhanAudio.player.state,
        builder: (context, snapshot) {
          final playing = snapshot.data == PlayerState.playing;
          if (!playing && snapshot.data != PlayerState.paused) {
            return const SizedBox.shrink();
          }
          return Material(
            color: const Color(0xff064e45),
            child: SafeArea(
              top: false,
              child: ListTile(
                textColor: Colors.white,
                iconColor: Colors.white,
                leading: const Icon(Icons.graphic_eq),
                title: const Text('Adhan en cours'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: playing ? 'Mettre en pause' : 'Reprendre',
                      onPressed: () => adhanAudio.toggle(adhanAudio.inline),
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    ),
                    IconButton(
                      tooltip: 'Arrêter l’adhan',
                      onPressed: () => adhanAudio.stop(adhanAudio.inline),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
