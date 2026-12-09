part of 'main.dart';

class ReportHistory extends StatefulWidget {
  const ReportHistory({super.key, required this.token, required this.client});
  final String token;
  final http.Client client;
  @override
  State<ReportHistory> createState() => _ReportHistoryState();
}

class _ReportHistoryState extends State<ReportHistory> {
  final _records = <ReportRecord>[];
  bool _busy = false;
  int? _next, _retry;
  String? _error;
  @override
  void initState() {
    super.initState();
    mobileSession.addListener(_sessionChanged);
    if (mobileSession.token == widget.token) {
      _load();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sessionChanged());
    }
  }

  @override
  void dispose() {
    mobileSession.removeListener(_sessionChanged);
    super.dispose();
  }

  void _sessionChanged() {
    if (mobileSession.token == widget.token || !mounted) return;
    setState(_records.clear);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _load([int? before]) async {
    if (_busy || mobileSession.token != widget.token) return;
    setState(() {
      _busy = true;
      _error = null;
      _retry = before;
    });
    try {
      final result = await MosqueApi(
        client: widget.client,
      ).myReports(widget.token, before: before);
      if (!mounted || mobileSession.token != widget.token) return;
      if (before == null) _records.clear();
      _records.addAll(result.records);
      _next = result.next;
    } on SessionExpired {
      if (!mounted) return;
      mobileSession.removeListener(_sessionChanged);
      await _endAccount(
        context,
        widget.token,
        'Session expirée. Reconnectez-vous.',
      );
    } on FormatException {
      _error = 'Réponse illisible. Actualisez vos signalements.';
    } on Exception catch (e) {
      _error = _accountError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Mon compte',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      scrolledUnderElevation: 0,
      foregroundColor: pine,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _busy ? null : () => _load(),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (_busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Chargement des signalements',
            ),
          if (_error != null && _retry == null) _failure(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 36),
                itemCount: _records.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) return const _ReportCover();
                  final i = index - 1;
                  if (i < _records.length) {
                    final record = _records[i];
                    return _ReportRow(key: ValueKey(record.id), record: record);
                  }
                  if (_error != null && _retry != null) return _failure();
                  if (_records.isEmpty && !_busy && _error == null) {
                    return const _NoReports();
                  }
                  if (_next != null) {
                    return OutlinedButton(
                      onPressed: _busy ? null : () => _load(_next),
                      child: const Text('Voir la suite'),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _failure() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      children: [
        FormNotice(_error),
        TextButton(
          onPressed: () => _load(_retry),
          child: const Text('Réessayer'),
        ),
      ],
    ),
  );
}

class _NoReports extends StatelessWidget {
  const _NoReports();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 64),
    child: Column(
      children: [
        Icon(Icons.outlined_flag_rounded, color: pine, size: 48),
        gap,
        Text(
          'Aucun signalement',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.bold,
            fontSize: 23,
            color: pine,
          ),
        ),
        gap,
        Text(
          'Si vous repérez une erreur sur une fiche ou une photo, utilisez le drapeau. Vous retrouverez ici la réponse de notre équipe.',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.5),
        ),
      ],
    ),
  );
}

class _ReportCover extends StatelessWidget {
  const _ReportCover();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.fromLTRB(20, 24, 12, 24),
    decoration: BoxDecoration(
      color: pine,
      borderRadius: BorderRadius.circular(24),
      image: const DecorationImage(
        image: AssetImage('assets/places/cotonou.webp'),
        fit: BoxFit.cover,
        alignment: Alignment(.6, .35),
      ),
    ),
    child: const Text(
      'Mes\nsignalements',
      semanticsLabel: 'Mes signalements',
      style: TextStyle(
        fontFamily: 'Georgia',
        fontSize: 27,
        height: 1.12,
        color: Colors.white,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(blurRadius: 10, color: Colors.black87)],
      ),
    ),
  );
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required super.key, required this.record});
  final ReportRecord record;
  String _date(DateTime date) {
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final status = record.status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(21),
          side: const BorderSide(color: Color(0xffe6e5db)),
        ),
        child: ExpansionTile(
          key: PageStorageKey(record.id),
          tilePadding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: pine,
          collapsedIconColor: pine,
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: status == ReportStatus.pending
                          ? const Color(0xffffefd2)
                          : status.color.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, size: 15, color: status.color),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            status.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: status.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _date(record.created),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xff586d67),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                record.place ?? 'Fiche retirée',
                style: const TextStyle(
                  fontSize: 19,
                  height: 1.22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xff123d36),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Icon(
                    record.photo ? Icons.image_outlined : Icons.mosque_outlined,
                    size: 17,
                    color: pine,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${record.target}  ·  ${record.reason.title(record.photo)}',
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Color(0xff48625c),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Divider(height: 16, color: Color(0xffe6e5db)),
            Text(
              'N° ${record.id}${record.address == null ? '' : '   ·   ${record.address}'}',
              style: const TextStyle(color: Color(0xff526a63), fontSize: 13),
            ),
            if (record.details case final details?) ...[
              gap,
              const Text(
                'Vos précisions',
                style: TextStyle(fontWeight: FontWeight.w600, color: pine),
              ),
              const SizedBox(height: 4),
              Text(details, style: const TextStyle(height: 1.45)),
            ],
            gap,
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xffedf6f1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.explore_rounded,
                          color: pine,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            status == ReportStatus.pending
                                ? 'Suivi SajdaWay'
                                : 'Réponse de l’équipe',
                            style: const TextStyle(
                              color: pine,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      record.response,
                      style: const TextStyle(
                        color: Color(0xff153c34),
                        height: 1.5,
                      ),
                    ),
                    if (record.reviewed case final date?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          _date(date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff526a63),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
