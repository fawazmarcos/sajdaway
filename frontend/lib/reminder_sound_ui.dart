import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'form_ui.dart';
import 'prayer_reminders.dart';

class ReminderToneSheet extends StatelessWidget {
  const ReminderToneSheet({
    super.key,
    required this.prayer,
    required this.selected,
  });
  final String prayer;
  final ReminderTone selected;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      children: [
        Text(
          prayer,
          style: const TextStyle(color: pine, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Son du rappel',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        for (final tone in ReminderTone.values)
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            selectedTileColor: const Color(0xffe9f2ee),
            selected: tone == selected,
            leading: Icon(
              tone == selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
            ),
            title: Text(tone.label),
            subtitle: Text(tone.description),
            onTap: () => Navigator.pop(context, tone),
            trailing: tone == ReminderTone.simple
                ? null
                : IconButton(
                    tooltip: 'Écouter · ${tone.label}',
                    icon: const Icon(Icons.play_circle_outline),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => AdhanPlayerPage(tone: tone),
                      ),
                    ),
                  ),
          ),
      ],
    ),
  );
}

class AdhanPlayerPage extends StatefulWidget {
  const AdhanPlayerPage({super.key, required this.tone});
  final ReminderTone tone;
  @override
  State<AdhanPlayerPage> createState() => _AdhanPlayerState();
}

class _AdhanPlayerState extends State<AdhanPlayerPage> {
  final player = AudioPlayer();
  bool loading = true, failed = false;
  @override
  void initState() {
    super.initState();
    unawaited(play());
  }

  Future<void> play() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      if (widget.tone == ReminderTone.short) {
        final data = await rootBundle.load(
          'android/app/src/main/res/raw/adhan_short.wav',
        );
        if (!mounted) return;
        await player.play(
          BytesSource(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            mimeType: 'audio/wav',
          ),
        );
      } else {
        await player.play(AssetSource('audio/adhan.mp3'));
      }
    } on Exception {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: SectionBar(widget.tone.label),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.graphic_eq, size: 64, color: pine),
          const SizedBox(height: 16),
          Text(
            failed ? 'Lecture indisponible' : widget.tone.label,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          StreamBuilder<PlayerState>(
            stream: player.onPlayerStateChanged,
            initialData: player.state,
            builder: (_, state) {
              final playing = state.data == PlayerState.playing;
              return TextButton.icon(
                onPressed: loading
                    ? null
                    : playing
                    ? player.stop
                    : play,
                icon: Icon(
                  playing
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                ),
                label: Text(
                  loading
                      ? 'Ouverture…'
                      : playing
                      ? 'Arrêter'
                      : failed
                      ? 'Réessayer'
                      : 'Réécouter',
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}
