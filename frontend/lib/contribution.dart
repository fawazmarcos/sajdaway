part of 'main.dart';

enum _Task { photo, send }

class ContributionPage extends StatefulWidget {
  const ContributionPage({super.key, this.client, this.locate = _currentFix});
  final http.Client? client;
  final Future<LocationFix> Function() locate;
  @override
  State<ContributionPage> createState() => _ContributionPageState();
}

class _ContributionPageState extends State<ContributionPage> {
  final _name = TextEditingController(), _address = TextEditingController();
  late final _client = widget.client ?? http.Client();
  final _owner = mobileSession.userId;
  Signature _signature = Signature.anonymous;
  String? _credit;
  bool _sign = false;
  bool _signatureFailed = false;
  @override
  void initState() {
    super.initState();
    final token = mobileSession.token;
    if (token != null) unawaited(_loadSignature(token));
  }

  Future<void> _loadSignature(String token) async {
    try {
      final profile = await MosqueApi(client: _client).profile(token);
      if (!mounted || mobileSession.token != token) return;
      setState(() {
        _signature = profile.signature;
        _credit = switch (_signature) {
          Signature.public => profile.name,
          Signature.pseudonym => profile.alias,
          Signature.anonymous => null,
        };
      });
    } on Exception {
      if (mounted) setState(() => _signatureFailed = true);
    }
  }

  final _entranceKey = GlobalKey();
  final _form = GlobalKey<FormState>();
  final _photos = <XFile>[];
  LatLng? _confirmed;
  _Task? _task;
  String? _error;
  Future<bool> Function()? _settings;
  bool get _busy => _task != null;
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Future<void> _run(_Task task, Future<void> Function() work) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _task = task;
      _error = null;
      _settings = null;
    });
    final token = mobileSession.token;
    try {
      await work();
    } on SessionExpired {
      if (mounted) _error = await _recover(context, token, _owner);
    } on FormFailure catch (e) {
      _error = e.message;
    } on TimeoutException {
      _error =
          'Envoi non confirmé. Vérifiez votre connexion avant de réessayer.';
    } on PlatformException catch (e) {
      if (e.code.contains('denied') || e.code.contains('restricted')) {
        _settings = Geolocator.openAppSettings;
        _error = 'Accès refusé. Vérifiez les autorisations de SajdaWay.';
      } else {
        _error = 'Source indisponible. Essayez une autre photo.';
      }
    } on Exception {
      _error = switch (task) {
        _Task.photo => 'Impossible de lire la photo. Essayez une autre image.',
        _Task.send => 'Envoi non confirmé. Vérifiez votre connexion.',
      };
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  Future<void> _choose() async {
    FocusScope.of(context).unfocus();
    final source = await _photoSource(context);
    if (!mounted || source == null) return;
    await _run(_Task.photo, () async {
      final photo = await _pickPhoto(source);
      if (photo != null && mounted) _photos.add(photo);
    });
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) {
      throw const FormFailure('Vérifiez les informations de la mosquée.');
    }
    final point = _confirmed;
    if (point == null) {
      await Scrollable.ensureVisible(
        _entranceKey.currentContext!,
        duration: const Duration(milliseconds: 250),
      );
      throw const FormFailure(
        'Choisissez l’emplacement puis confirmez l’entrée.',
      );
    }
    final token = mobileSession.token;
    if (token == null) throw SessionExpired();
    await MosqueApi(client: _client)
        .submitContribution(
          token: token,
          name: _name.text.trim(),
          address: _address.text.trim(),
          latitude: point.latitude,
          longitude: point.longitude,
          photos: _photos,
          signature: _sign ? _signature : Signature.anonymous,
        )
        .timeout(const Duration(seconds: 45));
    if (mounted) {
      _finish(
        context,
        'Proposition reçue. Elle sera vérifiée avant publication.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => _Editor(
    title: 'Proposer une mosquée',
    busy: _task == _Task.send,
    error: _error,
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_settings != null)
          TextButton(
            onPressed: _settings,
            child: const Text('Ouvrir les réglages'),
          ),
        SendAction(
          'Soumettre à la modération',
          _task == _Task.send,
          _busy ? null : () => _run(_Task.send, _send),
        ),
      ],
    ),
    children: [
      const Text(
        'COTONOU  •  BÉNIN',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: pine,
          fontSize: 11,
          letterSpacing: 1.5,
        ),
      ),
      const _Section('Où se trouve l’entrée ?'),
      _EntrancePicker(
        key: _entranceKey,
        api: MosqueApi(client: _client),
        locate: widget.locate,
        enabled: !_busy,
        confirmed: _confirmed,
        onChange: (point) => setState(() {
          _confirmed = point;
          _error = null;
          _settings = null;
        }),
      ),
      const _Section('Le lieu de prière'),
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nom de la mosquée',
                prefixIcon: Icon(Icons.mosque_outlined),
              ),
              validator: (v) => v!.trim().isEmpty
                  ? 'Indiquez le nom de la mosquée.'
                  : v.trim().length > 160
                  ? '160 caractères maximum.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Quartier ou repère (facultatif)',
                prefixIcon: Icon(Icons.signpost_outlined),
              ),
              validator: (v) =>
                  v!.trim().length > 255 ? '255 caractères maximum.' : null,
            ),
          ],
        ),
      ),
      const _Section('Photos', optional: true),
      _Photos(
        files: _photos,
        loading: _task == _Task.photo,
        enabled: !_busy,
        add: _choose,
        remove: (index) => setState(() => _photos.removeAt(index)),
      ),
      gap,
      if (_signatureFailed)
        TextButton.icon(
          onPressed: _busy
              ? null
              : () {
                  final token = mobileSession.token;
                  if (token != null) {
                    setState(() => _signatureFailed = false);
                    unawaited(_loadSignature(token));
                  }
                },
          icon: const Icon(Icons.refresh),
          label: const Text('Signature indisponible. Réessayer'),
        ),
      if (_credit != null)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Signer avec « $_credit »'),
          value: _sign,
          onChanged: _busy ? null : (v) => setState(() => _sign = v),
        ),
      Text(
        _sign
            ? 'Votre signature apparaîtra après publication.'
            : 'Proposition anonyme. La fiche sera vérifiée avant publication.',
        style: const TextStyle(color: pine, height: 1.4),
      ),
    ],
  );
}
