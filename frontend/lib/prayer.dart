part of 'main.dart';

enum PrayerFeature {
  jumuah(
    'jumuah',
    'Prière du vendredi (Joumou’a)',
    'Joumou’a',
    Icons.groups_outlined,
  ),
  women(
    'women_space',
    'Espace de prière pour les femmes',
    'Espace femmes',
    Icons.meeting_room_outlined,
  ),
  water(
    'ablutions',
    'Ablutions sur place',
    'Ablutions',
    Icons.water_drop_outlined,
  );

  const PrayerFeature(this.code, this.label, this.shortLabel, this.icon);
  final String code, label, shortLabel;
  final IconData icon;
}

typedef PrayerFact = ({bool available, String? entrance, DateTime verified});

Map<PrayerFeature, PrayerFact> _prayerFacts(dynamic raw) => {
  for (final field in PrayerFeature.values)
    if (raw is Map)
      if (raw[field.code] case final Map row)
        if (row['available'] is bool &&
            DateTime.tryParse(row['verified_on']?.toString() ?? '') != null)
          field: (
            available: row['available'] as bool,
            entrance: row['entrance'] as String?,
            verified: DateTime.parse(row['verified_on'] as String),
          ),
};

class _PrayerFields extends StatelessWidget {
  const _PrayerFields(this.answers, this.changed, {required this.enabled});
  final Map<String, String> answers;
  final VoidCallback changed;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final field in PrayerFeature.values) ...[
        Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: Color(0xffe3eee6),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(field.icon, color: pine, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                switch (field) {
                  PrayerFeature.jumuah => 'La Joumou’a est-elle célébrée ici ?',
                  PrayerFeature.women =>
                    'Y a-t-il un espace de prière pour les femmes ?',
                  PrayerFeature.water =>
                    'Peut-on faire ses ablutions sur place ?',
                },
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.28,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 8,
          children: [
            for (final choice in const {
              'yes': 'Oui',
              'no': 'Non',
              'unknown': 'Je ne sais pas',
            }.entries)
              ChoiceChip(
                label: Text(choice.value),
                selected: (answers[field.code] ?? 'unknown') == choice.key,
                selectedColor: choice.key == 'unknown'
                    ? const Color(0xffe6ece7)
                    : pine,
                labelStyle: TextStyle(
                  color: answers[field.code] == choice.key
                      ? Colors.white
                      : pine,
                ),
                checkmarkColor: answers[field.code] == choice.key
                    ? Colors.white
                    : pine,
                onSelected: enabled
                    ? (_) {
                        if (choice.key == 'unknown') {
                          answers.remove(field.code);
                        } else {
                          answers[field.code] = choice.key;
                        }
                        if (field == PrayerFeature.women &&
                            choice.key != 'yes') {
                          answers.remove('women_entrance');
                        }
                        changed();
                      }
                    : null,
              ),
          ],
        ),
        if (field == PrayerFeature.women && answers[field.code] == 'yes') ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: answers['women_entrance'],
            enabled: enabled,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Entrée distincte (facultatif)',
              hintText: 'Ex. Portail côté cour',
            ),
            onChanged: (value) {
              if (value.trim().isEmpty) {
                answers.remove('women_entrance');
              } else {
                answers['women_entrance'] = value.trim();
              }
            },
          ),
        ],
        if (field != PrayerFeature.water) const Divider(height: 28),
      ],
    ],
  );
}

class _PrayerSection extends StatelessWidget {
  const _PrayerSection(this.place, this.api);
  final Mosque place;
  final MosqueApi api;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Section('Prier sur place'),
      for (final field in PrayerFeature.values)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(field.icon, color: pine),
          title: Text(field.label),
          subtitle: Text(_summary(field)),
        ),
      TextButton.icon(
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Proposer un renseignement'),
        onPressed: () async {
          if (!await _authenticate(context) || !context.mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _PrayerSuggestion(place, api),
            ),
          );
        },
      ),
    ],
  );
  String _summary(PrayerFeature field) {
    final fact = place.prayer[field];
    if (fact == null) return 'Non renseigné';
    final date = fact.verified;
    return [
      fact.available ? 'Oui' : 'Non',
      'Vérifié le ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
      ?fact.entrance,
    ].join(' · ');
  }
}

class _PrayerSuggestion extends StatefulWidget {
  const _PrayerSuggestion(this.place, this.api);
  final Mosque place;
  final MosqueApi api;
  @override
  State<_PrayerSuggestion> createState() => _PrayerSuggestionState();
}

class _PrayerSuggestionState extends State<_PrayerSuggestion> {
  final answers = <String, String>{};
  final owner = mobileSession.userId;
  bool sending = false;
  String? error;
  Future<void> send() async {
    if (sending || answers.isEmpty) return;
    setState(() {
      sending = true;
      error = null;
    });
    final token = mobileSession.token;
    try {
      if (token == null || owner != mobileSession.userId) {
        throw SessionExpired();
      }
      await widget.api.suggestPrayer(widget.place.id, token, answers);
      if (mounted) _finish(context, 'Renseignements transmis à la modération.');
    } on SessionExpired {
      if (mounted) error = await _recover(context, token, owner);
    } on FormFailure catch (e) {
      error = e.message;
    } on Exception {
      error = 'Envoi impossible. Votre saisie est conservée.';
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Editor(
    title: 'Prier sur place',
    busy: sending,
    error: error,
    action: FilledButton.icon(
      onPressed: sending || answers.isEmpty ? null : send,
      icon: sending
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.send_outlined, size: 19),
      label: Text(sending ? 'Envoi en cours…' : 'Soumettre à la modération'),
    ),
    children: [
      Container(
        constraints: const BoxConstraints(minHeight: 108),
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: AssetImage(_art(widget.place)),
            fit: BoxFit.cover,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xfa12473f),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _placeTitle(widget.place),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Georgia',
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                Text(
                  [
                    widget.place.city,
                    widget.place.country,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  style: const TextStyle(color: Color(0xffd9e8df)),
                ),
              ],
            ),
          ),
        ),
      ),
      const _Section('Qu’avez-vous constaté ?'),
      const Text(
        'Vous pouvez répondre à une seule question. L’équipe vérifie chaque réponse avant publication.',
      ),
      gap,
      _PrayerFields(answers, () => setState(() {}), enabled: !sending),
    ],
  );
}

extension _PrayerApi on MosqueApi {
  Future<void> suggestPrayer(
    int id,
    String token,
    Map<String, String> answers,
  ) async {
    final response = await _client
        .post(
          Uri.parse('${MosqueApi.baseUrl}/mosques/$id/prayer'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'prayer': answers}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 202) {
      throw FormFailure(switch (response.statusCode) {
        409 =>
          'Une réponse proposée est déjà en attente. Retirez-la de cet envoi pour transmettre les autres.',
        404 => 'Cette fiche a été retirée.',
        429 => 'Trop de demandes. Réessayez dans une minute.',
        _ =>
          'Impossible de transmettre ces renseignements. Vérifiez votre saisie et réessayez.',
      });
    }
  }
}
