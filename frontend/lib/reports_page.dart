import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const reportReasons = {
  'closed': 'Lieu fermé',
  'duplicate': 'Doublon',
  'wrong_location': 'Position incorrecte',
  'incorrect_information': 'Information incorrecte',
  'inappropriate_content': 'Contenu inapproprié',
  'other': 'Autre motif',
};

class ReportsPage extends StatefulWidget {
  const ReportsPage({
    required this.baseUrl,
    required this.token,
    this.mosqueId,
    super.key,
  });

  final String baseUrl;
  final String token;
  final int? mosqueId;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _details = TextEditingController();
  String? _reason;
  bool _busy = false;
  late Future<List<Map<String, Object?>>> _queue;

  bool get _moderating => widget.mosqueId == null;

  Map<String, String> get _headers => {
    'Authorization': 'Bearer ${widget.token}',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri _uri(String path) => Uri.parse('${widget.baseUrl}/$path');

  @override
  void initState() {
    super.initState();
    if (_moderating) _queue = _loadQueue();
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<List<Map<String, Object?>>> _loadQueue() async {
    final response = await http
        .get(_uri('moderation/reports'), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw StateError('File indisponible');
    final body = jsonDecode(response.body) as Map<String, Object?>;
    return (body['data'] as List<Object?>).cast<Map<String, Object?>>();
  }

  Future<void> _save({int? id, String? decision, String? note}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response =
          await (id == null
                  ? http.post(
                      _uri('mosques/${widget.mosqueId}/reports'),
                      headers: _headers,
                      body: jsonEncode({
                        'reason': _reason,
                        'details': _details.text.trim(),
                      }),
                    )
                  : http.patch(
                      _uri('moderation/reports/$id'),
                      headers: _headers,
                      body: jsonEncode({
                        'status': decision,
                        'moderator_note': note,
                      }),
                    ))
              .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      final success = response.statusCode == (id == null ? 202 : 200);
      if (id != null && (success || response.statusCode == 409)) {
        setState(() => _queue = _loadQueue());
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (id == null ? 'Signalement envoyé.' : 'Décision enregistrée.')
                : response.statusCode == 409
                ? 'Ce signalement a déjà été traité.'
                : 'Action impossible. Vérifiez votre accès ou réessayez.',
          ),
        ),
      );
      if (success && id == null) Navigator.of(context).pop();
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connexion indisponible. Réessayez.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _review(int id) async {
    final decision = await showDialog<({String status, String note})>(
      context: context,
      builder: (_) => const _DecisionDialog(),
    );
    if (!mounted || decision == null) return;
    await _save(id: id, decision: decision.status, note: decision.note);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_moderating ? 'Signalements' : 'Signaler cette fiche'),
    ),
    body: _moderating
        ? FutureBuilder(
            future: _queue,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => setState(() => _queue = _loadQueue()),
                    child: const Text('File indisponible. Réessayer'),
                  ),
                );
              }
              final reports = snapshot.data!;
              if (reports.isEmpty) {
                return const Center(
                  child: Text('Aucun signalement en attente.'),
                );
              }
              return ListView.builder(
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final mosque = report['mosque'] as Map<String, Object?>?;
                  final reason =
                      reportReasons[report['reason']] ?? 'Motif inconnu';
                  return ListTile(
                    title: Text(mosque?['name'] as String? ?? 'Mosquée'),
                    subtitle: Text(
                      [
                        reason,
                        if (report['details'] case final String details)
                          details,
                      ].join('\n'),
                    ),
                    trailing: TextButton(
                      onPressed: _busy
                          ? null
                          : () => _review(report['id'] as int),
                      child: const Text('Traiter'),
                    ),
                  );
                },
              );
            },
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Motif'),
                items: [
                  for (final entry in reportReasons.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                isExpanded: true,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _reason = value),
              ),
              TextField(
                controller: _details,
                enabled: !_busy,
                maxLength: 2000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Précisions facultatives',
                ),
              ),
              FilledButton(
                onPressed: _busy || _reason == null ? null : () => _save(),
                child: Text(_busy ? 'Envoi…' : 'Envoyer le signalement'),
              ),
            ],
          ),
  );
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog();

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  String _note = '';

  void _finish(String status) =>
      Navigator.of(context).pop((status: status, note: _note.trim()));

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Traiter le signalement'),
    scrollable: true,
    content: TextField(
      maxLength: 2000,
      maxLines: 3,
      decoration: const InputDecoration(labelText: 'Justification obligatoire'),
      onChanged: (value) => setState(() => _note = value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Annuler'),
      ),
      TextButton(
        onPressed: _note.trim().isEmpty ? null : () => _finish('dismissed'),
        child: const Text('Classer sans suite'),
      ),
      FilledButton(
        onPressed: _note.trim().isEmpty ? null : () => _finish('resolved'),
        child: const Text('Marquer comme traité'),
      ),
    ],
  );
}
