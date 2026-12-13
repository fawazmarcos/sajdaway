part of 'main.dart';

enum Signature {
  anonymous('Anonyme', Icons.visibility_off_outlined),
  pseudonym('Pseudonyme', Icons.alternate_email),
  public('Mon nom', Icons.person_outline);

  const Signature(this.label, this.icon);
  final String label;
  final IconData icon;
}

typedef Profile = ({
  String name,
  String email,
  String? alias,
  Signature signature,
});

extension AccountApi on MosqueApi {
  Future<Profile> profile(String token) async {
    final response = await _accountRequest('GET', 'profile', token: token);
    if (jsonDecode(response.body) case {
      'name': final String name,
      'email': final String email,
      'pseudonym': final String? alias,
      'contributor_visibility': final String mode,
    }) {
      return (
        name: name,
        email: email,
        alias: alias,
        signature: Signature.values.firstWhere(
          (s) => s.name == mode,
          orElse: () => Signature.anonymous,
        ),
      );
    }
    throw const FormatException();
  }

  Future<void> saveProfile(String token, Profile profile) async {
    await _accountRequest(
      'PATCH',
      'profile',
      token: token,
      data: {
        'name': profile.name,
        'pseudonym': profile.alias,
        'contributor_visibility': profile.signature.name,
      },
    );
  }

  Future<void> sendCode(String email) async {
    await _accountRequest('POST', 'forgot-password', data: {'email': email});
  }

  Future<void> updatePassword({
    String? token,
    required String proof,
    required String email,
    required String password,
    required String confirmation,
  }) async {
    await _accountRequest(
      token == null ? 'POST' : 'PUT',
      token == null ? 'reset-password' : 'password',
      token: token,
      data: {
        if (token == null) ...{
          'email': email,
          'token': proof.trim(),
        } else
          'current_password': proof,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
  }

  Future<http.Response> _accountRequest(
    String method,
    String path, {
    String? token,
    Map<String, String?>? data,
  }) async {
    final request =
        http.Request(method, Uri.parse('${MosqueApi.baseUrl}/auth/$path'))
          ..headers.addAll({
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          });
    if (data != null) request.body = jsonEncode(data);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode == 429) {
      throw const FormFailure('Trop de tentatives. Patientez une minute.');
    }
    if (response.statusCode == 422) {
      if (jsonDecode(response.body) case {'errors': final Map errors}) {
        for (final messages in errors.values) {
          if (messages case [final String message, ...]) {
            throw FormFailure(message);
          }
        }
      }
      throw const FormFailure('Vérifiez les informations saisies.');
    }
    if (response.statusCode != (path == 'forgot-password' ? 202 : 200)) {
      throw const FormFailure('Service indisponible. Réessayez.');
    }
    return response;
  }
}

String _accountError(Exception e) => e is FormFailure
    ? e.message
    : 'Connexion impossible. Vérifiez votre réseau et réessayez.';

Future<void> _endAccount(
  BuildContext context,
  String token,
  String message, {
  bool attention = true,
}) async {
  try {
    await mobileSession.clear(token);
  } on PlatformException {
    mobileSession._set(null, null, null);
  }
  if (!context.mounted) return;
  Navigator.popUntil(context, (route) => route.isFirst);
  _feedback(context, message, attention: attention);
}
