import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_environment.dart';
import 'form_ui.dart';

part 'reports_page.dart';
part 'session.dart';
part 'editor.dart';
part 'photos.dart';

part 'account.dart';
part 'account_api.dart';
part 'profile.dart';
part 'password.dart';
part 'contribution.dart';
part 'explore.dart';
part 'nearby.dart';
part 'place.dart';
part 'place_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  validateApiUrl(MosqueApi.baseUrl);
  await mobileSession.restore();
  unawaited(mobileSession.retryRevocations());
  runApp(const SajdaWayApp());
}

class SajdaWayApp extends StatefulWidget {
  const SajdaWayApp({super.key});
  @override
  State<SajdaWayApp> createState() => _SajdaWayAppState();
}

class _SajdaWayAppState extends State<SajdaWayApp> {
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(mobileSession.retryRevocations());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SajdaWay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00574C)),
        scaffoldBackgroundColor: const Color(0xFFFCFAF5),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          errorMaxLines: 3,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xffdedfd7)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _pine,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        useMaterial3: true,
      ),
      home: const MosqueSearchPage(),
    );
  }
}

class MosqueApi {
  MosqueApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const baseUrl = String.fromEnvironment(
    'SAJDAWAY_API_URL',
    defaultValue: defaultApiUrl,
  );

  Future<List<Mosque>> list({
    String? city,
    String? search,
    Nearby? nearby,
  }) async {
    final query = <String, String>{
      if (city != null && city.isNotEmpty) 'city': city,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final uri = Uri.parse('$baseUrl/mosques').replace(queryParameters: query);
    final response = nearby == null
        ? await _client.get(uri)
        : await _client.post(
            Uri.parse('$baseUrl/mosques/nearby'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              ...query,
              'latitude': nearby.center.latitude,
              'longitude': nearby.center.longitude,
              'radius_km': nearby.radius,
            }),
          );
    if (response.statusCode != 200) {
      throw Exception('La recherche des mosquées a échoué.');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;

    return data
        .map((item) => Mosque.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<LoginSession> authenticate({
    required String email,
    required String password,
    String? name,
    String? confirmation,
  }) async {
    final endpoint = name == null ? 'login' : 'register';
    final payload = <String, dynamic>{'email': email, 'password': password};
    if (name != null) {
      payload['name'] = name;
      payload['password_confirmation'] = confirmation;
      payload['contributor_visibility'] = 'anonymous';
    }
    final response = await _client
        .post(
          Uri.parse('$baseUrl/auth/$endpoint'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw FormFailure(switch (response.statusCode) {
        422 =>
          name == null
              ? 'Adresse e-mail ou mot de passe incorrect.'
              : 'Vérifiez vos informations ou connectez-vous si vous avez déjà un compte.',
        429 => 'Trop de tentatives. Patientez avant de réessayer.',
        _ => 'Service indisponible. Réessayez plus tard.',
      });
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data case {
      'token': final String token,
      'user': {'id': final int id},
      'expires_at': final String expiry,
    }) {
      return (token: token, userId: id, expiresAt: DateTime.parse(expiry));
    }
    throw const FormFailure('Réponse de connexion incomplète. Réessayez.');
  }

  Future<LoginSession> current(String token) async {
    final response = await _client
        .get(
          Uri.parse('$baseUrl/auth/session'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 200) {
      throw const FormFailure('Vérification de session indisponible.');
    }
    if (jsonDecode(response.body) case {
      'user': {'id': final int id},
      'expires_at': final String expiry,
    }) {
      return (token: token, userId: id, expiresAt: DateTime.parse(expiry));
    }
    throw const FormFailure('Vérification de session indisponible.');
  }

  Future<bool> revoke(String token) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/auth/logout'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200 || response.statusCode == 401;
    } on Exception {
      return false;
    }
  }

  Future<void> report(
    String token,
    int id,
    ReportReason reason,
    String details,
  ) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/mosques/$id/reports'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'reason': reason.code, 'details': details}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 202) {
      throw FormFailure(switch (response.statusCode) {
        429 => 'Trop de demandes. Réessayez dans une minute.',
        404 => 'Cette fiche est indisponible.',
        422 => 'Vérifiez le motif et vos précisions.',
        _ => 'Impossible d’envoyer le signalement. Réessayez.',
      });
    }
  }

  Future<void> submitContribution({
    required String token,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required List<XFile> photos,
    Signature signature = Signature.anonymous,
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
            'visibility': signature.name,
          });
    for (final photo in photos) {
      request.files.add(
        await http.MultipartFile.fromPath('photos[]', photo.path),
      );
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 202) {
      throw FormFailure(switch (response.statusCode) {
        422 || 413 =>
          'Vérifiez les champs et le format de la photo (JPEG, PNG ou WebP, 5 Mo maximum).',
        _ => 'Envoi impossible. Réessayez plus tard.',
      });
    }
  }
}

class Mosque {
  const Mosque({
    required this.id,
    required this.name,
    required this.address,
    required this.description,
    this.signature,
    this.distanceKm,
    required this.position,
    required this.lastVerifiedAt,
  });

  factory Mosque.fromJson(Map<String, dynamic> json) {
    final coordinates = json['coordinates'] as Map<String, dynamic>;
    return Mosque(
      id: json['id'] as int,
      name: json['name'] as String,
      address: json['address'] as String?,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      signature: json['signature'] as String?,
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
  final String? description, signature;
  final double? distanceKm;
  String? get distanceLabel {
    final km = distanceKm;
    if (km == null) return null;
    if (km < 0.01) return 'Moins de 10 m';
    if (km < 1) return '${(km * 1000).round()} m';
    return "${km.toStringAsFixed(1).replaceAll('.', ',')} km";
  }

  final LatLng position;
  final DateTime? lastVerifiedAt;

  String get lastVerifiedLabel {
    if (lastVerifiedAt == null) return 'non disponible';
    return '${lastVerifiedAt!.day.toString().padLeft(2, '0')}/'
        '${lastVerifiedAt!.month.toString().padLeft(2, '0')}/'
        '${lastVerifiedAt!.year}';
  }
}

class FormFailure implements Exception {
  const FormFailure(this.message);
  final String message;
}
