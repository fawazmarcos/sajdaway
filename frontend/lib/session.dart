part of 'main.dart';

final mobileSession = MobileSession();

typedef LoginSession = ({String token, int userId, DateTime expiresAt});

class MobileSession extends ChangeNotifier {
  static const _vault = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static const _key = 'sajdaway.session.${MosqueApi.baseUrl}';
  static const _pendingKey = '$_key.pending';
  String? _token;
  int? _userId;
  DateTime? _expires;
  Timer? _timer;
  bool restoringFailed = false;
  bool _closing = false;
  bool get closing => _closing;
  int? get userId => _userId;
  String? get token =>
      _expires?.isAfter(DateTime.now()) == false ? null : _token;

  void _set(String? value, int? owner, DateTime? until) {
    _timer?.cancel();
    _token = value;
    _userId = owner;
    _expires = until;
    if (until != null && until.isAfter(DateTime.now())) {
      _timer = Timer(until.difference(DateTime.now()), notifyListeners);
    }
    restoringFailed = false;
    notifyListeners();
  }

  Future<void> restore() async {
    try {
      final value = await _vault.read(key: _key);
      if (value == null) {
        _set(null, null, null);
        return;
      }
      // Previous builds stored a plain Sanctum token in the same secure entry.
      if (!value.startsWith('{')) {
        if ((await _readQueue()).contains(value)) {
          await _clearStored();
          return;
        }
        _set(value, null, null);
        return;
      }
      final data = jsonDecode(value);
      if (data case {
        'token': final String raw,
        'user': final int id,
        'until': final String iso,
      }) {
        if ((await _readQueue()).contains(raw)) {
          await _clearStored();
          return;
        }
        final expiry = DateTime.parse(iso);
        if (!expiry.isAfter(DateTime.now())) {
          await _vault.delete(key: _key);
          _set(null, null, null);
          return;
        }
        _set(raw, id, expiry);
      } else {
        throw const FormatException();
      }
    } on Exception {
      restoringFailed = true;
      notifyListeners();
    }
  }

  Future<void> save(String value, {int? userId, DateTime? expiresAt}) async {
    final data = expiresAt == null
        ? value
        : jsonEncode({
            'token': value,
            'user': userId,
            'until': expiresAt.toUtc().toIso8601String(),
          });
    await _vault.write(key: _key, value: data);
    _set(value, userId, expiresAt);
  }

  Future<void> clear(String expected) async {
    if (_token != expected) return;
    await _clearStored();
  }

  Future<void> _clearStored() async {
    await _vault.delete(key: _key);
    _set(null, null, null);
  }

  // Serialize queue changes so a late network reply cannot remove a newer logout.
  Future<void> _tail = Future.value();
  Future<void> _editQueue(void Function(Set<String>) change) {
    final operation = _tail.then((_) async {
      final items = await _readQueue();
      change(items);
      if (items.isEmpty) {
        await _vault.delete(key: _pendingKey);
      } else {
        await _vault.write(key: _pendingKey, value: jsonEncode(items.toList()));
      }
    });
    _tail = operation.catchError((Object _) {});
    return operation;
  }

  Future<Set<String>> _readQueue() async {
    final raw = await _vault.read(key: _pendingKey);
    return raw == null
        ? <String>{}
        : (jsonDecode(raw) as List).cast<String>().toSet();
  }

  Future<void> discard(
    String value,
    Future<bool> Function(String) revoke,
  ) async {
    if (!await revoke(value)) {
      await _editQueue((q) => q.add(value));
    }
  }

  Future<bool> logout(
    String expected, {
    required Future<bool> Function(String) revoke,
  }) async {
    if (_closing || expected != _token) return false;
    _closing = true;
    notifyListeners();
    try {
      await _editQueue((q) => q.add(expected));
      await clear(expected);
      return await retryRevocations(revoke: revoke);
    } finally {
      _closing = false;
      notifyListeners();
    }
  }

  Future<bool> retryRevocations({Future<bool> Function(String)? revoke}) async {
    final client = http.Client();
    try {
      await _tail;
      final queued = await _readQueue();
      final send = revoke ?? MosqueApi(client: client).revoke;
      var complete = true;
      for (final value in queued) {
        if (value == _token) await clear(value);
        if (!await send(value)) {
          complete = false;
          continue;
        }
        await _editQueue((q) => q.remove(value));
      }
      return complete;
    } on Exception {
      return false;
    } finally {
      client.close();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class SessionExpired implements Exception {}

// The original form stays mounted. A rejected submission is never replayed automatically.
Future<bool> _authenticate(
  BuildContext context, {
  String? placeName,
  bool expired = false,
  int? owner,
}) async {
  if (mobileSession.closing || mobileSession.restoringFailed) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mobileSession.closing
              ? 'Déconnexion en cours…'
              : 'Déverrouillez votre appareil et relancez la restauration.',
        ),
      ),
    );
    return false;
  }
  final old = mobileSession.token;
  if (old != null && mobileSession.userId == null) {
    final client = http.Client();
    try {
      final info = await MosqueApi(client: client).current(old);
      if (mobileSession.token != old) return false;
      await mobileSession.save(
        old,
        userId: info.userId,
        expiresAt: info.expiresAt,
      );
    } on SessionExpired {
      await mobileSession.clear(old);
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vérification de session indisponible. Réessayez.'),
          ),
        );
      }
      return false;
    } finally {
      client.close();
    }
  }
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
    return false;
  }
  if (mobileSession.token != null) {
    return owner == null || owner == mobileSession.userId;
  }
  return await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              AuthPage(placeName: placeName, expired: expired, owner: owner),
        ),
      ) ==
      true;
}

Future<void> _openForm(
  BuildContext context, {
  Mosque? mosque,
  ReportPhoto? photo,
  LatLng? initialCenter,
  MosqueApi? api,
}) async {
  if (!await _authenticate(
    context,
    placeName: mosque == null ? null : _placeTitle(mosque),
  )) {
    return;
  }
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => mosque == null
          ? ContributionPage(initialCenter: initialCenter)
          : ReportsPage(mosque: mosque, photo: photo, api: api),
    ),
  );
}

Future<String> _recover(BuildContext context, String? token, int? owner) async {
  try {
    if (token != null) await mobileSession.clear(token);
  } on PlatformException {
    return 'Déverrouillez votre appareil et réessayez.';
  }
  if (!context.mounted) return '';
  final ok = await _authenticate(context, expired: true, owner: owner);
  return ok
      ? 'Connexion rétablie. Vérifiez votre saisie puis confirmez l’envoi.'
      : 'Votre saisie est conservée. Reconnectez-vous pour envoyer.';
}

class _AccountButton extends StatelessWidget {
  const _AccountButton(this.refresh);
  final VoidCallback refresh;
  static Future<void> _logout(BuildContext context, String token) async {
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
      final done = await mobileSession.logout(
        token,
        revoke: MosqueApi(client: client).revoke,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              done
                  ? 'Déconnexion réussie.'
                  : 'Déconnecté sur cet appareil. Révocation en attente de connexion.',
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
      if (mobileSession.closing) {
        return const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      }
      if (mobileSession.restoringFailed) {
        return IconButton(
          tooltip: 'Réessayer la restauration de session',
          onPressed: mobileSession.restore,
          icon: const Icon(Icons.sync_problem),
        );
      }
      if (token == null) {
        return IconButton(
          tooltip: 'Se connecter',
          onPressed: () => Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AuthPage(standalone: true)),
          ),
          icon: const Icon(Icons.person_outline_rounded, color: pine),
        );
      }
      return IconButton.filledTonal(
        tooltip: 'Mon compte',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ProfilePage(token: token, onSaved: refresh),
          ),
        ),
        icon: const Icon(Icons.person_outline_rounded),
      );
    },
  );
}
