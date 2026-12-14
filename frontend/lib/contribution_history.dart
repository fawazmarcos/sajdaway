part of 'main.dart';

enum ProposalStatus {
  pending('En attente', Icons.schedule_rounded, Color(0xff85500d)),
  needsCorrection(
    'À corriger',
    Icons.edit_location_alt_outlined,
    Color(0xff9c421e),
  ),
  published('Publiée', Icons.check_circle_outline, pine),
  rejected('Refusée', Icons.block_outlined, Color(0xff963847)),
  archived('Archivée', Icons.inventory_2_outlined, Color(0xff505f5b));

  const ProposalStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class Proposal {
  Proposal.fromJson(Map<String, dynamic> json)
    : prayer = Map<String, String>.from(
        json['prayer'] is Map ? json['prayer'] as Map : const {},
      ),
      id = json['id'] as int,
      revision = json['revision'] as int,
      name = json['name'] as String,
      address = json['address'] as String? ?? '',
      description = json['description'] as String? ?? '',
      city = json['city'] as String,
      country = json['country'] as String,
      point = LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      photoIds = List<int>.from(json['photo_ids'] as List? ?? const []),
      photoCount = json['photos_count'] as int,
      note = json['moderator_note'] as String?,
      date = DateTime.parse(json['updated_at'] as String).toLocal(),
      visibility = Signature.values.byName(json['visibility'] as String),
      status = json['status'] == 'needs_correction'
          ? ProposalStatus.needsCorrection
          : ProposalStatus.values.byName(json['status'] as String);
  final List<int> photoIds;
  final Map<String, String> prayer;
  final int id, revision, photoCount;
  final String name, address, description, city, country;
  final LatLng point;
  final DateTime date;
  final String? note;
  final ProposalStatus status;
  final Signature visibility;
}

extension ContributionHistoryApi on MosqueApi {
  Future<({List<Proposal> items, bool more})> mine(
    String token,
    int page,
  ) async {
    final response = await _client
        .get(
          Uri.parse('${MosqueApi.baseUrl}/contributions/mine?page=$page'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 200) {
      throw const FormFailure('Historique indisponible.');
    }
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (
        items: (body['data'] as List)
            .cast<Map<String, dynamic>>()
            .map(Proposal.fromJson)
            .toList(),
        more: body['has_more'] as bool,
      );
    } on TypeError {
      throw const FormatException();
    } on ArgumentError {
      throw const FormatException();
    }
  }
}

class ContributionHistory extends StatefulWidget {
  const ContributionHistory({
    super.key,
    required this.token,
    required this.client,
  });
  final String token;
  final http.Client client;
  @override
  State<ContributionHistory> createState() => _ContributionHistoryState();
}

class _ContributionHistoryState extends State<ContributionHistory> {
  final _items = <Proposal>[];
  int _page = 0;
  bool _more = false, _loading = false;
  int? _failed;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([int page = 1]) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = null;
    });
    try {
      final result = await MosqueApi(
        client: widget.client,
      ).mine(widget.token, page);
      if (!mounted) return;
      if (page == 1) _items.clear();
      final ids = _items.map((e) => e.id).toSet();
      _items.addAll(result.items.where((e) => ids.add(e.id)));
      _more = result.more;
      _page = page;
    } on SessionExpired {
      if (mounted) {
        await _endAccount(
          context,
          widget.token,
          'Session expirée. Reconnectez-vous.',
        );
      }
    } on Exception {
      _failed = page;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openProposal([Proposal? item]) async {
    if (mobileSession.token != widget.token) {
      await _endAccount(context, widget.token, 'Rouvrez votre compte.');
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ContributionPage(correction: item, client: widget.client),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: SectionBar(
      'Mes contributions',
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _loading ? null : () => _load(),
        ),
      ],
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 36),
          itemCount: _items.length + 1,
          itemBuilder: (context, index) {
            if (index == _items.length) {
              if (_loading) {
                if (_items.isEmpty) {
                  return const _HistorySkeleton('Chargement des propositions');
                }
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Chargement des propositions',
                    ),
                  ),
                );
              }
              if (_failed case final page?) {
                return Column(
                  children: [
                    const FormNotice(
                      'Actualisation impossible. Vérifiez votre connexion.',
                    ),
                    TextButton(
                      onPressed: () => _load(page),
                      child: const Text('Réessayer'),
                    ),
                  ],
                );
              }
              if (_items.isEmpty) {
                return _HistoryEmpty(
                  title: 'Aucune proposition pour le moment',
                  art: 'assets/places/place1.webp',
                  message:
                      'Vous connaissez un lieu de prière qui manque sur la carte ? Proposez-le ici et suivez sa vérification.',
                  label: 'Proposer une mosquée',
                  icon: Icons.add_location_alt_outlined,
                  onPressed: _openProposal,
                );
              }
              if (_more) {
                return OutlinedButton(
                  onPressed: () => _load(_page + 1),
                  child: const Text('Voir la suite'),
                );
              }
              return const SizedBox.shrink();
            }
            final item = _items[index];
            return _ProposalRow(
              item,
              client: widget.client,
              token: widget.token,
              onCorrect: _loading ? null : () => _openProposal(item),
            );
          },
        ),
      ),
    ),
  );
}

class _ProposalRow extends StatelessWidget {
  const _ProposalRow(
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
