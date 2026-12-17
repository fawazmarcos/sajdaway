import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'adhan_audio.dart';

import 'form_ui.dart';
import 'prayer_artwork.dart';
import 'prayer_reminders.dart';

class ReminderToneSheet extends StatelessWidget {
  const ReminderToneSheet({
    super.key,
    required this.prayer,
    required this.selected,
    this.voice = AdhanVoice.classic,
  });
  final String prayer;
  final ReminderTone selected;
  final AdhanVoice voice;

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
            subtitle: tone == ReminderTone.full
                ? const Text(
                    'Écran verrouillé ? Touchez le rappel pour écouter l’adhan complet.',
                  )
                : null,
            onTap: () => Navigator.pop(context, tone),
            trailing: tone == ReminderTone.simple
                ? null
                : IconButton(
                    tooltip: 'Écouter · ${tone.label}',
                    icon: const Icon(Icons.play_circle_outline),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AdhanPlayerPage(tone: tone, voice: voice),
                      ),
                    ),
                  ),
          ),
      ],
    ),
  );
}

class AdhanPlayerPage extends StatefulWidget {
  const AdhanPlayerPage({
    super.key,
    required this.tone,
    this.voice = AdhanVoice.classic,
  });
  final AdhanVoice voice;
  final ReminderTone tone;
  @override
  State<AdhanPlayerPage> createState() => _AdhanPlayerState();
}

class _AdhanPlayerState extends State<AdhanPlayerPage> {
  AudioPlayer get player => adhanAudio.player;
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
      await adhanAudio.play(this, widget.tone, widget.voice);
    } on Exception {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    unawaited(adhanAudio.stop(this));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SectionBar('Écouter l’adhan'),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          PrayerArtwork(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 110, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.graphic_eq,
                    size: 32,
                    color: Color(0xffffdc98),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.voice.label,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 32,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          StreamBuilder<Duration>(
            stream: player.onPositionChanged,
            initialData: Duration.zero,
            builder: (context, snapshot) {
              final total = widget.tone == ReminderTone.short
                  ? widget.voice.excerptSeconds
                  : widget.voice.seconds;
              final seconds =
                  (adhanAudio.owner.value == this
                          ? snapshot.data?.inSeconds ?? 0
                          : 0)
                      .clamp(0, total);
              String clock(int s) =>
                  '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
              return Column(
                children: [
                  LinearProgressIndicator(
                    value: seconds / total,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text(clock(seconds)), Text(clock(total))],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          StreamBuilder<PlayerState>(
            stream: player.onPlayerStateChanged,
            initialData: player.state,
            builder: (context, state) {
              final playing =
                  adhanAudio.owner.value == this &&
                  state.data == PlayerState.playing;
              final paused =
                  adhanAudio.owner.value == this &&
                  state.data == PlayerState.paused;
              return FilledButton.icon(
                onPressed: loading
                    ? null
                    : () async {
                        try {
                          if (playing || (paused && !failed)) {
                            await adhanAudio.toggle(this);
                          } else {
                            await play();
                          }
                        } on Exception {
                          if (mounted) setState(() => failed = true);
                        }
                      },
                icon: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  loading
                      ? 'Ouverture…'
                      : failed
                      ? 'Réessayer'
                      : playing
                      ? 'Mettre en pause'
                      : paused
                      ? 'Reprendre'
                      : 'Réécouter',
                ),
              );
            },
          ),
          if (failed)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Lecture indisponible. Réessayez pour relancer l’audio.',
              ),
            ),
        ],
      ),
    ),
  );
}
