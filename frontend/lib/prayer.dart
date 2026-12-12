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
        DropdownButtonFormField<String>(
          initialValue: answers[field.code] ?? 'unknown',
          isExpanded: true,
          decoration: InputDecoration(
            labelText: field.shortLabel,
            prefixIcon: Icon(field.icon),
          ),
          items: const [
            DropdownMenuItem(value: 'unknown', child: Text('Non renseigné')),
            DropdownMenuItem(value: 'yes', child: Text('Oui')),
            DropdownMenuItem(value: 'no', child: Text('Non')),
          ],
          onChanged: !enabled
              ? null
              : (value) {
                  if (value == 'unknown' || value == null) {
                    answers.remove(field.code);
                  } else {
                    answers[field.code] = value;
                  }
                  if (field == PrayerFeature.women && value != 'yes') {
                    answers.remove('women_entrance');
                  }
                  changed();
                },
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
        const SizedBox(height: 12),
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
    action: FilledButton(
      onPressed: sending || answers.isEmpty ? null : send,
      child: Text(sending ? 'Envoi en cours…' : 'Soumettre à la modération'),
    ),
    children: [
      Text(
        _placeTitle(widget.place),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      gap,
      const Text(
        'Indiquez uniquement ce que vous avez constaté. L’équipe vérifiera chaque réponse avant publication.',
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
