part of 'main.dart';

class _ProposalDetails extends StatelessWidget {
  const _ProposalDetails(
    this.item, {
    required this.onCorrect,
    required this.client,
    required this.token,
  });
  final Proposal item;
  final http.Client client;
  final String token;
  final VoidCallback? onCorrect;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    final count = item.photoCount;
    final location = [
      item.city,
      item.country,
    ].where((s) => s.isNotEmpty).join(', ');
    final progress = switch (status) {
      ProposalStatus.pending =>
        'L’équipe doit encore examiner votre proposition.',
      ProposalStatus.needsCorrection =>
        'Votre proposition attend une modification.',
      ProposalStatus.published =>
        'Votre proposition a été publiée dans l’annuaire.',
      ProposalStatus.rejected => 'Votre proposition n’a pas été retenue.',
      ProposalStatus.archived => 'Cette proposition a été archivée.',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: pine,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              children: [
                const Positioned(
                  right: -20,
                  bottom: -28,
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.mosque_outlined,
                      size: 134,
                      color: Color(0x196dc1a8),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (location.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.place_outlined,
                              size: 16,
                              color: Color(0xffffdfa0),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                location,
                                style: const TextStyle(
                                  color: Color(0xffffdfa0),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 10),
                      Text(
                        item.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1.14,
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 16, 6, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _HistoryStatus(status.label, status.icon, status.color),
                    Text(
                      _historyDate(item.date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  progress,
                  style: const TextStyle(
                    height: 1.45,
                    fontSize: 16,
                    color: Color(0xff243e36),
                  ),
                ),
                const Divider(height: 24),
                Wrap(
                  spacing: 18,
                  runSpacing: 6,
                  children: [
                    _ProposalMeta(
                      Icons.photo_library_outlined,
                      '$count photo${count > 1 ? 's' : ''}',
                    ),
                    _ProposalMeta(item.visibility.icon, item.visibility.label),
                  ],
                ),
                if (item.photoIds.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (index, id) in item.photoIds.indexed)
                        _SubmittedPhoto(
                          key: ValueKey((token, item.id, id)),
                          client: client,
                          token: token,
                          proposal: item.id,
                          photo: id,
                          number: index + 1,
                        ),
                    ],
                  ),
                ],
                const Divider(height: 28),
                if (item.address.isNotEmpty)
                  Text(
                    item.address,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                Text(
                  'Entrée · ${item.point.latitude.toStringAsFixed(6)}, ${item.point.longitude.toStringAsFixed(6)}',
                ),
                if (item.description.isNotEmpty) ...[
                  gap,
                  Text(item.description),
                ],
                for (final field in PrayerFeature.values)
                  if (item.prayer[field.code] case 'yes' || 'no')
                    Text(
                      '${field.label} · ${item.prayer[field.code] == 'yes' ? 'Oui' : 'Non'}',
                    ),
                if (item.prayer['women_entrance'] case final String entrance)
                  Text('Entrée de l’espace femmes · $entrance'),
                if (item.note case final note?) ...[
                  gap,
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Message de l’équipe',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: pine,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(note, style: const TextStyle(height: 1.45)),
                      ],
                    ),
                  ),
                ],
                if (status == ProposalStatus.rejected && item.note == null)
                  const Text('Aucun motif communiqué.'),
                if (status == ProposalStatus.needsCorrection) ...[
                  gap,
                  FilledButton.icon(
                    onPressed: onCorrect,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Corriger ma proposition'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalMeta extends StatelessWidget {
  const _ProposalMeta(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: pine),
      const SizedBox(width: 6),
      Flexible(
        child: Text(label, style: const TextStyle(color: Color(0xff48625c))),
      ),
    ],
  );
}

class _SubmittedPhoto extends StatefulWidget {
  const _SubmittedPhoto({
    super.key,
    required this.client,
    required this.token,
    required this.proposal,
    required this.photo,
    required this.number,
  });
  final http.Client client;
  final String token;
  final int proposal, photo, number;
  @override
  State<_SubmittedPhoto> createState() => _SubmittedPhotoState();
}

class _SubmittedPhotoState extends State<_SubmittedPhoto> {
  late Future<Uint8List> image = _load();

  Future<Uint8List> _load() async {
    final response = await widget.client
        .get(
          Uri.parse(
            '${MosqueApi.baseUrl}/contributions/${widget.proposal}/photos/${widget.photo}',
          ),
          headers: {
            'Authorization': 'Bearer ${widget.token}',
            'Accept': 'image/jpeg',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw const FormFailure('Photo indisponible.');
    }
    return response.bodyBytes;
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox.square(
      dimension: 88,
      child: ColoredBox(
        color: const Color(0xffe5eee9),
        child: FutureBuilder<Uint8List>(
          future: image,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return IconButton(
                tooltip: 'Recharger la photo ${widget.number}',
                onPressed: () => setState(() => image = _load()),
                icon: const Icon(Icons.refresh),
              );
            }
            final bytes = snapshot.data;
            if (bytes == null) {
              return const Center(
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final label = 'Agrandir la photo ${widget.number}';
            return Semantics(
              button: true,
              label: label,
              child: InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog.fullscreen(
                    child: Scaffold(
                      appBar: AppBar(
                        title: Text('Photo ${widget.number}'),
                        leading: const CloseButton(),
                      ),
                      body: Center(
                        child: InteractiveViewer(child: Image.memory(bytes)),
                      ),
                    ),
                  ),
                ),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  cacheWidth: 300,
                  excludeFromSemantics: true,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
