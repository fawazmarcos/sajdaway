import 'skeleton_block.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_environment.dart';
import 'walk_progress.dart';
import 'prayer_schedule.dart';
import 'prayer_reminders.dart';
import 'adhan_audio.dart';
import 'prayer_clock.dart';
import 'contribution_photo.dart';
import 'photo_checkpoint.dart';
import 'photo_selection.dart';
import 'form_ui.dart';

export 'contribution_photo.dart' show isAcceptedPhoto;

part 'reports_page.dart';
part 'report_history.dart';
part 'history_ui.dart';
part 'report_record.dart';
part 'session.dart';
part 'editor.dart';
part 'photos.dart';

part 'account.dart';
part 'account_api.dart';
part 'profile.dart';
part 'profile_editor.dart';
part 'password.dart';
part 'contribution.dart';
part 'contribution_history.dart';
part 'contribution_details.dart';
part 'entrance_picker.dart';
part 'entrance_map.dart';
part 'entrance_review.dart';
part 'explore.dart';
part 'directory.dart';
part 'city_picker.dart';
part 'nearby.dart';
part 'place.dart';
part 'prayer.dart';
part 'prayer_filter_sheet.dart';
part 'directions.dart';
part 'walking_route.dart';
part 'place_detail.dart';
part 'loading_feedback.dart';
part 'place_gallery.dart';
part 'place_map.dart';
part 'place_markers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Adhans de SajdaWay',
    ], await rootBundle.loadString('assets/audio/CREDITS.txt'));
  });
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

  final _navigator = GlobalKey<NavigatorState>();

  static const _foregroundAdhan = MethodChannel('sajdaway/foreground_adhan');

  Future<bool> _handleForegroundAdhan(MethodCall call) async {
    if (call.method != 'playFull' ||
        !mounted ||
        _navigator.currentState == null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return false;
    }
    return _playReminder(AdhanVoice.fromPayload(call.arguments as String?));
  }

  Future<bool> _playReminder(AdhanVoice voice) async {
    try {
      await adhanAudio.play(adhanAudio.inline, ReminderTone.full, voice);
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _notificationLaunch() async {
    try {
      await prayerReminders.listenForLaunch();
    } on PlatformException catch (error) {
      debugPrint('Initialisation des rappels : ${error.code}');
    } on MissingPluginException {
      // No native notification implementation on this platform.
    }
  }

  Future<void> _renewReminders() => prayerReminders.refresh(
    readGps: () async {
      final fix = await _authorizedFix();
      return fix == null
          ? null
          : PrayerPlace.fromGps(fix.point.latitude, fix.point.longitude);
    },
  );
  @override
  void initState() {
    super.initState();
    _foregroundAdhan.setMethodCallHandler(_handleForegroundAdhan);
    prayerReminders.onFullAdhan = (voice) {
      unawaited(_playReminder(voice));
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_notificationLaunch());
    });
    unawaited(_renewReminders());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(_renewReminders());
        unawaited(mobileSession.retryRevocations());
      },
    );
  }

  @override
  void dispose() {
    _foregroundAdhan.setMethodCallHandler(null);
    prayerReminders.onFullAdhan = null;
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      builder: (_, child) => Column(
        children: [
          Expanded(child: child!),
          const AdhanPlaybackBar(),
        ],
      ),
      title: 'SajdaWay',
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          modalBackgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          dragHandleColor: Color(0xffc3cec9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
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

class EmailVerificationRequired implements Exception {
  const EmailVerificationRequired();
}

class MosqueApi {
  MosqueApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const baseUrl = String.fromEnvironment(
    'SAJDAWAY_API_URL',
    defaultValue: defaultApiUrl,
  );

  Future<LoginSession> authenticate({
    required String email,
    required String password,
    String? name,
    String? confirmation,
    String? verificationCode,
    bool resend = false,
  }) async {
    final endpoint = name == null ? 'login' : 'register';
    final payload = <String, dynamic>{
      'email': email,
      'password': password,
      'verification_code': ?verificationCode,
      if (resend) 'resend': true,
    };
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
    if (response.statusCode == 202 &&
        jsonDecode(response.body)['status'] == 'email_verification_required') {
      throw const EmailVerificationRequired();
    }
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw FormFailure(switch (response.statusCode) {
        422 when verificationCode != null =>
          'Code incorrect ou expiré. Vérifiez le code ou demandez-en un nouveau.',
        422 =>
          name == null
              ? 'Adresse e-mail ou mot de passe incorrect.'
              : 'Vérifiez vos informations ou connectez-vous si vous avez déjà un compte.',
        429 when resend =>
          'Patientez une minute avant de demander un nouveau code.',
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
    String details, {
    int? photoId,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/mosques/$id/reports'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'reason': reason.code,
            'details': details,
            'photo_id': ?photoId,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 202) {
      throw _ReportFailure(response.statusCode, switch (response.statusCode) {
        429 => 'Trop de demandes. Réessayez dans une minute.',
        404 =>
          photoId == null
              ? 'Cette fiche est indisponible.'
              : 'Cette photo n’est plus disponible. Revenez à la fiche.',
        409 =>
          'Vous avez déjà signalé ce problème. Notre équipe examine votre demande.',
        422 => 'Vérifiez le motif et vos précisions.',
        _ => 'Impossible d’envoyer le signalement. Réessayez.',
      });
    }
    // A proxy can return a 202 without the receipt for this particular target.
    if (jsonDecode(utf8.decode(response.bodyBytes))
        case {
          'data': {
            'id': int reportId,
            'mosque_id': int place,
            'photo_id': final photo,
            'reason': final code,
            'status': 'pending',
          },
        }
        when reportId > 0 &&
            place == id &&
            photo == photoId &&
            code == reason.code) {
      return;
    }
    throw const FormatException('Accusé de réception invalide.');
  }

  Future<void> submitContribution({
    required String token,
    required String name,
    required String address,
    required City locality,
    required double latitude,
    required double longitude,
    required List<Uint8List> photos,
    Proposal? correction,
    Map<String, String> prayer = const {},
    bool removePhotos = false,
    String description = '',
    Signature signature = Signature.anonymous,
  }) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              correction == null
                  ? '$baseUrl/contributions'
                  : '$baseUrl/contributions/${correction.id}/correct',
            ),
          )
          ..headers['Accept'] = 'application/json'
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({
            'name': name,
            'address': address,
            'city': locality.name.trim(),
            'country': locality.country.trim(),
            if (correction != null) ...{
              'revision': correction.revision.toString(),
              'description': description,
              'photo_action': photos.isNotEmpty
                  ? 'replace'
                  : removePhotos
                  ? 'remove'
                  : 'keep',
            },
            'latitude': latitude.toString(),
            'longitude': longitude.toString(),
            'visibility': signature.name,
            for (final answer in prayer.entries)
              'prayer[${answer.key}]': answer.value,
            if (correction != null && prayer.isEmpty) 'clear_prayer': '1',
          });
    if (photos.length > maxPhotos) throw const FormFailure('5 photos maximum.');
    for (final (index, photo) in photos.indexed) {
      if (photo.length > maxPhotoBytes || !isAcceptedPhoto(photo)) {
        throw const FormFailure('Vérifiez la photo sélectionnée.');
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          'photos[]',
          photo,
          filename: 'photo-${index + 1}.jpg',
          contentType: http.MediaType('image', 'jpeg'),
        ),
      );
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 202) {
      throw FormFailure(switch (response.statusCode) {
        409 =>
          'Proposition déjà traitée. Revenez à Mes contributions pour l’actualiser.',
        413 => 'Envoi trop volumineux. Retirez une photo puis réessayez.',
        422 =>
          'Vérifiez les informations et les photos (5 Mo maximum par image).',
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
    this.prayer = const {},
    this.city = '',
    this.country = '',
    required this.position,
    required this.lastVerifiedAt,
  });

  factory Mosque.fromJson(Map<String, dynamic> json) {
    final coordinates = json['coordinates'] as Map<String, dynamic>;
    return Mosque(
      id: json['id'] as int,
      name: json['name'] as String,
      address: json['address'] as String?,
      city: json['city'] as String? ?? '',
      country: json['country'] as String? ?? '',
      prayer: _prayerFacts(json['prayer']),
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
  final String city, country;
  final Map<PrayerFeature, PrayerFact> prayer;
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
