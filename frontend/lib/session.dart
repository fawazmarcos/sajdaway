part of 'main.dart';

final mobileSession = MobileSession();

class MobileSession extends ChangeNotifier {
  static const _vault = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static const _key = 'sajdaway.session.${MosqueApi.baseUrl}';
  String? _token;
  String? get token => _token;
  bool restoringFailed = false;
  Future<void> restore() async {
    try {
      _token = await _vault.read(key: _key);
      restoringFailed = false;
    } on PlatformException {
      restoringFailed = true;
    }
    notifyListeners();
  }

  Future<void> save(String token) async {
    await _vault.write(key: _key, value: token);
    _token = token;
    restoringFailed = false;
    notifyListeners();
  }

  Future<void> clear(String expected) async {
    if (_token != expected) return;
    await _vault.delete(key: _key);
    _token = null;
    notifyListeners();
  }
}

class SessionExpired implements Exception {}

// The original form stays mounted. A rejected submission is never replayed automatically.
Future<bool> _authenticate(
  BuildContext context, {
  String? placeName,
  bool expired = false,
}) async {
  if (mobileSession.token != null) return true;
  return await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => AuthPage(placeName: placeName, expired: expired),
        ),
      ) ==
      true;
}

Future<void> _openForm(BuildContext context, {Mosque? mosque}) async {
  if (!await _authenticate(
    context,
    placeName: mosque == null ? null : _placeTitle(mosque),
  )) {
    return;
  }
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => mosque == null
          ? const ContributionPage()
          : ReportsPage(mosque: mosque),
    ),
  );
}

Future<String> _recover(BuildContext context, String? token) async {
  try {
    if (token != null) await mobileSession.clear(token);
  } on PlatformException {
    return 'Déverrouillez votre appareil et réessayez.';
  }
  if (!context.mounted) return '';
  final ok = await _authenticate(context, expired: true);
  return ok
      ? 'Connexion rétablie. Vérifiez votre saisie puis confirmez l’envoi.'
      : 'Votre saisie est conservée. Reconnectez-vous pour envoyer.';
}

class _AccountButton extends StatelessWidget {
  const _AccountButton();
  Future<void> _logout(BuildContext context, String token) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Mon compte',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 24,
                  color: pine,
                  fontWeight: FontWeight.bold,
                ),
              ),
              gap,
              const Text('Vous êtes connecté à SajdaWay sur cet appareil.'),
              gap,
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    final client = http.Client();
    try {
      await mobileSession.clear(token);
      final done = await MosqueApi(client: client).revoke(token);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              done
                  ? 'Déconnexion réussie.'
                  : 'Déconnecté sur cet appareil. Révocation serveur non confirmée.',
            ),
          ),
        );
      }
    } on PlatformException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Déconnexion impossible. Réessayez.')),
        );
      }
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mobileSession,
    builder: (context, _) {
      final token = mobileSession.token;
      if (mobileSession.restoringFailed) {
        return IconButton(
          tooltip: 'Réessayer la restauration de session',
          onPressed: mobileSession.restore,
          icon: const Icon(Icons.sync_problem),
        );
      }
      if (token == null) return const SizedBox.shrink();
      return IconButton.filledTonal(
        tooltip: 'Mon compte',
        onPressed: () => _logout(context, token),
        icon: const Icon(Icons.person_outline_rounded),
      );
    },
  );
}
