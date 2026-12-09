import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'moderation_page.dart';
import 'reports_page.dart';

void main() => runApp(const SajdaWayApp());

class SajdaWayApp extends StatelessWidget {
  const SajdaWayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SajdaWay',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B5B)),
        useMaterial3: true,
      ),
      home: const MosqueSearchPage(),
    );
  }
}

class MosqueSearchPage extends StatefulWidget {
  const MosqueSearchPage({super.key});

  @override
  State<MosqueSearchPage> createState() => _MosqueSearchPageState();
}

class _MosqueSearchPageState extends State<MosqueSearchPage> {
  final _searchController = TextEditingController();
  late Future<List<Mosque>> _mosquesFuture;

  @override
  void initState() {
    super.initState();
    _mosquesFuture = MosqueApi().list(city: 'Cotonou');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String value) {
    setState(() {
      _mosquesFuture = MosqueApi().list(city: 'Cotonou', search: value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SajdaWay - Cotonou'),
        actions: [
          IconButton(
            tooltip: 'Modération',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ModeratorLoginPage(),
              ),
            ),
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
          IconButton(
            tooltip: 'Ajouter une mosquée',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const AuthPage())),
            icon: const Icon(Icons.add_location_alt_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onSubmitted: _submitSearch,
              decoration: const InputDecoration(
                labelText: 'Rechercher une mosquée',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Mosque>>(
              future: _mosquesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _ErrorState(
                    onRetry: () => _submitSearch(_searchController.text),
                  );
                }

                final mosques = snapshot.data ?? const <Mosque>[];
                if (mosques.isEmpty) {
                  return const Center(child: Text('Aucune mosquée trouvée.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: mosques.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      MosqueTile(mosque: mosques[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MosqueTile extends StatelessWidget {
  const MosqueTile({required this.mosque, super.key});

  final Mosque mosque;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.mosque),
        ),
        title: Text(mosque.name),
        subtitle: Text(mosque.address ?? 'Adresse non renseignée'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MosqueDetailsPage(mosque: mosque),
          ),
        ),
      ),
    );
  }
}

class MosqueDetailsPage extends StatelessWidget {
  const MosqueDetailsPage({required this.mosque, super.key});

  final Mosque mosque;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(mosque.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 240,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: mosque.position,
                initialZoom: 14,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sajdaway.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: mosque.position,
                      width: 48,
                      height: 48,
                      child: const Icon(
                        Icons.location_on,
                        size: 42,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(mosque.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(mosque.address ?? 'Adresse non renseignée'),
          if (mosque.description != null) ...[
            const SizedBox(height: 16),
            Text(mosque.description!),
          ],
          const SizedBox(height: 16),
          Text('Dernière vérification : ${mosque.lastVerifiedLabel}'),
          TextButton.icon(
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Signaler cette fiche'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AuthPage(reportMosqueId: mosque.id),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.directions_outlined),
            label: const Text('Ouvrir l’itinéraire'),
            onPressed: () async {
              final destination = mosque.position;
              final uri = Uri.https('www.google.com', '/maps/dir/', {
                'api': '1',
                'destination':
                    '${destination.latitude},${destination.longitude}',
              });
              try {
                if (await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                )) {
                  return;
                }
              } on Exception catch (_) {
                // The platform may have no handler available.
              }
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Impossible d’ouvrir l’itinéraire.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Impossible de charger les mosquées.'),
          const SizedBox(height: 8),
          FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

class MosqueApi {
  MosqueApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const baseUrl = String.fromEnvironment(
    'SAJDAWAY_API_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  Future<List<Mosque>> list({String? city, String? search}) async {
    final query = <String, String>{
      if (city != null && city.isNotEmpty) 'city': city,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final uri = Uri.parse('$baseUrl/mosques').replace(queryParameters: query);
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('La recherche des mosquées a échoué.');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;

    return data
        .map((item) => Mosque.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<String> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    final endpoint = name == null ? 'login' : 'register';
    final payload = <String, dynamic>{'email': email, 'password': password};
    if (name != null) {
      payload['name'] = name;
      payload['password_confirmation'] = password;
      payload['contributor_visibility'] = 'anonymous';
    }
    final response = await _client.post(
      Uri.parse('$baseUrl/auth/$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(payload),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Impossible de créer la session.');
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['token']
        as String;
  }

  Future<void> submitContribution({
    required String token,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    String? photoPath,
  }) async {
    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/contributions'))
          ..headers['Accept'] = 'application/json'
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({
            'name': name,
            'address': address,
            'city': 'Cotonou',
            'country': 'Bénin',
            'latitude': latitude.toString(),
            'longitude': longitude.toString(),
            'visibility': 'anonymous',
          });
    if (photoPath != null) {
      request.files.add(
        await http.MultipartFile.fromPath('photos[]', photoPath),
      );
    }
    final response = await request.send();
    if (response.statusCode != 202) {
      throw Exception('La contribution n’a pas pu être envoyée.');
    }
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({this.reportMosqueId, super.key});

  final int? reportMosqueId;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final token = await MosqueApi().authenticate(
        email: _email.text.trim(),
        password: _password.text,
        name: _register ? _name.text.trim() : null,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => widget.reportMosqueId == null
              ? ContributionPage(token: token)
              : ReportsPage(
                  baseUrl: MosqueApi.baseUrl,
                  token: token,
                  mosqueId: widget.reportMosqueId,
                ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vérifiez vos informations et réessayez.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_register ? 'Créer un compte' : 'Se connecter'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_register)
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mot de passe'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: Text(_loading ? 'Chargement...' : 'Continuer'),
          ),
          TextButton(
            onPressed: _loading
                ? null
                : () => setState(() => _register = !_register),
            child: Text(_register ? 'J’ai déjà un compte' : 'Créer un compte'),
          ),
        ],
      ),
    );
  }
}

class ContributionPage extends StatefulWidget {
  const ContributionPage({required this.token, super.key});

  final String token;

  @override
  State<ContributionPage> createState() => _ContributionPageState();
}

class _ContributionPageState extends State<ContributionPage> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _latitude = TextEditingController(text: '6.3703');
  final _longitude = TextEditingController(text: '2.3912');
  bool _loading = false;
  String? _photoPath;
  LatLng _position = const LatLng(6.3703, 2.3912);

  Future<void> _useCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('La localisation est désactivée.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('La permission de localisation est refusée.');
    }
    final location = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _position = LatLng(location.latitude, location.longitude);
      _latitude.text = location.latitude.toStringAsFixed(7);
      _longitude.text = location.longitude.toStringAsFixed(7);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await MosqueApi().submitContribution(
        token: widget.token,
        name: _name.text.trim(),
        address: _address.text.trim(),
        latitude: double.parse(_latitude.text),
        longitude: double.parse(_longitude.text),
        photoPath: _photoPath,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contribution envoyée pour modération.')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vérifiez les informations saisies.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (photo != null && mounted) setState(() => _photoPath = photo.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter une mosquée')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('La fiche sera vérifiée avant publication.'),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _position,
                initialZoom: 14,
                onTap: (_, point) {
                  setState(() {
                    _position = point;
                    _latitude.text = point.latitude.toStringAsFixed(7);
                    _longitude.text = point.longitude.toStringAsFixed(7);
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sajdaway.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _position,
                      width: 48,
                      height: 48,
                      child: const Icon(
                        Icons.location_on,
                        size: 42,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _useCurrentLocation();
              } catch (_) {
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Position indisponible. Vérifiez vos permissions.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.my_location),
            label: const Text('Utiliser ma position actuelle'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loading ? null : _pickPhoto,
            icon: const Icon(Icons.photo_outlined),
            label: Text(
              _photoPath == null ? 'Ajouter une photo' : 'Photo sélectionnée',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nom de la mosquée'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Adresse ou quartier'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _latitude,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Latitude'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _longitude,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Longitude'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: Text(_loading ? 'Envoi...' : 'Soumettre à la modération'),
          ),
        ],
      ),
    );
  }
}

class Mosque {
  const Mosque({
    required this.id,
    required this.name,
    required this.address,
    required this.description,
    required this.position,
    required this.lastVerifiedAt,
  });

  factory Mosque.fromJson(Map<String, dynamic> json) {
    final coordinates = json['coordinates'] as Map<String, dynamic>;
    return Mosque(
      id: json['id'] as int,
      name: json['name'] as String,
      address: json['address'] as String?,
      description: json['description'] as String?,
      position: LatLng(
        (coordinates['latitude'] as num).toDouble(),
        (coordinates['longitude'] as num).toDouble(),
      ),
      lastVerifiedAt: DateTime.tryParse(
        json['last_verified_at'] as String? ?? '',
      ),
    );
  }

  final int id;
  final String name;
  final String? address;
  final String? description;
  final LatLng position;
  final DateTime? lastVerifiedAt;

  String get lastVerifiedLabel {
    if (lastVerifiedAt == null) return 'non disponible';
    return '${lastVerifiedAt!.day.toString().padLeft(2, '0')}/'
        '${lastVerifiedAt!.month.toString().padLeft(2, '0')}/'
        '${lastVerifiedAt!.year}';
  }
}
