import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'main.dart';
import 'reports_page.dart';

class ModeratorLoginPage extends StatefulWidget {
  const ModeratorLoginPage({super.key});

  @override
  State<ModeratorLoginPage> createState() => _ModeratorLoginPageState();
}

class _ModeratorLoginPageState extends State<ModeratorLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      final token = await MosqueApi().authenticate(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ModerationPage(token: token)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Accès modérateur refusé.')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accès modération')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Cet espace est réservé aux comptes de modération.'),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mot de passe'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _login,
            child: Text(_loading ? 'Connexion...' : 'Ouvrir la modération'),
          ),
        ],
      ),
    );
  }
}

class ModerationPage extends StatefulWidget {
  const ModerationPage({required this.token, super.key});
  final String token;

  @override
  State<ModerationPage> createState() => _ModerationPageState();
}

class _ModerationPageState extends State<ModerationPage> {
  late Future<List<ModerationContribution>> _pending;

  @override
  void initState() {
    super.initState();
    _pending = _loadPending();
  }

  Future<List<ModerationContribution>> _loadPending() async {
    final response = await http.get(
      Uri.parse('${MosqueApi.baseUrl}/moderation/contributions'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
    );
    if (response.statusCode != 200) throw Exception('Accès refusé.');
    final data =
        (jsonDecode(response.body) as Map<String, dynamic>)['data']
            as List<dynamic>;
    return data
        .map(
          (item) =>
              ModerationContribution.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<void> _review(
    ModerationContribution contribution,
    String status,
  ) async {
    final response = await http.patch(
      Uri.parse(
        '${MosqueApi.baseUrl}/moderation/contributions/${contribution.id}',
      ),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
      body: jsonEncode({'status': status}),
    );
    if (response.statusCode != 200) throw Exception('Décision impossible.');
    setState(() => _pending = _loadPending());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modération'),
        actions: [
          IconButton(
            tooltip: 'Signalements',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportsPage(
                  baseUrl: MosqueApi.baseUrl,
                  token: widget.token,
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<ModerationContribution>>(
        future: _pending,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(
                onPressed: () => setState(() => _pending = _loadPending()),
                child: const Text('Réessayer'),
              ),
            );
          }
          final items = snapshot.data ?? const <ModerationContribution>[];
          if (items.isEmpty) {
            return const Center(child: Text('Aucune contribution en attente.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(item.address),
                      Text('${item.latitude}, ${item.longitude}'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: () => _review(item, 'published'),
                            child: const Text('Publier'),
                          ),
                          OutlinedButton(
                            onPressed: () => _review(item, 'needs_correction'),
                            child: const Text('À corriger'),
                          ),
                          TextButton(
                            onPressed: () => _review(item, 'rejected'),
                            child: const Text('Rejeter'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ModerationContribution {
  const ModerationContribution({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  factory ModerationContribution.fromJson(Map<String, dynamic> json) =>
      ModerationContribution(
        id: json['id'] as int,
        name: json['name'] as String,
        address: json['address'] as String? ?? 'Adresse non renseignée',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );

  final int id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
}
