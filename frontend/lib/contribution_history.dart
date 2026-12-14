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

  Future<void> _showDetails(Proposal item) async {
    final correct = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (detailContext) => Scaffold(
          appBar: SectionBar('Ma proposition'),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProposalDetails(
                  item,
                  client: widget.client,
                  token: widget.token,
                  onCorrect: () => Navigator.pop(detailContext, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && correct == true) await _openProposal(item);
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
            return Column(
              children: [
                InkWell(
                  onTap: () => _showDetails(item),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  color: pine,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  item.city,
                                  item.country,
                                ].where((v) => v.isNotEmpty).join(', '),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _HistoryStatus(
                                    item.status.label,
                                    item.status.icon,
                                    item.status.color,
                                  ),
                                  Text(
                                    _historyDate(item.date),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: pine),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
              ],
            );
          },
        ),
      ),
    ),
  );
}
