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
      title: const Text('Mes signalements'),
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
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                itemCount: _records.length + 1,
                itemBuilder: (context, i) {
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

class _ReportRow extends StatelessWidget {
  const _ReportRow({required super.key, required this.record});
  final ReportRecord record;
  String _date(DateTime date) => [
    date.day,
    date.month,
    date.year,
  ].map((v) => v.toString().padLeft(2, '0')).join('/');
  @override
  Widget build(BuildContext context) {
    final status = record.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(status.icon, size: 18, color: status.color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    status.label,
                    style: TextStyle(
                      color: status.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              'N° ${record.id}  ·  ${_date(record.created)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: pine,
          collapsedIconColor: pine,
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(
            record.place ?? 'Fiche retirée',
            style: const TextStyle(
              fontFamily: 'Georgia',
              color: pine,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(
                  record.photo ? Icons.image_outlined : Icons.mosque_outlined,
                  size: 18,
                  color: pine,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${record.target}  ·  ${record.reason.title(record.photo)}',
                    style: const TextStyle(color: Color(0xff48625c)),
                  ),
                ),
              ],
            ),
          ),
          children: [
            if (record.address case final address?) Text(address),
            if (record.details case final details?) ...[
              gap,
              const Text(
                'Vos précisions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Text(details),
            ],
            gap,
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: status.color.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status == ReportStatus.pending
                        ? 'Suivi'
                        : 'Réponse de l’équipe',
                    style: TextStyle(
                      color: status.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (record.reviewed case final date?)
                    Text(
                      _date(date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 6),
                  Text(record.response, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 24),
      ],
    );
  }
}
